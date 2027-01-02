--[[
	THE LEVELER'S OWN PROGRESSION, ON THE SERVER (BitLeveling; the rules and every number: Hunter/Leveler; the idea:
	docs/LEVELER.md part A). It stands beside the long game (HunterLive/Progress) and changes three things for a life
	that is the Leveler, and for nobody else:

	  - what something is worth (Prog.leveler.worth, asked by Progress `grant`): by how far it stood over them
	  - where the level stops (Prog.leveler.wall): at a wall, until its deed is done
	  - what is counted: a Gate's own facts (hit or not, alone, potions, the boss's time), the day's three tasks, the
	    week's, the standing ones, the wall's deeds. Counted only here, from what the fight itself reports

	It listens where the fight already speaks: Dungeon's took, potion, lethal and noteCast, the passives (PW.traits), the
	plays (PW.plays.onHurt), the ways (PW.ways.blocked). Each is wrapped once, and passes on what it was given.

		Lv.of(session) -> lev | nil          the record (Hunter/Leveler), begun for a life that never had one
		Lv.did(player, session, on, facts, n)  something happened: every task and deed that wants it counts it
		Lv.view(session) -> table | nil      the window's (client/UI/LevelerPanel)
		Lv.goal(session) -> { text, why, progress } | nil     the goal strip's line
		Lv.facts(player) -> f | nil          this Hunter's own facts of the Gate they are in

	Handlers: hwLeveler -> { ok, lev = view }; hwLevelerPick { id } the task that pays half again as much today.
	To the player: { levNote = { text, title?, tone }, lev = view }, a second after a task was done, never more often.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
local Lev = require(Hunter:WaitForChild("Leveler")) :: any
local Progression = require(Hunter:WaitForChild("Progression")) :: any
local Attributes = require(Hunter:WaitForChild("Attributes")) :: any
local Authority = require(script.Parent:WaitForChild("Authority")) :: any

local Leveler = {}

