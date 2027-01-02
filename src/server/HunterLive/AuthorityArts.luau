--[[
	WHAT AN HEIR CAN DO, AND HOW THEY WALK THE PATH (BitLeveling; the numbers: Hunter/Authority, who is one:
	HunterLive/Authority, which installs this; the Gates: Games/BitLeveling/HeirTrials).

		Arts.use(player, session, { n?, aim? }) -> { ok, n, cool } | { ok = false, error?, left? }
		Arts.edge(m, life) -> share       asked by every blow on a foe that was read (HunterLive/init, hurt)
		Arts.rule(rule, m, player) -> bool    a trial's own guard: is it open to this Hunter? (HunterLive/ClassTrial)
		Arts.cools(player) -> { [n] = seconds left }
		Arts.step(now)   Arts.kill(m, life)   Arts.gateEnd(inst, outcome)     the work kit's

	Everything is asked here again on every press: an heir, in a life that took it up, far enough on the path, alive, not
	held, off its cooldown, with the MP for it. Nothing from the client but which of the five, and where they look.

	A use counts only when it did something to a foe not far under their rank; the missions count what the fight itself
	reports. The next form is there the moment both are enough: one short line, saved at once.
]]
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
local Data = require(Hunter:WaitForChild("Authority")) :: any
local Progression = require(Hunter:WaitForChild("Progression")) :: any

local Arts = {}
local V = Vector3.new
local SIDES = { "left", "right", "left", "right", "back" } -- (its back most seldom: that is the long way round)
local AFFIX = { "armor", "vampiric", "regenerating", "berserk", "summoner", "volatile" } -- (what the Hush takes off an elite)
-- a trial lends the ability it is about, and far more often than it will ever come again
local LENT = { 0.5, 0.42, 0.42, 0.25, 0.14 }
local TICK = 0.05

