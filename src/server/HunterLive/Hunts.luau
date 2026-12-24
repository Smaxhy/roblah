--[[
	RED GATES, DOUBLE DUNGEONS AND THE BIG HUNT in the walked city (BitLeveling, server).

	THE RARE GATES (H.rare). The life sim rolls a Red Gate three times in a thousand and a
	Double Dungeon almost never, so in live play nobody met one. Here the live city rolls its
	own (Games/BitLeveling/HunterWork: RED, RARE, with a pity count), and a Gate whose licence
	a player BOUGHT at the live auction turns out Red about 1 time in 20:
		H.rare.pick() -> { kind, rank? }?   what the next live Gate is (init's spawnIncident asks)
		H.rare.bought(inc, player, life)    a licence was won (GateAccess's closeLive)
	A Red Gate reads as a normal one from outside. Inside (server/HunterLive/Dungeon, RED): the
	exit seals until the boss falls, less rest, tougher monsters, and the Red Hoard at the end.
	A Double Dungeon reads low; anyone the roster takes can walk in, and the door closes.

	THE BIG HUNT (H.hunt): a scheduled large raid.
	  posted   the Association posts it (the board at HQ, a toast, the news, { bigHunt = view }).
	           Players sign up at the board (hwHunt { op = "join" }); NPC Hunter squads sign up
	           too, by name, a few seconds apart.
	  running  2-4 HUNT GATES open across the city at once (real Gates: walk in with a party,
	           the existing Dungeon system; signed-up Hunters are on the list whatever their
	           rank). A squad stands at each and clears it by itself if nobody goes in. The
	           SHARED GOAL is every Gate cleared; then THE HUNT BOSS comes out in the open: far
	           too strong for one Hunter (a lone Hunter's blows bite a third; W.raidTake), its
	           Health set by how many signed up.
	  done     everyone is paid by their part (Events' payout), the ranking of contributors
	           (players and squads) is told, and the top three players get first pick: a weapon.
	It runs as a city event (server/HunterLive/Events kind "bigHunt"), so the live-events HUD,
	the contribution scores and the end card are the ones players already know.

		H.post(opts?) -> hunt?      post one now (opts: rank, signup, sites)
		H.join(player) / H.leave(player) -> ok, why
		H.begin() -> ev?            close the board and start (tests, admins)
		H.view(player?) -> view     what the board shows
		H.gateEnd(inst, outcome)    a walked Gate ended (init's onFinish)
		H.step(now)                 the clock
	Handlers: hwHunt { op = "view" | "join" | "leave" }.
]]

local Hunts = {}

function Hunts.install(L: any): any
	local Kit = require(script.Parent:WaitForChild("WorkKit"))
	local W = Kit.data()
	local S, sim, HW, Map, Npcs = L.S, L.sim, L.HW, L.Map, L.Npcs
	local E = L.events
	local D = L.dungeons
	local Monsters = Npcs.Monsters
	local liveCfg = (S.Config and S.Config.hunterLive) or {}
	local cfg = table.clone(W.HUNT)
	for k, v in (type(liveCfg.hunts) == "table" and liveCfg.hunts) or {} do
		cfg[k] = v
	end
	local rng = Random.new(os.time() % 100000 + 991)
	local H: any = { cfg = cfg, hunt = nil, last = nil }

	local function lifeOfPlayer(player: any): any
		local session = S.sessions[player]
		return session and L.lifeOf(session) or nil
	end
	local function push(player: any, data: any)
		pcall(S.pushTo, player, data)
	end
	local function tell(player: any, data: any)
		pcall(function()
			L.event:FireClient(player, data)
		end)
	end

	-- ════════════════════════════ THE RARE GATES ════════════════════════════
	local rare: any = { st = { sinceRed = 0, sinceDouble = 0 }, counts = { red = 0, double = 0, bought = 0 }, enabled = liveCfg.rare ~= false }
	H.rare = rare
	function rare.pick(): any?
		if not rare.enabled then
			return nil
		end
		local kind, rank = W.rarePick(rare.st, function(): number
			return rng:NextNumber()
		end)
		if not kind then
			return nil
		end
		rare.counts[kind] += 1
		return { kind = kind, rank = rank }
	end
	-- a licence was bought at the live auction: the Gate may turn out Red
	function rare.bought(inc: any, player: any, _life: any): boolean
		if type(inc) ~= "table" or inc.kind == "red" or inc.kind == "double" or inc.bigHunt or inc.broken then
			return false
		end
		local roll = if rare.forceBought ~= nil then (if rare.forceBought then 0 else 1) else rng:NextNumber()
		if roll >= W.RED.bought then
			return false
		end
		inc.kind = "red"
		inc.rank = math.min(6, (inc.rank or inc.readRank or 1) + 1)
		inc.boughtRed = true
		rare.counts.bought += 1
		rare.st.sinceRed = 0
		if player then
			push(player, { toast = "The Association's note with your licence: \"The readings moved after the sale. Go in ready for anything.\"", toastLevel = "warning", toastTitle = "YOUR GATE" })
		end
		return true
	end

	-- ════════════════════════════ THE BIG HUNT ════════════════════════════
	local huntSerial = 0
	local board: any = nil
	local function boardWords(): string
		local h = H.hunt
		if not h then
			return "BIG HUNT\nnone posted"
		end
		if h.state == "posted" then
			return string.format("BIG HUNT · %s-RANK\nSIGN UP: %ds", W.LETTERS[h.rank], math.max(0, math.ceil(h.startsAt - os.clock())))
		end
		return string.format("BIG HUNT · %s-RANK\nUNDER WAY", W.LETTERS[h.rank])
	end

	local function signedList(h: any): { any }
		local out = {}
		for p in h.signed do
			if p.Parent and S.sessions[p] then
				table.insert(out, p)
			end
		end
		table.sort(out, function(a, b)
			return a.UserId < b.UserId
		end)
		return out
	end

	-- the ranking: players (by their event points) and squads (by theirs), best first
	local function ranking(h: any): { any }
		local list = {}
		local ev = h.ev
		for _, p in signedList(h) do
			local c = ev and ev.scores[p]
			table.insert(list, { name = p.DisplayName or p.Name, pts = if c then math.floor(c.pts * 10 + 0.5) / 10 else 0, player = p, userId = p.UserId })
		end
		-- (someone who fought without signing up still counts)
		for p, c in (ev and ev.scores) or {} do
			if not h.signed[p] and c.pts > 0 and p.Parent then
				table.insert(list, { name = p.DisplayName or p.Name, pts = math.floor(c.pts * 10 + 0.5) / 10, player = p, userId = p.UserId })
			end
		end
		for _, sq in h.squads do
			table.insert(list, { name = sq.name, pts = math.floor(sq.score * 10 + 0.5) / 10, squad = true, guild = sq.guild })
		end
		table.sort(list, function(a, b)
			if a.pts ~= b.pts then
				return a.pts > b.pts
			end
			return tostring(a.name) < tostring(b.name)
		end)
		for i, e in list do
			e.place = i
		end
		return list
	end
	H.ranking = ranking

	function H.view(player: any?): any
		local h = H.hunt
		if not h then
			return { posted = false, last = H.last, nextIn = if H.nextAt then math.max(0, math.floor(H.nextAt - os.clock())) else nil }
		end
		local gates = {}
		for _, g in h.gates do
			table.insert(gates, { label = g.label, cleared = g.cleared == true, by = g.by, at = if g.pos then Kit.v3t(g.pos) else nil })
		end
		local squads = {}
		for _, sq in h.squads do
			table.insert(squads, { name = sq.name, guild = sq.guild, n = sq.n, rank = sq.rank })
		end
		local rows = {}
		for i, e in ranking(h) do
			if i <= 8 then
				table.insert(rows, { place = e.place, name = e.name, pts = e.pts, squad = e.squad or nil, me = (player ~= nil and e.player == player) or nil })
			end
		end
		return {
			posted = true, id = h.id, state = h.state, rank = h.rank, title = "THE BIG HUNT",
			line = h.line, startsIn = if h.state == "posted" then math.max(0, math.ceil(h.startsAt - os.clock())) else nil,
			signed = #signedList(h), mine = (player ~= nil and h.signed[player] == true) or nil,
			squads = squads, gates = gates, goal = h.goal, ranking = rows,
			boss = h.bossName, loot = "The top three Hunters get first pick: a rare weapon each.",
		}
	end

	local function tellAll(open: boolean?)
		for player in L.walking do
			if player.Parent then
				tell(player, { bigHunt = H.view(player), open = open or nil })
			end
		end
		if board then
			Kit.boardText(board, boardWords())
		end
	end

	-- the Association posts a hunt
	function H.post(opts: any?): any?
		if H.hunt then
			return nil
		end
		local o = opts or {}
		huntSerial += 1
		local rank = math.clamp(o.rank or (E.crowdRank() + (if rng:NextNumber() < 0.4 then 1 else 0)), 1, 6)
		local h: any = {
			id = huntSerial, state = "posted", rank = rank, postedAt = os.clock(), startsAt = os.clock() + (o.signup or cfg.signup),
			signed = {}, squads = {}, pendingSquads = {}, gates = {}, sitesWanted = o.sites,
			line = string.format("The Association is calling a Big Hunt: %s-rank Gates will be opened on purpose across the city, and what comes out last can't be fought alone.", W.LETTERS[rank]),
			goal = "Sign up at the board. Squads and guilds are signing up too.",
		}
		-- the NPC squads: their names now, signing up a few seconds apart
		local names = table.clone(cfg.squadNames)
		local guilds = {}
		for _, g in Map.GUILDS or {} do
			table.insert(guilds, g.name)
		end
		local n = rng:NextInteger(cfg.squads[1], cfg.squads[2])
		for k = 1, n do
			local name = table.remove(names, rng:NextInteger(1, #names)) or ("Squad " .. k)
			local guild = if #guilds > 0 and k % 2 == 0 then guilds[rng:NextInteger(1, #guilds)] else nil
			table.insert(h.pendingSquads, { name = if guild then (guild .. " strike team") else name, guild = guild, n = cfg.squadSize, rank = math.clamp(rank + (if k == 1 then 0 else -1), 1, 6), score = 0, members = {}, signAt = os.clock() + 4 + (k - 1) * math.min(12, (o.signup or cfg.signup) / (n + 1)) })
		end
		H.hunt = h
		E.announce(string.format("BIG HUNT POSTED: %s-rank. Sign up at the Association's board in the next %d seconds. Squads and guilds are signing up too.", W.LETTERS[rank], math.floor(h.startsAt - os.clock())), "strange", true, { key = "bigHunt", title = "BIG HUNT", rank = rank, big = true })
		tellAll(false)
		return h
	end

	function H.join(player: any): (boolean, string?)
		local h = H.hunt
		if not h then
			return false, "No Big Hunt is posted right now."
		end
		local life = lifeOfPlayer(player)
		if not life then
			return false, "Start a life first."
		end
		if not life.flags.licensed or HW.playerRank(sim, life) < 1 then
			return false, "Only licensed Hunters can sign up."
		end
		if h.signed[player] then
			return true, nil
		end
		h.signed[player] = true
		if h.state == "running" then
			H.invite(h, player)
		end
		tellAll(false)
		return true, nil
	end
	function H.leave(player: any): (boolean, string?)
		local h = H.hunt
		if not h or not h.signed[player] then
			return false, "You aren't signed up."
		end
		if h.state ~= "posted" then
			return false, "The hunt is under way."
		end
		h.signed[player] = nil
		tellAll(false)
		return true, nil
	end

	-- a signed-up Hunter is on the list at every hunt Gate (Guilds.access: route "crew")
	function H.invite(h: any, player: any)
		local life = lifeOfPlayer(player)
		local G = L.gates and L.gates.G
		if not (life and G) then
			return
		end
		local gd = G.state(life)
		for _, g in h.gates do
			local key = g.inc and (g.inc.key or (L.gates.liveKey and L.gates.liveKey(g.inc)))
			if key and not g.cleared then
				g.inc.key = key
				gd.invites[key] = { from = "The Association's Big Hunt", hunt = h.id }
			end
		end
	end
	local function uninvite(h: any)
		local G = L.gates and L.gates.G
		if not G then
			return
		end
		for p in h.signed do
			local life = lifeOfPlayer(p)
			if life then
				local gd = G.state(life)
				for key, inv in gd.invites do
					if type(inv) == "table" and inv.hunt == h.id then
						gd.invites[key] = nil
					end
				end
			end
		end
	end

	local function removeSquad(sq: any)
		for _, r in sq.members do
			pcall(Npcs.removeResponder, r)
		end
		sq.members = {}
	end
	local function standSquad(sq: any, at: Vector3, n: number)
		removeSquad(sq)
		if not (Npcs.hunters and Npcs.hunters.squad) then
			return
		end
		local ok, list = pcall(Npcs.hunters.squad, sq.rank, n, at, { tag = sq.name, name = sq.name })
		if ok and type(list) == "table" then
			sq.members = list
		end
	end

	local function huntersAt(pos: Vector3, radius: number, h: any): number
		local n = #E.near(pos, radius)
		for _, sq in h.squads do
			if #sq.members > 0 then
				n += 0.5
			end
		end
		return n
	end

	-- the Hunt boss comes out
	local function releaseBoss(h: any, ev: any, now: number)
		local at = (Map.marks and Map.marks.plaza) or h.gates[#h.gates].pos or ev.at
		local first = Monsters.KINDS[h.rank] and Monsters.KINDS[h.rank][1]
		local kind = (E.keeperKind and E.keeperKind(first, h.rank)) or first
		local people = #signedList(h) + #h.squads * 0.5
		local m = Kit.boss(L, E, ev, kind, at + Vector3.new(0, 4, 0), {
			rank = h.rank, hp = cfg.bossHp * (1 + cfg.bossPerHunter * math.max(0, people - 1)), dmg = cfg.bossDmg, scale = cfg.bossScale,
			name = h.bossName, title = "RAID BOSS · it can't be fought alone",
			take = function(mm: any, _life: any): number
				local r = mm.model and mm.model.PrimaryPart
				return W.raidTake(math.max(1, math.floor(huntersAt(if r then r.Position else at, 140, h) + 0.001)))
			end,
		})
		if not m then
			E.finish(ev, "over", "The Big Hunt was called off.")
			return
		end
		Kit.fit(L, m, { rank = h.rank, near = signedList(h), part = cfg.bossPart, extra = function()
			local squads = 0
			for _, sq in h.squads do
				squads += if #sq.members > 0 then 0.5 else 0
			end
			return squads
		end })
		h.boss, h.bossMax = m, m.hum.MaxHealth
		h.stage = "boss"
		ev.at = at
		ev.presence = 120
		ev.objective = string.format("Every Gate is cleared. Bring down %s together: it can't be fought alone.", h.bossName)
		h.goal = ev.objective
		for k, sq in h.squads do
			local a = k / math.max(1, #h.squads) * math.pi * 2
			standSquad(sq, at + Vector3.new(math.cos(a) * 26, 3, math.sin(a) * 26), 2)
		end
		pcall(Npcs.react, at, 220, Map.shelters, Map.waypoints)
		local profile=require(script.Parent.EncounterScore).bind(m.model,"ws_herald_"..string.sub("edcbas",h.rank,h.rank),"street",h.rank)
        m.busyUntil=math.max(m.busyUntil or 0,now+3.4)
        E.cine(E.near(at, 420), { kind = "worldBoss", kind2 = "bigHunt",body=m.model,score=profile, at = Kit.v3t(at), title = string.upper(h.bossName), sub = "THE BIG HUNT", rank = h.rank, hold = 3 })
		E.announce(string.format("BIG HUNT: every Gate is cleared, and %s has come out at the plaza. It can't be fought alone: every Hunter to it!", h.bossName), "danger", true, { inside = { at, 2400 }, key = "bigHunt", title = "BIG HUNT" })
		tellAll(false)
		local _ = now
	end

	local function gateCleared(h: any, g: any, by: string, players: { any }?, squad: any?)
		if g.cleared then
			return
		end
		g.cleared = true
		g.by = by
		local ev = h.ev
		if players and ev then
			local share = cfg.gatePoints / math.max(1, #players)
			for _, p in players do
				local c = E.scoreOf(ev, p)
				c.pts += share
				c.sealed += 1
			end
		end
		if squad then
			squad.score += cfg.gatePoints
		end
		local inc = g.inc
		if inc and table.find(L.incidents, inc) and not inc.closing then
			inc.resolved = true
			inc.red, inc.sealed = false, false
			inc.closing = true
			inc.closeAt = (os.clock() - inc.t0) + 8
			inc.headline = string.format("BIG HUNT: the Gate at %s was cleared by %s.", tostring(inc.label), by)
		end
		local left = 0
		for _, other in h.gates do
			if not other.cleared then
				left += 1
			end
		end
		E.announce(string.format("BIG HUNT: the Gate at %s is cleared (%s). %s", tostring(g.label), by, if left > 0 then (left .. " to go.") else "That was the last one."), "good", false)
		if ev then
			ev.objective = if left > 0 then string.format("Clear the hunt Gates: %d of %d done. Walk into one with your party.", #h.gates - left, #h.gates) else ev.objective
			h.goal = ev.objective
		end
		tellAll(false)
	end

	-- ── the event kind (server/HunterLive/Events) ──
	E.REWARD.bigHunt = cfg.reward
	E.KINDS.bigHunt = {
		start = function(ev: any, opts: any)
			local h = opts.hunt
			ev.hunt = h
			h.ev = ev
			ev.title = "THE BIG HUNT"
			ev.sub = string.format("%s-rank · %d Gates · %d squads", W.LETTERS[h.rank], #h.gates, #h.squads)
			ev.objective = string.format("Clear the hunt Gates: 0 of %d done. Walk into one with your party.", #h.gates)
			ev.endsAt = os.clock() + cfg.maxSeconds
			ev.marks = {}
			for _, g in h.gates do
				table.insert(ev.marks, g.pos)
			end
			ev.noStartCine = false
			ev.startText = string.format("THE BIG HUNT HAS BEGUN: %d %s-rank Gates are open across the city. Walk into one with your party. Clear them all and the Hunt boss comes out.", #h.gates, W.LETTERS[h.rank])
			-- (signing up counts for a little, so nobody who came is left out of the pay)
			for p in h.signed do
				E.scoreOf(ev, p).pts += 0.5
				-- (they asked for it: they hear that it starts, whatever else the city said lately)
				if L.S.HunterLive.voice then
					L.S.HunterLive.voice.took(p)
					Kit.notice(L, { p }, { key = "bigHunt", level = "important", tone = "warning", title = "BIG HUNT", text = ev.startText })
				end
			end
		end,
		step = function(ev: any, now: number)
			local h = ev.hunt
			E.sweep(ev)
			if h.stage == "gates" then
				local left = 0
				for _, g in h.gates do
					if not g.cleared then
						-- (a Gate that closed by itself counts as the Association's)
						if not table.find(L.incidents, g.inc) then
							gateCleared(h, g, "the Association", nil, nil)
						else
							-- is a party inside? then the squad waits for them
							local inside = false
							if D then
								for p in L.walking do
									local inst = D.of(p)
									if inst and inst.gateKey ~= nil and inst.gateKey == g.inc.key and not inst.done then
										inside = true
									end
								end
							end
							if inside then
								g.clearAt = math.max(g.clearAt or 0, now + 20)
							elseif g.squad and g.clearAt and now >= g.clearAt then
								gateCleared(h, g, g.squad.name, nil, g.squad)
							end
						end
					end
					if not g.cleared then
						left += 1
					end
				end
				if left == 0 then
					releaseBoss(h, ev, now)
				end
			elseif h.stage == "boss" then
				local m = h.boss
				if not m or m.hum.Health <= 0 or Kit.gone(m.model) then
					-- (the squads' part in the boss: what the players didn't deal)
					local dealt = 0
					for _, c in ev.scores do
						dealt += c.bossDealt or 0
					end
					local rest = math.max(0, (h.bossMax or 0) - dealt)
					for _, sq in h.squads do
						sq.score += (rest / math.max(1, h.bossMax or 1)) * 10 / math.max(1, #h.squads)
					end
					E.finish(ev, "won", string.format("THE BIG HUNT IS WON: %s fell at the plaza. Every Hunter who took part is being paid, and the top three get first pick.", h.bossName))
					return
				end
			end
			if now >= ev.endsAt then
				E.finish(ev, "over", "The Big Hunt ran out of time. The Association is closing what's left.")
			end
		end,
		hurt = function(ev: any, m: any, amount: number, player: any)
			if m == ev.hunt.boss then
				local c = E.scoreOf(ev, player)
				c.bossDealt = (c.bossDealt or 0) + amount
			end
		end,
		view = function(ev: any, player: any, v: any)
			local h = ev.hunt
			local done = 0
			for _, g in h.gates do
				if g.cleared then
					done += 1
				end
			end
			v.progress = { have = done, need = #h.gates, label = "Gates cleared" }
			if h.boss and h.boss.hum and h.stage == "boss" then
				v.boss = { name = h.bossName, hp = math.max(0, math.floor(h.boss.hum.Health)), maxHp = math.floor(math.max(1, h.boss.hum.MaxHealth)), phase = 1, phases = 1 }
			end
			local top = {}
			for i, e in ranking(h) do
				if i <= 5 then
					table.insert(top, { name = e.name, dealt = e.pts, squad = e.squad or nil })
				end
			end
			v.top = top
			v.signed = h.signed[player] == true or nil
		end,
		finish = function(ev: any, outcome: string)
			local h = ev.hunt
			h.state = "done"
			h.outcome = outcome
			local list = ranking(h)
			-- hunt Gates still open close; the squads go home
			for _, g in h.gates do
				local inc = g.inc
				if inc and not g.cleared and table.find(L.incidents, inc) and not inc.closing then
					inc.closing = true
					inc.closeAt = (os.clock() - inc.t0) + 6
				end
			end
			for _, sq in h.squads do
				removeSquad(sq)
			end
			uninvite(h)
			-- the top three players: first pick
			local rankedPlayers = {}
			for _, e in list do
				if e.player and e.pts >= 1 then
					table.insert(rankedPlayers, e.player)
				end
			end
			local loot = {}
			if outcome == "won" then
				loot = Kit.topLoot(L, rankedPlayers, cfg.topLoot, h.rank, "the Big Hunt")
			end
			for i, p in rankedPlayers do
				local life = lifeOfPlayer(p)
				if life then
					life.flags.hunt_joined = true
					if i == 1 and outcome == "won" then
						life.flags.hunt_top = true
					end
				end
				-- (the top three of a hunt that was won: the title "Hunt Podium")
				if i <= 3 and outcome == "won" and L.progress and L.progress.count and L.S.sessions[p] then
					pcall(L.progress.count, p, L.S.sessions[p], "huntTop3", 1)
				end
			end
			local rows = {}
			for i, e in list do
				if i <= 8 then
					table.insert(rows, { place = e.place, name = e.name, pts = e.pts, squad = e.squad or nil, userId = e.userId })
				end
			end
			H.last = { id = h.id, rank = h.rank, outcome = outcome, ranking = rows, at = os.time() }
			for player in L.walking do
				if player.Parent then
					tell(player, { bigHuntEnd = { outcome = outcome, rank = h.rank, ranking = rows, loot = loot[player] } })
				end
			end
			if L.lifeNews then
				local top = list[1]
				pcall(L.lifeNews, nil, string.format("LIVE: The Big Hunt is over (%s). Top of the ranking: %s.", if outcome == "won" then "won" else "called off", if top then tostring(top.name) else "nobody"), if outcome == "won" then "good" else "plain")
			end
			H.hunt = nil
			H.nextAt = Kit.schedule(os.clock(), cfg.every, rng)
			tellAll(false)
		end,
	}

	-- the board closes: the Gates open
	function H.begin(): any?
		local h = H.hunt
		if not h or h.state ~= "posted" then
			return nil
		end
		-- (squads that hadn't signed yet sign now)
		for _, sq in h.pendingSquads or {} do
			table.insert(h.squads, sq)
		end
		h.pendingSquads = {}
		local signed = signedList(h)
		local want = h.sitesWanted or W.huntGates(#signed)
		local free = E.shuffle(E.freeSites())
		local picks = {}
		for _, s in free do
			local ok = true
			for _, o in picks do
				if Kit.flat(o.pos, s.pos) < 90 then
					ok = false
				end
			end
			for _, inc in L.incidents do
				if Kit.flat(inc.pos, s.pos) < 60 then
					ok = false
				end
			end
			if ok then
				table.insert(picks, s)
			end
			if #picks >= want then
				break
			end
		end
		h.state = "running"
		h.stage = "gates"
		for k, site in picks do
			local inc = L.spawnIncident({ rank = h.rank, kind = "gate", site = site })
			if inc then
				inc.bigHunt = h.id
				inc.broke, inc.unseen, inc.late = false, nil, nil
				inc.at.discovered, inc.at.police, inc.at.assoc, inc.at.raid, inc.at.breakAt = 1, 3, 5, nil, nil
				inc.readRank = h.rank
				inc.headline = string.format("BIG HUNT: a %s-rank hunt Gate at %s.", W.LETTERS[h.rank], tostring(inc.label))
				if L.gates and L.gates.liveKey then
					inc.key = L.gates.liveKey(inc)
				end
				local g: any = { inc = inc, pos = inc.pos, label = inc.label }
				local sq = h.squads[k]
				if sq then
					g.squad = sq
					g.clearAt = os.clock() + cfg.squadClear[1] + rng:NextNumber() * (cfg.squadClear[2] - cfg.squadClear[1])
					standSquad(sq, inc.pos + Vector3.new(14, 3, 14), sq.n)
				end
				table.insert(h.gates, g)
			end
		end
		if #h.gates == 0 then
			-- (no room for a Gate anywhere: the hunt is called off, nobody is charged)
			E.announce("The Big Hunt was called off: the city has no room for its Gates right now.", "plain", false)
			uninvite(h)
			H.hunt = nil
			H.nextAt = os.clock() + 300
			tellAll(false)
			return nil
		end
		do
			local first = Monsters.KINDS[h.rank] and Monsters.KINDS[h.rank][1]
			local kind = (E.keeperKind and E.keeperKind(first, h.rank)) or first
			local def = kind and Monsters.DEFS[kind]
			h.bossName = "The Hunt's " .. tostring((def and def.name) or "Keeper")
		end
		for _, p in signed do
			H.invite(h, p)
		end
		local ev = E.begin("bigHunt", { at = h.gates[1].pos, rank = h.rank, presence = nil }, { hunt = h })
		if not ev then
			for _, g in h.gates do
				g.inc.closing = true
				g.inc.closeAt = (os.clock() - g.inc.t0) + 4
			end
			uninvite(h)
			H.hunt = nil
			H.nextAt = os.clock() + 300
			return nil
		end
		tellAll(false)
		return ev
	end

	-- a walked Gate ended (init's onFinish): a hunt Gate cleared by its party
	function H.gateEnd(inst: any, outcome: string)
		-- (a Red Gate walked out of: the life remembers it, Events/Work_Cards)
		if inst.kind == "red" and outcome == "won" then
			for p, st in inst.players or {} do
				local life = st ~= "fled" and lifeOfPlayer(p)
				if life then
					life.flags.red_cleared = true
				end
			end
		end
		local h = H.hunt
		if not h or h.state ~= "running" or outcome ~= "won" or inst.gateKey == nil then
			return
		end
		for _, g in h.gates do
			if g.inc and g.inc.key == inst.gateKey and not g.cleared then
				local players = {}
				for p, st in inst.players or {} do
					if st ~= "fled" and p.Parent then
						table.insert(players, p)
					end
				end
				local host = inst.host
				gateCleared(h, g, if host then ((host.DisplayName or host.Name) .. "'s party") else "a party", players, nil)
			end
		end
	end

	local lastSecond = 0
	function H.step(now: number)
		if now - lastSecond < 1 then
			return
		end
		lastSecond = now
		local h = H.hunt
		if h and h.state == "posted" then
			-- squads sign up, one by one
			for i = #(h.pendingSquads or {}), 1, -1 do
				local sq = h.pendingSquads[i]
				if now >= sq.signAt then
					table.remove(h.pendingSquads, i)
					table.insert(h.squads, sq)
					E.announce(string.format("BIG HUNT: %s signed up (%d Hunters).", sq.name, sq.n), "plain", false)
					tellAll(false)
				end
			end
			if board then
				Kit.boardText(board, boardWords())
			end
			if now >= h.startsAt then
				H.begin()
			end
		elseif not h and cfg.auto ~= false then
			H.nextAt = H.nextAt or (now + cfg.first)
			if now >= H.nextAt and #E.cityPlayers() > 0 then
				-- (not on top of another big event)
				local busy = false
				for _, ev in E.list do
					if ev.kind == "worldBoss" or ev.kind == "saltwind" or ev.kind == "jeju" or ev.kind == "invasion" then
						busy = true
					end
				end
				if not busy and E.bigFree and not E.bigFree(now) then
					busy = true -- (something big began a moment ago: the hunt waits its turn)
				end
				if busy then
					H.nextAt = now + 120
				else
					if E.bigTake then
						E.bigTake(now, "bigHunt")
					end
					H.post()
				end
			end
		end
	end

	-- ── the board at the Association, and the handler ──
	task.spawn(function()
		local at = Map.marks and (Map.marks.hq_entrance or Map.marks.plaza)
		if not at or not L.world then
			return
		end
		board = Kit.board(L.world, {
			name = "HuntBoard", at = Map.boardSpots and Map.boardSpots.hunt or at + Vector3.new(-10, 3, 0), text = boardWords(), color = Color3.fromRGB(255, 120, 96),
			action = "Big Hunt board", object = "The Association",
			onUse = function(player: any)
				tell(player, { bigHunt = H.view(player), open = true })
			end,
		})
	end)
	local handlers = S.handlers
	if handlers then
		function handlers.hwHunt(player: any, _session: any, payload: any)
			local op = type(payload) == "table" and payload.op or "view"
			if op == "join" then
				local ok, why = H.join(player)
				return { ok = ok, error = why, hunt = H.view(player), toast = if ok then "You're signed up for the Big Hunt. Be in the city when it starts." else nil }
			elseif op == "leave" then
				local ok, why = H.leave(player)
				return { ok = ok, error = why, hunt = H.view(player) }
			end
			return { ok = true, hunt = H.view(player) }
		end
	end
	return H
end

return Hunts