function Leveler.install(L: any): any
	local S, sim, HW = L.S, L.sim, L.HW
	local walking, lifeOf, rankOf, classOf, event = L.walking, L.lifeOf, L.rankOf, L.classOf, L.event
	local Prog, D, PW = L.progress, L.dungeons, S.HunterLive.power
	local handlers = S.handlers
	local Lv: any = { Data = Lev }
	if not Prog then
		return Lv
	end

	local function isLeveler(session: any): boolean
		local life = session and lifeOf(session)
		return life ~= nil and type(life.flags) == "table" and life.flags.leveler == true
	end
	local function heirOf(session: any): boolean
		return Authority.awake(session)
	end
	local function levelOf(st: any): number
		return (Progression.levelOf(st.xp))
	end
	local function today(): number
		return math.floor((if Lv.clock then Lv.clock() else os.time()) / 86400)
	end
	local function playerOf(life: any): (any, any)
		for player, session in S.sessions do
			if lifeOf(session) == life then
				return player, session
			end
		end
		return nil, nil
	end

	-- ══ the record ══
	function Lv.of(session: any): any?
		if not isLeveler(session) then
			return nil
		end
		local st = Prog.stateOf(session)
		local level = levelOf(st)
		if type(st.lev) ~= "table" then
			st.lev = Lev.begin(level) -- (a Leveler from before this, or from this very minute)
		end
		local lev = st.lev
		-- (a level given by hand, or from before: what lies under it is behind them)
		local wall = Lev.nextWall(lev, heirOf(session))
		while wall and wall.at < level do
			lev.walls += 1
			wall = Lev.nextWall(lev, heirOf(session))
		end
		return lev
	end
	local function note(player: any, session: any, text: string, tone: string?)
		session.levNotes = session.levNotes or {}
		table.insert(session.levNotes, { text = text, tone = tone })
		session.levNoteAt = os.clock() + 1.1
	end
	Lv.note = note -- (the Authority's own lines go the same way: one notice, not two)
	-- (the day's three and the week's: dealt when first asked for)
	local function seedOf(player: any, session: any): number
		local life = lifeOf(session)
		return ((player and tonumber(player.UserId)) or 0) * 31 + (tonumber(life and life.seed) or 0) % 100003
	end
	function Lv.day(player: any, session: any): any?
		local lev = Lv.of(session)
		if not lev then
			return nil
		end
		local day, life = today(), lifeOf(session)
		if rankOf(session) <= 0 then
			return lev
		end
		if not lev.tasks or lev.tasks.day ~= day then
			if lev.now and lev.now.day ~= day then
				lev.was = lev.now
				lev.was.tasks = {}
				for _, t in (lev.tasks and lev.tasks.list) or {} do
					table.insert(lev.was.tasks, t.id)
				end
			end
			lev.now = { day = day, gates = 0, alone = 0, potions = 0, fell = 0, tasks = {} }
			lev.tasks = { day = day, list = Lev.deal(day * 7919 + seedOf(player, session) + (Lv.dealt or 0) * 101, { class = classOf(life), rank = rankOf(session), was = lev.was }) }
		end
		local week = math.floor((day + 3) / 7)
		if not lev.week or lev.week.week ~= week then
			lev.week = Lev.dealWeek(week * 13 + seedOf(player, session), lev.week and lev.week.id)
			lev.week.week = week
		end
		lev.now = lev.now or { day = day, gates = 0, alone = 0, potions = 0, fell = 0, tasks = {} }
		return lev
	end

	-- ══ a Gate's facts ══
	local facts: { [any]: { [any]: any } } = setmetatable({}, { __mode = "k" }) :: any
	local function instOf(player: any): any
		return D and D.of and D.of(player)
	end
	local function factsOf(inst: any, player: any): any?
		local session = S.sessions[player]
		if type(inst) ~= "table" or not isLeveler(session) then
			return nil
		end
		local t = facts[inst]
		if not t then
			t = {}
			facts[inst] = t
		end
		local f = t[player]
		if not f then
			f = { hit = 0, potions = 0, clean = 0, halls = 0, bossHits = 0, moves = 0, raw = 0, low = 1, alone = true, hallHit = 0, hallMoves = 0, hallDealt = 0, seen = {} }
			t[player] = f
		end
		f.gap = Lev.gap(rankOf(session), tonumber(inst.rank) or 1, inst.plus)
		f.kind = inst.kind
		f.beneath = inst.beneath ~= nil and inst.beneath ~= false or inst.story == "beneath_1" or nil
		return f
	end
	function Lv.facts(player: any): any?
		local inst = instOf(player)
		return if inst then factsOf(inst, player) else nil
	end
	local function company(inst: any): boolean
		local n = 0
		for _, st in inst.players or {} do
			n += if st ~= "fled" then 1 else 0
		end
		for _, r in inst.allies or {} do
			if r.ally and not r.risen and r.hum and r.hum.Health > 0 then
				n += 1
			end
		end
		return n > 1
	end
	-- a Gate's own boss is down (not one halfway, and not one somebody called up), whoever's blow it was: it counts
	-- for every Leveler still standing in there
	function Lv.bossDown(inst: any, air: any?)
		local b, t = inst.boss, facts[inst]
		local m = b and b.m
		if not t or not m or b.mid or b.levDone or not m.hum or m.hum.Health > 0 then
			return
		end
		b.levDone = true
		local Up = S.HunterLive.upgrades
		for player, g in t do
			local session = S.sessions[player]
			if session and inst.players and inst.players[player] ~= "fled" then
				if g.alone and company(inst) then
					g.alone = false
				end
				g.bossSecs = math.max(0, os.clock() - (tonumber(b.startedAt) or inst.startedAt or os.clock()))
				g.par = Lev.par(tonumber(inst.rank) or 1, if Up and Up.tierOf then Up.tierOf(session) else 0, inst.plus)
				local did = table.clone(g)
				did.air = air
				Lv.did(player, session, "boss", did)
			end
		end
	end
	-- a hall is done (read from the Gate itself four times a second, and once more when it ends)
	local function halls(inst: any)
		Lv.bossDown(inst)
		for player, f in facts[inst] or {} do
			for i, room in inst.rooms or {} do
				if room.state == "cleared" and not f.seen[i] then
					f.seen[i] = true
					if f.hallDealt > 0 then
						f.halls += 1
						local clean, bare = f.hallHit == 0, f.hallMoves == 0
						f.clean += if clean then 1 else 0
						local session = S.sessions[player]
						if session then
							Lv.did(player, session, "hall", { gap = f.gap, clean = clean, bare = bare })
						end
					end
					f.hallHit, f.hallMoves, f.hallDealt = 0, 0, 0
				end
			end
		end
	end

	-- ══ what is worth what ══
	local function raise(lev: any, source: string, n: number)
		if n > 0 then
			lev.over = math.min(1e7, lev.over + n)
			lev.won[source] = (lev.won[source] or 0) + n
		end
	end
	local own: any = {}
	function own.heir(session: any): boolean
		return Authority.has(session)
	end
	Prog.leveler = own
	own.of = Lv.of
	-- what this is worth to a Leveler. foe: what fell; inst: the Gate that ended (Progress says)
	function own.worth(player: any, session: any, amount: number, why: string, foe: any?, inst0: any?): number
		if why == "task" or why == "wall" then
			return amount
		end
		local inst = inst0 or instOf(player)
		local f = inst and factsOf(inst, player)
		if f and why ~= "feat" and Lev.OTHER[why] == nil then
			f.raw += amount
		end
		if why == "help" or why == "held" then
			task.defer(Lv.did, player, session, why, { gap = 0 })
		end
		if Lev.OTHER[why] then
			return amount * Lev.OTHER[why]
		end
		local gap = 0
		if foe then
			local r = math.clamp(math.floor(tonumber(foe.rank) or 1), 1, 6)
			gap = Lev.gap(rankOf(session), math.min(r, tonumber(foe.gateRank) or r), if inst then inst.plus else nil)
		elseif f then
			gap = f.gap
		end
		return amount * Lev.worth(gap)
	end
	-- the level stops at a wall: what may still be added to `xp`. Half of the rest waits behind it
	function own.wall(session: any, xp: number, gain: number): number
		local lev = Lv.of(session)
		local wall = lev and Lev.nextWall(lev, heirOf(session))
		if not wall or wall.at >= Progression.MAX_LEVEL then
			return gain
		end
		local edge = Progression.totalFor(wall.at + 1) - 1
		if xp + gain <= edge then
			return gain
		end
		local room = math.max(0, edge - xp)
		local most = 0
		for l = wall.at + 1, wall.at + 3 do
			most += Progression.xpFor(l) or 0
		end
		lev.held = math.min(most, lev.held + math.floor((gain - room) * 0.5))
		return room
	end
	-- the wall they stand at, or nil (nothing more comes in until it is down)
	function own.stands(session: any): any?
		local lev = Lv.of(session)
		local wall = lev and Lev.nextWall(lev, heirOf(session))
		return if wall and levelOf(Prog.stateOf(session)) >= wall.at then wall else nil
	end
	local function near(level: number, wall: any): boolean
		-- (its deeds count a little before you stand there: nobody has to do a hard thing twice)
		return level >= wall.at - Lev.before(wall.at)
	end

	local function broken(player: any, session: any, lev: any, wall: any)
		local st = Prog.stateOf(session)
		lev.walls += 1
		raise(lev, "wall", Lev.MARKS.wall)
		local held = lev.held
		lev.held = 0
		Prog.grant(player, session, held, "wall", { wallDown = { n = wall.n, name = wall.name, at = wall.at, points = Lev.WALL_POINTS, free = lev.walls == Lev.FREE_AT or nil } })
		if PW and PW.sync then
			PW.sync(session)
		end
		Prog.after(player, session)
		local more = if lev.walls == Lev.FREE_AT then "No stat of yours has a limit any more." elseif lev.walls < Lev.FREE_AT then string.format("Each stat can take %d more.", Lev.WALL_ROOM) else ""
		note(player, session, string.format("%s. The wall at %d is down. +%d points. %s", wall.name, wall.at, Lev.WALL_POINTS, more), "good")
		local life = lifeOf(session)
		if life and levelOf(st) >= 0 then
			life.flags.lev_walls = lev.walls
		end
		if player and player.Character then
			player.Character:SetAttribute("LevelerWalls", lev.walls)
		end
		for _, fn in Lv.onWall do
			pcall(fn, player, session, wall)
		end
	end
	Lv.onWall = {} :: { any }

	-- ══ something happened ══
	-- (row: a streak. What should have counted and didn't begins it again)
	local function add(t: any, on: string, f: any, have: number, need: number, n: number): number
		if t.on ~= on then
			return have
		end
		if t.want == nil or Lev.fits(t.want, f) then
			return math.min(need, have + n)
		end
		if t.row and not f.carried and (f.gap or 0) >= (t.want.gap or 0) then
			return 0
		end
		return have
	end
	local function dayDone(player: any, session: any, lev: any, t: any)
		t.have, t.done = t.need, true
		local picked = lev.tasks.pick == t.id
		t.picked = picked or nil
		raise(lev, "task", Lev.MARKS.day)
		local got = Prog.grant(player, session, Lev.pay(math.max(1, rankOf(session)), "day", picked), "task", { task = t.id })
		note(player, session, string.format("Today's, %s: done. +%s XP", Lev.taskById[t.id].name, Lv.comma(got)), "good")
	end
	local function weekDone(player: any, session: any, lev: any, w: any)
		local d = Lev.taskById[w.id]
		w.have, w.done = d.need, true
		raise(lev, "task", Lev.MARKS.week)
		local got = Prog.grant(player, session, Lev.pay(math.max(1, rankOf(session)), "week"), "task", { task = w.id })
		note(player, session, string.format("This week's, %s: done. +%s XP", d.name, Lv.comma(got)), "good")
	end
	-- (the mod menu's own hand: server/AdminTools/Latest `leveler`. what: "tasks", "day", "week", "to" a wall, "wall")
	function Lv.hand(player: any, session: any, what: string): (boolean, string?)
		local lev = Lv.of(session)
		if not lev then
			return false, "They aren't the Leveler."
		elseif what == "tasks" then
			-- (today again, with other tasks: as the day after would deal them)
			local had = lev.tasks
			lev.tasks = nil
			if had then
				lev.was = lev.was or { gates = 0, alone = 0, potions = 0, fell = 0 }
				lev.was.tasks = {}
				for _, t in had.list do
					table.insert(lev.was.tasks, t.id)
				end
			end
			Lv.dealt = (Lv.dealt or 0) + 1
			local l = Lv.day(player, session)
			return l ~= nil and l.tasks ~= nil, "They have no rank yet."
		end
		lev = Lv.day(player, session)
		if what == "day" then
			for _, t in (lev.tasks and lev.tasks.list) or {} do
				if not t.done then
					dayDone(player, session, lev, t)
					return true, Lev.taskById[t.id].name
				end
			end
			return false, "All three are done. Press Today's tasks for three new ones."
		elseif what == "week" then
			if lev.week and not lev.week.done then
				weekDone(player, session, lev, lev.week)
				return true, Lev.taskById[lev.week.id].name
			end
			return false, "This week's is done."
		end
		local wall = Lev.nextWall(lev, heirOf(session))
		local st = Prog.stateOf(session)
		if not wall then
			-- (every one is down: from the first again)
			lev.walls, lev.wall, st.xp = 0, {}, 0
			wall = Lev.nextWall(lev, heirOf(session))
		end
		if levelOf(st) < wall.at then
			st.xp = Progression.totalFor(wall.at)
		end
		if what == "wall" then
			broken(player, session, lev, wall)
		else
			Prog.after(player, session)
		end
		return true, string.format("%s, at %d", wall.name, wall.at)
	end
	function Lv.did(player: any, session: any, on: string, f: any, n: number?)
		local lev = Lv.day(player, session)
		if not lev or not player then
			return
		end
		local k, rank = n or 1, math.max(1, rankOf(session))
		-- the day's three
		for _, t in (lev.tasks and lev.tasks.list) or {} do
			if not t.done then
				t.have = add(Lev.taskById[t.id], on, f, t.have, t.need, k)
				if t.have >= t.need then
					dayDone(player, session, lev, t)
				end
			end
		end
		-- the week's
		local w = lev.week
		if w and not w.done then
			local d = Lev.taskById[w.id]
			w.have = add(d, on, f, w.have, d.need, k)
			if w.have >= d.need then
				weekDone(player, session, lev, w)
			end
		end
		-- the standing ones
		for _, d in Lev.STAND do
			local at = lev.stand[d.id] or 0
			if at < 3 and d.on == on and Lev.fits(d.want, f) then
				lev.count[d.id] = (lev.count[d.id] or 0) + k
				if lev.count[d.id] >= d.need[at + 1] then
					lev.stand[d.id] = at + 1
					lev.extra = (lev.extra or 0) + Lev.PAY.standPoints[at + 1]
					raise(lev, "task", Lev.MARKS.stand[at + 1])
					Prog.grant(player, session, Lev.pay(rank, "stand", at + 1), "task", { task = d.id })
					note(player, session, string.format("Always there, %s: step %d of 3. +%d points", d.name, at + 1, Lev.PAY.standPoints[at + 1]), "good")
				end
			end
		end
		-- the wall's
		local wall = Lev.nextWall(lev, heirOf(session))
		if wall and near(levelOf(Prog.stateOf(session)), wall) then
			for _, d in wall.deeds do
				local have = add(d, on, f, lev.wall[d.id] or 0, d.need, k)
				lev.wall[d.id] = if have > 0 then have else nil
				if have >= d.need then
					broken(player, session, lev, wall)
					break
				end
			end
		end
		for _, fn in Lv.onDid do
			pcall(fn, player, session, on, f, k)
		end
	end
	Lv.onDid = {} :: { any } -- (the Authority's own missions: server/HunterLive/Authority)
	function Lv.comma(n: number): string
		local s = tostring(math.floor(n + 0.5))
		local out = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
		local r = string.reverse(out)
		return if string.sub(r, 1, 1) == "," then string.sub(r, 2) else r
	end

	-- ══ where the fight speaks ══
	local function rootOf(player: any): any
		local ch = player and player.Character
		return ch and ch:FindFirstChild("HumanoidRootPart")
	end
	if D then
		local took0, potion0, lethal0, cast0 = D.took, D.potion, D.lethal, D.noteCast
		function D.took(player: any, amount: number)
			took0(player, amount)
			local f = amount > 0 and Lv.facts(player)
			if f then
				f.hit += 1
				f.hallHit += 1
				local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if h and h.MaxHealth > 0 then
					f.low = math.min(f.low, math.max(0, h.Health / h.MaxHealth))
				end
			end
		end
		function D.potion(player: any, ...): boolean
			local yes = potion0(player, ...)
			local f = yes and Lv.facts(player)
			if f then
				f.potions += 1
			end
			return yes
		end
		function D.lethal(player: any, ...): boolean
			local w = walking[player]
			local had = w and w.potions or 0
			local yes = lethal0(player, ...)
			local f = Lv.facts(player)
			if f and yes then
				f.low = math.min(f.low, 0.02)
				f.hit += 1
				f.hallHit += 1
				if w and (w.potions or 0) < had then
					f.potions += 1
				end
			end
			return yes
		end
		function D.noteCast(player: any, ab: any)
			cast0(player, ab)
			local session = S.sessions[player]
			if not isLeveler(session) then
				return
			end
			local f = Lv.facts(player)
			if f then
				f.moves += 1
				f.hallMoves += 1
			end
			if ab and (ab.kind == "heal" or (tonumber(ab.heal) or 0) > 0) then
				local ch = player.Character
				if f or (ch and (tonumber(ch:GetAttribute("CombatUntil")) or 0) > workspace:GetServerTimeNow()) then
					Lv.did(player, session, "mend", { gap = 0 })
				end
			end
		end
	end
	if PW and PW.traits then
		local T = PW.traits
		local struck0, slipped0, parried0 = T.struck, T.slipped, T.parried
		function T.struck(player: any, life: any, m: any, amount: number): number
			local left = struck0(player, life, m, amount)
			if left > 0 and m and (m.boss or m.raidBoss) then
				local f = Lv.facts(player)
				if f then
					f.bossHits += 1
				end
			end
			return left
		end
		function T.slipped(player: any, life: any)
			slipped0(player, life)
			local session = S.sessions[player]
			if isLeveler(session) then
				Lv.did(player, session, "slip", { gap = 0 })
			end
		end
		function T.parried(player: any, life: any)
			parried0(player, life)
			local session = S.sessions[player]
			if isLeveler(session) then
				Lv.did(player, session, "turn", { gap = 0 })
				Lv.did(player, session, "guard", { gap = 0 })
			end
		end
	end
	if PW and PW.ways and PW.ways.blocked then
		local blocked0 = PW.ways.blocked
		function PW.ways.blocked(player: any, ...)
			blocked0(player, ...)
			local session = S.sessions[player]
			if isLeveler(session) then
				Lv.did(player, session, "guard", { gap = 0 })
			end
		end
	end
	local lastHit: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
	if PW and PW.plays and PW.plays.onHurt then
		local onHurt0 = PW.plays.onHurt
		function PW.plays.onHurt(player: any, m: any, amount: number, basic: boolean)
			onHurt0(player, m, amount, basic)
			local session = player and S.sessions[player]
			if not session or amount <= 0 or not isLeveler(session) then
				return
			end
			lastHit[m] = { move = not basic, player = player }
			local f = Lv.facts(player)
			if f then
				f.hallDealt += amount
			end
			local w = walking[player]
			if basic and w and w.blowEnd and w.levBlow ~= w.blowId then
				w.levBlow = w.blowId
				Lv.did(player, session, "string", { gap = 0 })
			end
		end
	end

	-- what fell (init's killHooks, after its XP)
	function Lv.kill(m: any, life: any)
		if type(life) ~= "table" or type(life.flags) ~= "table" or life.flags.leveler ~= true or m.summoned then
			return
		end
		local player, session = playerOf(life)
		if not player or not session then
			return
		end
		local inst = instOf(player)
		local r = math.clamp(math.floor(tonumber(m.rank) or 1), 1, 6)
		local root, mr = rootOf(player), m.model and m.model.PrimaryPart
		local flat = if root and mr then Vector3.new(root.Position.X - mr.Position.X, 0, root.Position.Z - mr.Position.Z) else nil
		local hit = lastHit[m]
		local f = {
			gap = Lev.gap(rankOf(session), math.min(r, tonumber(m.gateRank) or r), if inst then inst.plus else nil),
			elite = m.elite ~= nil and m.elite ~= false or nil, move = hit ~= nil and hit.move == true or nil,
			far = flat ~= nil and flat.Magnitude >= 20 or nil,
			behind = flat ~= nil and flat.Magnitude > 0.1 and mr.CFrame.LookVector:Dot(flat.Unit) < -0.25 or nil,
			air = m.heldBy ~= nil or nil,
		}
		if not m.boss then
			Lv.did(player, session, "foe", f)
		end
		if inst then
			Lv.bossDown(inst, f.air)
		end
	end

	-- a Gate is over (init's gateEndHooks, after its XP)
	function Lv.gateEnd(inst: any, outcome: string)
		halls(inst)
		for player in inst.players or {} do
			local session = S.sessions[player]
			local f = session and factsOf(inst, player)
			if f and not f.over then
				f.over = true
				local lev = Lv.day(player, session) :: any
				local story = type(inst.story) == "string" and S.Content and type(S.Content.practiceGates) == "table" and S.Content.practiceGates[inst.story] ~= nil
				local carried = inst.carried and inst.carried[player]
				local safe = story or (inst.storyDef and inst.storyDef.safe) or carried
				if lev and not safe then
					if company(inst) then
						f.alone = false
					end
					lev.now.gates += 1
					lev.now.alone += if f.alone then 1 else 0
					lev.now.potions += f.potions
					f.noneDown = f.beneath and true or nil
					for _, other in facts[inst] or {} do
						if other.fell then
							f.noneDown = nil
						end
					end
					if outcome == "won" and inst.players[player] ~= "fled" then
						-- (what nobody else would have tried: a share of all this Gate paid them)
						local list, share, marks = Lev.feats(f)
						for _, x in list do
							if f.gap >= 0 then
								raise(lev, x.id, Lev.featById[x.id].marks * x.n)
							end
						end
						local _ = marks
						if f.gap >= 1 then
							raise(lev, "above", Lev.MARKS.above * f.gap)
						end
						if inst.kind == "red" and f.gap >= 0 then
							raise(lev, "red", Lev.MARKS.red)
						end
						if share > 0 then
							Prog.grant(player, session, f.raw * share, "feat", { feats = list })
						end
						Lv.did(player, session, "gate", f)
					else
						lev.now.fell += if outcome == "lost" then 1 else 0
						-- (a streak ends with a Gate that wasn't won)
						Lv.did(player, session, "gate", { gap = 9, lost = true, potions = 99, alone = false, hit = 1 })
					end
					if PW and PW.sync then
						PW.sync(session)
						Prog.after(player, session)
					end
				end
			end
		end
	end

	local nextT = 0
	function Lv.step(now: number)
		if now < nextT then
			return
		end
		nextT = now + 0.25
		for player in walking do
			local session = S.sessions[player]
			if session and isLeveler(session) then
				local inst = instOf(player)
				if inst and not inst.done then
					local f = factsOf(inst, player)
					if f and f.alone and company(inst) then
						f.alone = false
					end
					if f and inst.players[player] == "down" then
						f.fell = true
					end
					halls(inst)
				end
				local ch = player.Character
				if ch and session.levWorn ~= ch then
					session.levWorn = ch
					local lev = Lv.day(player, session)
					ch:SetAttribute("LevelerWalls", lev and lev.walls or 0)
				end
			end
			if session and session.levNotes and now >= (session.levNoteAt or 0) then
				-- (everything that was done at once is one line)
				local texts = {}
				for _, x in session.levNotes do
					table.insert(texts, x.text)
				end
				session.levNotes = nil
				pcall(function()
					event:FireClient(player, { levNote = { text = table.concat(texts, "\n"), n = #texts } })
				end)
			end
		end
	end

	-- ══ the window, and the goal strip ══
	function Lv.view(session: any, player0: any?): any?
		local player = player0
		if not player then
			for p, s in S.sessions do
				if s == session then
					player = p
				end
			end
		end
		local lev = Lv.day(player, session)
		if not lev then
			return nil
		end
		local st, life, rank = Prog.stateOf(session), lifeOf(session), rankOf(session)
		local level, into, need = Progression.levelOf(st.xp)
		local heir = heirOf(session)
		local wall = Lev.nextWall(lev, heir)
		local sh = PW.sheet(life)
		local total, cap = PW.allow(session)
		local pts = life.trained or {}
		local share, health = PW.ownOf(life)
		local usual = Attributes.CAP[math.clamp(rank, 0, 6)]
		local out: any = {
			level = level, into = into, need = need, rank = rank, class = classOf(life), walls = lev.walls, of = Lev.wallsOf(heir), held = lev.held,
			over = lev.over, own = share, health = health, how = Lev.HOW, left = math.max(0, total - Attributes.spent(pts)), cap = if cap >= 2000 then nil else cap,
			tasks = {}, stand = {}, won = {}, stats = {}, tomorrow = (today() + 1) * 86400,
		}
		if wall then
			out.wall = { n = wall.n, at = wall.at, name = wall.name, line = wall.line, heir = wall.heir, here = level >= wall.at, near = near(level, wall), deeds = {} }
			for i, d in wall.deeds do
				out.wall.deeds[i] = { say = d.say, have = lev.wall[d.id] or 0, need = d.need }
			end
		end
		for i, t in (lev.tasks and lev.tasks.list) or {} do
			local d = Lev.taskById[t.id]
			out.tasks[i] = { id = t.id, name = d.name, say = Lev.say(d, t.need), have = t.have, need = t.need, done = t.done, picked = lev.tasks.pick == t.id, kind = d.kind, xp = Lev.pay(math.max(1, rank), "day", lev.tasks.pick == t.id) }
		end
		if lev.week then
			local d = Lev.taskById[lev.week.id]
			out.week = { id = d.id, name = d.name, say = d.say, have = lev.week.have, need = d.need, done = lev.week.done, xp = Lev.pay(math.max(1, rank), "week") }
		end
		for i, d in Lev.STAND do
			local at = lev.stand[d.id] or 0
			out.stand[i] = { id = d.id, name = d.name, say = d.say, step = at, have = lev.count[d.id] or 0, need = d.need[math.min(3, at + 1)], done = at >= 3 or nil }
		end
		for _, s in Lev.SOURCES do
			if (lev.won[s.id] or 0) > 0 then
				table.insert(out.won, { id = s.id, name = s.name, n = lev.won[s.id] })
			end
		end
		table.sort(out.won, function(a, b)
			return a.n > b.n
		end)
		local worn = sh.live.stats or {}
		for i, k in Attributes.STATS do
			local put = tonumber(pts[k]) or 0
			local felt, on = Lev.felt(put, usual), tonumber(worn[k]) or 0
			out.stats[i] = { id = k, name = Attributes.NAMES[k], value = math.floor(sh.stats[k] + 0.5), life = math.floor(sh.stats[k] - felt - on + 0.5), worn = math.floor(on + 0.5), put = put, felt = math.floor(felt + 0.5) }
		end
		out.heir = Authority.view(session)
		return out
	end
	-- what to do now, in one line: the wall they stand at, or the day's task that is furthest along
	function Lv.goal(session: any): any?
		local player = nil
		for p, s in S.sessions do
			if s == session then
				player = p
			end
		end
		local lev = Lv.day(player, session)
		if not lev or rankOf(session) <= 0 then
			return nil
		end
		local wall = own.stands(session)
		if wall then
			local best = wall.deeds[1]
			for _, d in wall.deeds do
				if (lev.wall[d.id] or 0) / d.need > (lev.wall[best.id] or 0) / best.need then
					best = d
				end
			end
			return { wall = true, text = "Break the wall: " .. wall.name, why = best.say .. " Until then your level stands still.", progress = (lev.wall[best.id] or 0) / best.need }
		end
		local best, share = nil, -1
		for _, t in (lev.tasks and lev.tasks.list) or {} do
			local x = t.have / t.need + (if lev.tasks.pick == t.id then 2 else 0)
			if not t.done and x > share then
				best, share = t, x
			end
		end
		if not best then
			return nil
		end
		local d = Lev.taskById[best.id]
		return { text = d.name, why = string.format("Today's: %s%s", Lev.say(d, best.need), if best.need > 1 then string.format(" %d of %d.", best.have, best.need) else ""), progress = best.have / best.need }
	end
	function handlers.hwLeveler(player, session)
		local v = Lv.view(session, player)
		if not v and Authority.has(session) then
			-- (a later life that hasn't taken it up: the one page that is the player's)
			v = { only = true, heir = Authority.view(session) }
		end
		return if v then { ok = true, lev = v } else { ok = false, error = "Only the Leveler has this page." }
	end
	function handlers.hwLevelerPick(player, session, payload)
		local id = type(payload) == "table" and payload.id or nil
		local lev = Lv.day(player, session)
		if not lev or type(id) ~= "string" then
			return { ok = false, error = "Only the Leveler has this page." }
		end
		local mine, now = nil, nil
		for _, t in lev.tasks and lev.tasks.list or {} do
			mine = if t.id == id then t else mine
			now = if t.id == lev.tasks.pick then t else now
		end
		if not mine or mine.done then
			return { ok = false, error = "That one isn't open today." }
		end
		if now and now.done then
			return { ok = false, error = "Today's choice is done already. A new one tomorrow." }
		end
		lev.tasks.pick = id
		return { ok = true, lev = Lv.view(session, player), toast = Lev.taskById[id].name .. " pays half again as much today." }
	end
	-- (somebody just became the Leveler, or took the Authority up: their page is ready at once)
	table.insert(Authority.onTaken, function(player: any, session: any)
		Lv.day(player, session)
		if PW and PW.sync then
			PW.sync(session)
		end
		Prog.refresh(player, session)
	end)
	return Lv
end

return Leveler