function Arts.install(L: any, A: any): any
	local S, D = L.S, L.dungeons
	local PW = S.HunterLive.power
	local H = PW and PW.playHelpers
	local AI = L.Npcs and L.Npcs.MonsterAI
	local walking, lifeOf = L.walking, L.lifeOf
	local X: any = {}
	local state: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any

	local function of(player: any): any
		local st = state[player]
		if not st then
			st = { cools = {}, hist = {}, hall = {} }
			state[player] = st
		end
		return st
	end
	local function flat(v: Vector3): Vector3
		local f = V(v.X, 0, v.Z)
		return if f.Magnitude > 0.05 then f.Unit else V(0, 0, -1)
	end
	local function v3(p: Vector3): { number }
		return { math.floor(p.X * 100) / 100, math.floor(p.Y * 100) / 100, math.floor(p.Z * 100) / 100 }
	end
	local function body(player: any): (any, any)
		local ch = player and player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		return if hum and hum.Health > 0 then root else nil, hum
	end
	local function instOf(player: any): any
		return D and D.of and D.of(player)
	end
	local function levelOf(session: any): number
		local st = session.profile.Data.hlProg
		return (Progression.levelOf(type(st) == "table" and tonumber(st.xp) or 0))
	end
	local function rankOf(session: any): number
		return math.max(1, L.rankOf(session) or 1)
	end
	local function ownerOf(life: any): (any, any)
		for player in walking do
			local session = S.sessions[player]
			if session and lifeOf(session) == life then
				return player, session
			end
		end
		return nil, nil
	end
	local function say(player: any, data: any)
		pcall(function()
			L.event:FireClient(player, { heir = data })
		end)
	end
	local function show(what: string, data: any)
		data.what = what
		L.fx("heir", data)
	end
	local function note(player: any, session: any, text: string)
		local Lv = S.HunterLive.leveler
		if Lv and Lv.note then
			Lv.note(player, session, text, "good")
		end
	end
	-- something every TICK for `secs`; step(seconds gone) returning false ends it
	local function loop(secs: number, step: (number) -> any, done: (() -> ())?)
		task.spawn(function()
			local from = os.clock()
			while os.clock() - from < secs do
				task.wait(TICK)
				local ok, go = pcall(step, os.clock() - from)
				if not ok then
					warn("[Authority] " .. tostring(go))
				end
				if not ok or go == false then
					break
				end
			end
			if done then
				done()
			end
		end)
	end

	-- ══ foes ══
	local function alive(m: any): boolean
		return m.hum ~= nil and m.hum.Health > 0 and m.model ~= nil and m.model.PrimaryPart ~= nil
	end
	local function posOf(m: any): any
		local r = m.model and m.model.PrimaryPart
		return r and r.Position
	end
	-- whoever is in reach, the nearest to what they look at first
	local function near(c: any, reach: number, fits: ((any) -> boolean)?): { any }
		local out, far = {}, {}
		for _, m in H.monstersIn(c.root.Position, reach) do
			if alive(m) and not m.rival and (m.inertUntil or 0) <= c.now and (not fits or fits(m)) then
				local p = posOf(m)
				far[m] = V(p.X - c.aim.X, 0, p.Z - c.aim.Z).Magnitude
				table.insert(out, m)
			end
		end
		table.sort(out, function(a, b)
			return far[a] < far[b]
		end)
		return out
	end
	local function first(list: { any }, n: number): { any }
		return table.move(list, 1, math.min(n, #list), 1, {})
	end
	-- is this foe worth learning from?
	local function worthy(c: any, m: any): boolean
		return (tonumber(m.rank) or 1) >= c.rank - 1 and not (c.inst and (c.inst.practice or c.inst.kind == "practice"))
	end
	local function bossOf(m: any): any
		local inst = m.dungeon and D and D.instanceOf and D.instanceOf(m.dungeon)
		return if inst and inst.boss and inst.boss.m == m then inst.boss else nil, inst
	end
	local function hit(player: any, session: any, m: any, times: number, weight: number)
		local life = lifeOf(session)
		if life and alive(m) then
			H.as(player, H.hurt, m, PW.unit(life, "skill") * times, life, nil, true, nil, nil, nil, weight)
		end
	end

	-- ══ growing ══
	local function grow(player: any, session: any, n: number)
		local rec = A.record(session)
		local a = Data.ABILITIES[n]
		while rec and Data.ready(rec, n) do
			rec.form[a.id] = Data.form(rec, n) + 1
			local f = rec.form[a.id]
			-- (THE SYSTEM writes it, in its own hand: client/Heir)
			say(player, { ev = "grown", n = n, form = f, view = A.view(session) })
			if PW.sync then
				PW.sync(session)
			end
			A.save(session)
		end
	end
	function X.used(player: any, session: any, n: number, k: number?)
		local rec = A.record(session)
		if rec and Data.form(rec, n) > 0 then
			local id = Data.ABILITIES[n].id
			rec.use[id] = math.min(1e7, (rec.use[id] or 0) + (k or 1))
			grow(player, session, n)
		end
	end
	function X.did(player: any, session: any, what: string, k: number?)
		local rec = A.awake(session) and A.record(session)
		if not rec then
			return
		end
		for _, m in Data.MISSIONS do
			local n = Data.byId[m.ability].n
			local have = tonumber(rec.done[m.id]) or 0
			if m.what == what and have < m.need and Data.form(rec, n) >= m.form - 1 and Data.form(rec, n) > 0 then
				rec.done[m.id] = math.min(m.need, have + (k or 1))
				if rec.done[m.id] >= m.need then
					note(player, session, "Mission, " .. m.name .. ": done.")
				end
				grow(player, session, n)
			end
		end
	end

	-- ══ 1. THE READING ══
	-- from which side a Hunter stands to it
	local function inside(m: any, root: any, side: string): boolean
		local r = m.model and m.model.PrimaryPart
		if not r then
			return false
		end
		local to, look = flat(root.Position - r.Position), flat(r.CFrame.LookVector)
		local dot = to.X * look.X + to.Z * look.Z
		if side == "back" then
			return dot < -0.35
		end
		-- (its own left and right, as it stands)
		local right = V(-look.Z, 0, look.X)
		local across = to.X * right.X + to.Z * right.Z
		return (if side == "right" then across else -across) > 0.5
	end
	-- what a boss will do, settled now and kept (Dungeon, bossPattern asks boss.told for the beat it was told of)
	local function foretell(m: any): (any, number?)
		local boss, inst = bossOf(m)
		local now = os.clock()
		if not boss or boss.own then
			return nil, nil
		end
		local at = math.max(0, (boss.nextPattern or now) - now)
		local beat = (boss.beat or 0) + 1
		if boss.told and boss.told.beat == beat then
			return boss.told.pick, at
		end
		if boss.signature then
			return boss.signature, at
		end
		if D.cunningOf and D.cunningOf(inst) and not boss.mid and (boss.phase or 1) >= D.Cunning.PHASE and now + at >= (boss.killAt or 0) then
			return "string", at
		end
		local pool = boss.pool or { "slam", "charge", "sweep", "cross" }
		local next1 = boss.queue and boss.queue[1]
		local pick = if next1 and table.find(pool, next1) then next1 else nil
		if not pick then
			pick = pool[math.random(#pool)]
			if pick == boss.lastMove then
				pick = pool[table.find(pool, pick) :: number % #pool + 1]
			end
		end
		if inst.raid and beat % 5 == 2 and not (boss.queue and #boss.queue > 0) then
			-- (what its own kind does: as Dungeon, bossPattern has it)
			local fam = m.def.family
			local style = if fam == "giants" or fam == "golems" or fam == "constructs" then 1 elseif fam == "dragonkin" or fam == "drakes" or fam == "elementals" then 2 elseif fam == "undead" or fam == "dark_elves" then 3 else 4
			pick = ({ "fault", "prism", "eclipse", "talons" })[1 + (style - 1 + math.floor(beat / 3)) % 4]
		end
		if boss.score and beat % 3 == 1 then
			return "overture", at
		elseif (inst.story == "ws_echo" or inst.story == "ws_breaker") and beat % 3 == 2 then
			return if inst.story == "ws_echo" then "redial" else "undertow", at
		end
		boss.told = { beat = beat, pick = D.rules.pick(inst, pick) }
		return boss.told.pick, at
	end
	local function read(c: any, list: { any }, secs: number, share: number): { any }
		local out = {}
		local id = c.player.UserId
		for _, m in list do
			local old = m.heirRead
			local side = if old and old.by == id and old.untilT > c.now then old.side else SIDES[math.random(#SIDES)]
			m.heirRead = { by = id, side = side, untilT = c.now + secs, share = share }
			m.heirKnown = m.heirKnown or {}
			m.heirKnown[id] = true
			local boss = bossOf(m)
			local pick, at = foretell(m)
			local words = if pick then Data.TOLD[pick] or Data.TOLD.own elseif boss then nil else Data.TOLD.blow
			table.insert(out, {
				model = m.model, side = side, time = secs, boss = boss ~= nil or nil,
				next = words and words[1] or nil, hint = if boss and words then words[2] else nil,
				at = if boss then at else math.max(0, (m.cool or 0) - c.now),
			})
		end
		return out
	end
	local DO: { (any) -> (boolean, string?, boolean?) } = {}
	DO[1] = function(c)
		local list = first(near(c, c.a.reach), c.a.foes)
		if #list == 0 then
			return false, "Nobody to read here."
		end
		say(c.player, { ev = "read", foes = read(c, list, c.a.time, c.a.side) })
		show("read", { by = c.player.UserId, model = list[1].model, at = v3(c.root.Position) })
		return true, nil, worthy(c, list[1])
	end
	function X.edge(m: any, life: any): number
		local r = m.heirRead
		m.heirIn = nil
		if not r or r.untilT < os.clock() then
			m.heirRead = nil
			return 0
		end
		local player = Players:GetPlayerByUserId(r.by)
		local session = player and S.sessions[player]
		if not session or lifeOf(session) ~= life then
			return 0
		end
		local root = body(player)
		if not root or not inside(m, root, r.side) then
			return 0
		end
		m.heirIn = true
		return r.share
	end

	-- ══ 2. THE LIFT ══
	local function put(m: any, at: Vector3)
		local r = m.model.PrimaryPart
		if r then
			pcall(function()
				m.model:PivotTo(m.model:GetPivot() + (at - r.Position))
				r.AssemblyLinearVelocity = Vector3.zero
			end)
		end
	end
	local serial = 0
	local function limp(m: any, dir: Vector3, secs: number)
		serial = (serial + 1) % 1000
		pcall(function()
			m.model:SetAttribute("Flung", string.format("%d|%.2f|%.2f|%.2f|fly", 8000 + serial, dir.X, dir.Z, secs)) -- (client/MonsterAnim)
		end)
	end
	local function light(m: any, form: number): boolean
		return not m.rival and not m.boss and not m.mid and not (m.def and m.def.boss) and (form >= 2 or not m.elite) and ((m.def and m.def.size) or 1) <= (if form >= 2 then 2.1 else 1.6)
	end
	DO[2] = function(c)
		local form = c.a.at
		local list = first(near(c, c.a.reach, function(m)
			return light(m, form)
		end), c.a.foes)
		local heavy = {}
		if c.a.boss > 0 then
			for _, m in first(near(c, c.a.reach, function(m)
				return bossOf(m) ~= nil
			end), 1) do
				H.stun(m, c.a.boss)
				local b = bossOf(m)
				b.nextPattern = math.max(b.nextPattern or 0, c.now + c.a.boss)
				table.insert(heavy, m)
			end
		end
		if #list + #heavy == 0 then
			return false, "Nothing light enough in reach."
		end
		local good, models = false, {}
		for _, m in heavy do
			table.insert(models, m.model)
			good = good or worthy(c, m)
		end
		local id = c.player.UserId
		local held: any = { of = {}, untilT = c.now + c.a.hold, a = c.a }
		for i, m in list do
			local at = posOf(m)
			local roof = 12
			pcall(function()
				roof = H.clearDistance(at, V(0, 1, 0), 14, m.model)
			end)
			held.of[m] = { from = at, high = math.clamp(7.5 + i % 3 * 1.3, 2, math.max(2, roof - 4)), k = i, at = at }
			m.heirAir, m.airUntil = id, c.now + c.a.hold + 0.6
			H.stun(m, c.a.hold + 0.5)
			limp(m, V(1, 0, 0), c.a.hold + 0.3)
			good = good or worthy(c, m)
			table.insert(models, m.model)
		end
		show("lift", { by = id, models = models, time = if #list > 0 then c.a.hold else c.a.boss, at = v3(c.root.Position) })
		if #list == 0 then
			return true, nil, good
		end
		local st = of(c.player)
		st.held = held
		loop(c.a.hold, function(t)
			if held.thrown then
				return false
			end
			local k = math.min(1, t / 0.4)
			for m, h in held.of do
				if not alive(m) then
					held.of[m] = nil
				else
					h.at = h.from + V(0, h.high * (1 - (1 - k) * (1 - k)) + math.sin(t * 3 + h.k * 2) * 0.4 * k, 0)
					put(m, h.at)
				end
			end
			return next(held.of) ~= nil
		end, function()
			if st.held == held then
				st.held = nil
			end
			if held.thrown then
				return
			end
			-- (not thrown: they come down where they were, and not softly)
			local live = {}
			for m, h in held.of do
				if alive(m) then
					put(m, h.from + V(0, 0.2, 0))
					hit(c.player, c.session, m, 0.6, 0.4)
					table.insert(live, v3(h.from))
				end
			end
			if #live > 0 then
				show("drop", { by = id, spots = live })
			end
		end)
		return true, nil, good
	end
	local function throw(c: any, held: any)
		held.thrown = true
		of(c.player).held = nil
		local id = c.player.UserId
		local aim = H.aimPoint(c.raw, c.root.Position, flat(c.root.CFrame.LookVector), 80)
		local met: { [any]: number } = {}
		local models = {}
		local n = 0
		for m, h in held.of do
			if not alive(m) then
				continue
			end
			n += 1
			table.insert(models, m.model)
			local from = posOf(m)
			local to = aim + V(math.sin(n * 2.4), 0, math.cos(n * 2.4)) * math.min(3.5, n * 0.8)
			local way = flat(to - from)
			local far = V(to.X - from.X, 0, to.Z - from.Z).Magnitude
			local free = math.max(1, H.clearDistance(V(from.X, h.from.Y + 1, from.Z), way, far + 2, m.model) - 2)
			local stop = math.min(far, free)
			local down = V(from.X + way.X * stop, h.from.Y, from.Z + way.Z * stop)
			local secs = math.clamp(stop / 95, 0.16, 0.6)
			limp(m, way, secs + 0.7)
			H.stun(m, secs + 0.7)
			m.airUntil = os.clock() + secs + 0.1
			local seen = { [m] = true }
			loop(secs, function(t)
				if not alive(m) then
					return false
				end
				local k = math.min(1, t / secs)
				local at = from:Lerp(down, k * k * 0.4 + k * 0.6)
				put(m, at)
				for _, o in H.monstersIn(at, 4.5) do
					if not seen[o] and not held.of[o] and alive(o) and not o.rival then
						seen[o] = true
						met[o] = (met[o] or 0) + 1
						o.heirHit = { by = id, t = os.clock() }
						-- (one big foe is not buried under the whole room: four of them count)
						if met[o] <= 4 then
							hit(c.player, c.session, o, held.a.hit * (if o.boss then 0.35 else 0.5), 0.5)
						end
						if light(o, 3) then
							H.stun(o, 0.6)
						end
						X.did(c.player, c.session, "struckWith")
					end
				end
				return true
			end, function()
				if alive(m) then
					put(m, down + V(0, 0.2, 0))
					m.heirHit = { by = id, t = os.clock() }
					hit(c.player, c.session, m, held.a.hit, 0.65)
				end
				show("land", { by = id, at = v3(down), dir = v3(way) })
			end)
		end
		if n > 0 then
			show("throw", { by = id, models = models, to = v3(aim), at = v3(c.root.Position) })
		end
		return n > 0
	end

	-- ══ 3. THE HUSH ══
	local function hush(m: any, secs: number)
		local now = os.clock()
		m.hushedAt = now
		m.hushedUntil = math.max(m.hushedUntil or 0, now + secs)
		if AI then
			pcall(AI.breakMend, m)
		end
		-- (what makes an elite one is off it for as long)
		if m.elite and not m.heirOff then
			local off: any = {}
			for _, k in AFFIX do
				off[k], m[k] = m[k], nil
			end
			if (m.shieldHp or 0) > 0 then
				off.shieldHp, m.shieldHp = m.shieldHp, 0
			end
			m.heirOff = off
			task.spawn(function()
				while alive(m) and (m.hushedUntil or 0) > os.clock() do
					task.wait(0.1)
				end
				m.heirOff = nil
				if alive(m) then
					for k, v in off do
						m[k] = v
					end
				end
			end)
		end
		pcall(function()
			m.model:SetAttribute("Hushed", Workspace:GetServerTimeNow() + secs)
		end)
	end
	-- is it drawing back right now: a mark of its own on the floor, or what it says on its way out?
	local function midWord(m: any, inst: any): boolean
		if m.heirSays and m.heirSays > os.clock() then
			return true
		end
		for _, t in (inst and inst.teles) or {} do
			if t.m == m then
				return true
			end
		end
		return m.mending ~= nil
	end
	DO[3] = function(c)
		local list = near(c, c.a.reach)
		if #list == 0 then
			return false, "Nobody to hush here."
		end
		local at = posOf(list[1])
		local group = {}
		for _, m in list do
			local p = posOf(m)
			if #group < c.a.foes and (#group == 0 or (p - at).Magnitude <= 24) then
				table.insert(group, m)
			end
		end
		local good, word, models = false, false, {}
		for _, m in group do
			local boss, inst = bossOf(m)
			local w = worthy(c, m)
			good = good or w
			if boss and w and midWord(m, inst) then
				word = true
			end
			hush(m, if boss or m.boss then c.a.boss else c.a.time)
			m.heirSays = nil
			table.insert(models, m.model)
		end
		if word then
			X.did(c.player, c.session, "midWord")
		end
		local st = of(c.player)
		st.hall.hushed = true
		show("hush", { by = c.player.UserId, models = models, time = c.a.time, at = v3(c.root.Position), word = word or nil })
		return true, nil, good
	end

	-- ══ 4. FOUR SECONDS ══
	DO[4] = function(c)
		local st = of(c.player)
		local room = c.inst and c.inst.at
		local best = nil
		for _, e in st.hist do
			if e.inst == c.inst and e.room == room and c.now - e.t <= 4.4 then
				-- (the oldest that still counts: the list runs from old to new. Never over a hole that has opened since)
				local ok, deep = pcall(H.under, e.cf.Position)
				if not ok or deep ~= nil then
					best = e
					break
				end
			end
		end
		if not best or c.now - best.t < 1 then
			return false, "Nothing to go back to yet."
		end
		local was, full = c.hum.Health, c.hum.MaxHealth
		local from = c.root.Position
		c.w.invulnUntil = math.max(c.w.invulnUntil or 0, c.now + c.a.safe)
		c.w.stunUntil, c.w.hushUntil = 0, 0 -- (whoever stood there wasn't held)
		c.player.Character:PivotTo(best.cf)
		if best.hp > was then
			c.hum.Health = math.min(full, was + (best.hp - was) * c.a.keep)
		end
		local cools = H.cools and H.cools[c.player]
		if c.a.cools > 0 and cools then
			for slot, t in cools do
				if type(t) == "number" and #slot == 1 and t > c.now then
					cools[slot] = math.max(0, t - c.a.cools)
					H.tell(c.player, { cooldown = { slot = slot, left = math.max(0, cools[slot] - c.now) } })
				end
			end
			for n, t in st.cools do
				st.cools[n] = if n ~= 4 then t - c.a.cools else t
			end
		end
		st.undoneAt = c.now
		st.hist = {}
		st.hall.back = c.inst
		show("back", { by = c.player.UserId, from = v3(from), at = v3(best.cf.Position), safe = c.a.safe })
		local good = was < best.hp - full * 0.05 and c.inst ~= nil and not c.inst.practice
		if good and was < full / 3 and c.hum.Health > full / 2 then
			X.did(c.player, c.session, "undone")
		end
		return true, nil, good
	end

	-- ══ 5. THE ORDER ══
	DO[5] = function(c)
		local list = near(c, c.a.reach)
		if #list == 0 then
			return false, "Nobody here to give an order to."
		end
		local id, good, models, most = c.player.UserId, false, {}, 0
		for _, m in list do
			local boss = bossOf(m)
			local secs = if boss or m.boss then c.a.boss else c.a.still
			H.stun(m, secs)
			hush(m, secs)
			m.busyUntil = math.max(m.busyUntil or 0, c.now + secs)
			if boss then
				boss.nextPattern = math.max(boss.nextPattern or 0, c.now + secs + 0.6)
			end
			m.heirStill = c.now + secs
			most = math.max(most, secs)
			good = good or worthy(c, m)
			if #models < 24 then
				table.insert(models, m.model)
			end
		end
		if #list >= 10 and good then
			X.did(c.player, c.session, "tenStill")
		end
		of(c.player).orderedAt = c.now
		show("order", { by = id, models = models, time = most, at = v3(c.root.Position), reach = c.a.reach })
		local inst = c.inst
		task.delay(most, function()
			local session = S.sessions[c.player]
			if session ~= c.session or not lifeOf(session) or instOf(c.player) ~= inst then
				return
			end
			local spots = {}
			for i, m in list do
				if alive(m) then
					if #spots < 24 then
						table.insert(spots, v3(posOf(m)))
					end
					m.heirOrder = { by = id, t = os.clock() + (i - 1) * 0.03 }
					task.delay((i - 1) * 0.03, hit, c.player, session, m, c.a.hit, 1.7)
				end
			end
			show("fall", { by = id, spots = spots })
		end)
		return true, nil, good
	end

	-- ══ the press ══
	local function no(text: string?, left: number?): any
		return { ok = false, error = text, left = left }
	end
	function X.use(player: any, session: any, payload: any): any
		if not A.awake(session) or not H then
			return no("Only an heir can do that.")
		end
		local life, w = lifeOf(session), walking[player]
		local root, hum = body(player)
		if not w or not root then
			return no(nil)
		end
		local rec = A.record(session)
		local inst = instOf(player)
		local trial = inst and inst.storyDef and inst.storyDef.heir
		local n = tonumber(type(payload) == "table" and payload.n) or trial or rec.pick or 1
		if n ~= math.floor(n) or not Data.ABILITIES[n] then
			return no(nil)
		end
		local a0 = Data.ABILITIES[n]
		local lent = trial == n and not (inst.done or false)
		local form = Data.form(rec, n)
		if form == 0 and lent then
			form = 1
		end
		if form == 0 then
			return no(string.format("%s isn't yours yet.", a0.name))
		end
		if not lent and not session.heirTest and n > Data.back(levelOf(session)) then
			return no(string.format("%s comes back to you at Hunter Level %d.", a0.name, Data.BACK[n]))
		end
		if L.arena and L.arena.of and L.arena.of(player) then
			return no("Not against another Hunter.")
		end
		local now = os.clock()
		if n ~= 4 and math.max(w.stunUntil or 0, w.hushUntil or 0) > now then
			return no("You can't, right now.")
		end
		local st = of(player)
		local raw = type(payload) == "table" and payload.aim or nil
		local c: any = { player = player, session = session, life = life, w = w, root = root, hum = hum, inst = inst, now = now, a = Data.of(n, form), rank = rankOf(session), raw = raw, lent = lent }
		if lent and n == 4 then
			c.a.keep = 1 -- (in there all of it comes back: without that nobody would see the end of it)
		end
		if n == 2 and st.held then
			local held = st.held
			if now - (held.untilT - held.a.hold) < 0.25 then
				return no(nil) -- (a key tapped twice in a hurry)
			end
			return { ok = throw(c, held), n = 2, thrown = true, left = math.max(0, (st.cools[2] or 0) - now) }
		end
		if (st.cools[n] or 0) > now then
			return no(nil, st.cools[n] - now)
		end
		local mana = H.mana(player)
		local cost = if mana then c.a.mp * mana.max else 0
		if mana and mana.cur < cost then
			return no("Not enough MP.")
		end
		c.aim = H.aimPoint(raw, root.Position, flat(root.CFrame.LookVector), c.a.reach or 60)
		st.cools[n] = now + 0.3 -- (whatever happens in there: one at a time)
		local done, why, good = DO[n](c)
		if not done then
			return no(why)
		end
		if mana then
			mana.cur = math.max(0, mana.cur - cost)
			H.showMana(player)
		end
		local cool = c.a.cool * (if lent then LENT[n] else 1)
		st.cools[n] = now + cool
		if good and not trial then
			X.used(player, session, n)
		end
		return { ok = true, n = n, cool = cool, hold = if n == 2 and st.held then c.a.hold else nil }
	end
	function X.cools(player: any): { [string]: number }
		local out, now = {}, os.clock()
		for n, t in of(player).cools do
			if t > now then
				out[tostring(n)] = math.floor((t - now) * 10) / 10
			end
		end
		return out
	end

	-- (the mod menu and the checks: all five at once, with nothing behind them)
	function X.reset(player: any)
		state[player] = nil
	end
	-- (their screen is told again how things stand, with the next step)
	function X.tell(player: any)
		if state[player] then
			state[player].hands = nil
		end
	end

	-- ══ a trial's own guard, and what happens in it ══
	function X.rule(rule: string, m: any, player: any): boolean
		local now, st = os.clock(), of(player)
		if rule == "weak" then
			local root = body(player)
			return m.heirRead ~= nil and root ~= nil and m.heirRead.untilT > now and inside(m, root, m.heirRead.side)
		elseif rule == "thrown" then
			return m.heirHit ~= nil and now - m.heirHit.t < 5
		elseif rule == "hushed" then
			return m.hushedAt ~= nil and now - m.hushedAt < 6.5
		elseif rule == "undone" then
			return st.undoneAt ~= nil and now - st.undoneAt < 8
		elseif rule == "ordered" then
			return st.orderedAt ~= nil and now - st.orderedAt < 7
		end
		return false
	end
	local function line(inst: any, text: string, tone: string?)
		for player in inst.players do
			if inst.players[player] == "in" then
				pcall(function()
					L.event:FireClient(player, { fx = "story", who = "", line = text, tone = tone })
				end)
			end
		end
	end
	-- (a blow nobody gets out of: never the last of anybody's Health)
	local function whole(inst: any, m: any, share: number, warn_: number)
		local room = inst.rooms[inst.at]
		local c = room.layout.center
		D.telegraph(inst, "circle", V(c.X, room.layout.floorY, c.Z), { radius = 400, most = share, motion = "nova" }, warn_, 1e7, m)
	end
	local function lead(inst: any): any -- (who the hall is against: its boss, or the first one standing)
		local b = inst.boss and inst.boss.m
		if b and alive(b) and not inst.boss.mid then
			return b
		end
		local room = inst.rooms[inst.at]
		for _, m in room and room.monsters or {} do
			if alive(m) then
				return m
			end
		end
		return nil
	end
	local TW: { (any, any, any, number) -> () } = {}
	TW[1] = function(inst, player, t, now)
		-- every one of them is read for you, and each thing the keeper does is said before it does it
		local root = body(player)
		local session = S.sessions[player]
		if not root then
			return
		end
		local c = { player = player, session = session, now = now, root = root, rank = rankOf(session), inst = inst }
		local list = {}
		for _, m in H.monstersIn(root.Position, 90) do
			if alive(m) and (m.inertUntil or 0) <= now and not (m.heirRead and m.heirRead.untilT > now + 0.3) then
				m.heirRead = nil -- (another side every time)
				table.insert(list, m)
			end
		end
		local boss = inst.boss
		if #list == 0 and boss and not boss.mid and alive(boss.m) and (boss.m.inertUntil or 0) <= now and t.beat ~= (boss.beat or 0) and boss.m.heirRead then
			t.beat = boss.beat or 0
			say(player, { ev = "read", again = true, foes = read(c, { boss.m }, math.max(0.5, boss.m.heirRead.untilT - now), 0.1) })
		elseif #list > 0 then
			t.beat = boss and boss.beat or 0
			say(player, { ev = "read", again = t.told, foes = read(c, first(list, 6), 12, 0.1) })
			t.told = true
		end
	end
	TW[2] = function(inst, _, t, now)
		-- the keeper always has something lying about that can be thrown at it
		local boss = inst.boss
		if boss and not boss.mid and alive(boss.m) and now >= (t.next or 0) then
			t.next = now + 6
			local small = 0
			for _, m in inst.rooms[inst.at].monsters do
				small += if alive(m) and not m.boss then 1 else 0
			end
			if small < 2 then
				D.callAdds(inst, inst.rooms[inst.at], boss, 3)
			end
		end
	end
	TW[3] = function(inst, _, t, now)
		-- it draws breath every quarter of a minute. Whoever doesn't stop it hears all of it
		local m = lead(inst)
		if not m then
			t.next = nil
			return
		end
		if t.m ~= m then
			t.m, t.next, t.says = m, now + 6, nil
		end
		if t.says then
			if (m.hushedAt or 0) >= t.says - 3.2 then
				t.says, m.heirSays = nil, nil
				t.next = now + 12
				line(inst, "Silence. Now!", "good")
			elseif now >= t.says then
				t.says, m.heirSays = nil, nil
				t.next = now + 12
				if D.mendBoss then
					pcall(D.mendBoss, m, 0.06)
				end
				whole(inst, m, 0.35, 0.25)
			end
		elseif now >= t.next then
			t.says = now + 3
			m.heirSays = t.says
			show("breath", { model = m.model, time = 3 })
			line(inst, "It draws breath.", "danger")
		end
	end
	TW[4] = function(inst, _, t, now)
		local m = lead(inst)
		if not m then
			t.next = nil
			return
		end
		if not t.next then
			t.next = now + 7
		elseif now >= t.next and (m.inertUntil or 0) <= now then
			t.next = now + 23
			line(inst, if t.told then "Again." else "This one hits. Nobody is fast enough. Take it back.", "danger")
			t.told = true
			whole(inst, m, 0.8, 2.6)
		end
	end
	TW[5] = function(inst, _, t, now)
		-- they never come alone to sit on it
		local boss = inst.boss
		if boss and not boss.mid and alive(boss.m) and (boss.m.inertUntil or 0) <= now and now >= (t.next or 0) then
			t.next = now + 19
			D.callAdds(inst, inst.rooms[inst.at], boss, 5)
		end
	end

	-- ══ where the fight speaks ══
	if PW and PW.plays and PW.plays.onHurt then
		local onHurt0 = PW.plays.onHurt
		function PW.plays.onHurt(player: any, m: any, amount: number, basic: boolean)
			onHurt0(player, m, amount, basic)
			local session = player and S.sessions[player]
			if m.boss and session and A.awake(session) then
				local all = m.heirBlows or {}
				m.heirBlows = all
				local mine = all[player.UserId] or { all = 0, side = 0 }
				all[player.UserId] = mine
				mine.all += amount
				mine.side += if m.heirIn then amount else 0
			end
		end
	end
	function X.kill(m: any, life: any)
		if not (m.heirKnown or m.heirAir or m.heirOrder or m.heirBlows) then
			return
		end
		local player, session = ownerOf(life)
		if not player or not A.awake(session) then
			return
		end
		local id, now = player.UserId, os.clock()
		local c = { rank = rankOf(session), inst = instOf(player) }
		if not worthy(c, m) or (c.inst and c.inst.storyDef and c.inst.storyDef.heir) then
			return
		end
		if m.boss and not m.summoned then
			if m.heirKnown and m.heirKnown[id] then
				X.did(player, session, "readBoss")
			end
			local b = m.heirBlows and m.heirBlows[id]
			if b and b.all > 0 and b.side / b.all > 0.5 then
				X.did(player, session, "weakSide")
			end
			local o = m.heirOrder
			if o and o.by == id and now - o.t < 1 and c.inst and (tonumber(c.inst.plus) or 0) >= 1 then
				X.did(player, session, "lastOrder")
			end
		end
		if m.heirAir == id and (m.airUntil or 0) > now then
			X.did(player, session, "airFell")
		end
	end
	local Lv = S.HunterLive.leveler
	if Lv and Lv.onDid then
		table.insert(Lv.onDid, function(player: any, session: any, on: string, f: any)
			local st = state[player]
			if not st then
				return
			end
			if on == "hall" then
				if st.hall.hushed and f.clean and (f.gap or 0) >= -1 then
					X.did(player, session, "quietHall")
				end
				st.hall.hushed = nil
			elseif on == "gate" then
				if st.hall.back ~= nil and not f.lost and f.alone and (f.gap or 0) >= 1 then
					X.did(player, session, "backAbove")
				end
				st.hall.back, st.hall.hushed = nil, nil
			end
		end)
	end
	function X.gateEnd(inst: any, outcome: string)
		local n = inst.storyDef and inst.storyDef.heir
		if not n or outcome ~= "won" then
			return
		end
		for player, how in inst.players or {} do
			local session = S.sessions[player]
			if session and how ~= "fled" and A.awake(session) then
				X.open(player, session, n)
			end
		end
	end
	-- step n is theirs: only the one that is next
	function X.open(player: any, session: any, n: number): boolean
		local rec = A.record(session)
		if not rec or rec.step ~= n - 1 then
			return false
		end
		local a = Data.ABILITIES[n]
		rec.step, rec.form[a.id], rec.pick = n, 1, n
		say(player, { ev = "opened", n = n, view = A.view(session) })
		if PW.sync then
			PW.sync(session)
		end
		A.save(session)
		return true
	end

	local trials: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
	local nextT = 0
	function X.step(now: number)
		if now < nextT then
			return
		end
		nextT = now + 0.25
		for player in walking do
			local session = S.sessions[player]
			if not session or not A.awake(session) then
				-- (another life, which hasn't taken it up: its key goes)
				if state[player] and state[player].worn then
					state[player] = nil
					say(player, { ev = "gone" })
				end
				continue
			end
			local st = of(player)
			local inst = instOf(player)
			local n = inst and inst.storyDef and inst.storyDef.heir
			local rec = A.record(session)
			-- where they were: the last five seconds
			if (rec.step or 0) >= 4 or n == 4 then
				local root, hum = body(player)
				if not root then
					table.clear(st.hist)
				else
					while st.hist[1] and now - st.hist[1].t > 4.4 do
						table.remove(st.hist, 1)
					end
					table.insert(st.hist, { t = now, cf = root.CFrame, hp = hum.Health, inst = inst, room = inst and inst.at })
				end
			end
			if n and TW[n] and not inst.done and inst.players[player] == "in" then
				local t = trials[inst]
				if not t then
					t = {}
					trials[inst] = t
					inst.kinds = inst.storyDef.helpers or inst.kinds
				end
				if t.by == nil or t.by == player then
					t.by = player
					local ok, err = pcall(TW[n], inst, player, t, now)
					if not ok then
						warn("[Authority] trial " .. tostring(n) .. ": " .. tostring(err))
					end
				end
			end
			-- what the key means: in a trial the one it lends; and a later life gets one back as it rises
			local lent = if n and not inst.done and inst.players[player] == "in" then n else nil
			if st.lent ~= lent then
				st.lent = lent
				st.cools = {}
				say(player, { ev = "lent", n = lent })
			end
			local ch = player.Character
			local hands = math.min(rec.step or 0, if session.heirTest then Data.STEPS else Data.back(levelOf(session)))
			if ch and (st.worn ~= ch or st.hands ~= hands) then
				st.worn, st.hands = ch, hands
				say(player, { ev = "view", view = A.view(session), cools = X.cools(player) })
			end
		end
	end
	return X
end

return Arts
