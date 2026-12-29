--[[
	WHAT MAKES A BOSS AT THE TOP HARD (BitLeveling, server): not more Health, but things to see.

	  1. IT LEARNS. The same move for the third time in a row lands on a raised guard, until another
	     move or a blow of the weapon lands. (The same move: the same id, cast again, with nothing else
	     landed in between.) It says so once a fight.
	  2. ONE THING OF ITS OWN, in one stage of the fight: stand somewhere, break something, strike at the
	     right moment. Most are the class trials' guards (server/HunterLive/ClassTrial), brought here.
	  3. AN ATTACK OF ITS OWN, every third turn (BossMoves.MOVES).
	  4. THE LAST TENTH: one attack it never showed before, once, before it falls (BossMoves.LAST).

	Who gets them (BossRules.level): S and above, all four. A: its own thing (about half of them), on Easy and
	Medium only a gift (doing it hurts the boss more, leaving it costs nothing); the rest from Hard up. B and below: nothing, ever. Nor a life's first Gate, a drill or
	a rival. A class trial's keeper and a Crown Gate's boss have guards of their own, so they get 3 and 4
	(from the SS+ trial on), and 1 where no guard of theirs is up.

	A BOSS THAT BRINGS ITS OWN (the arc's: server/HunterLive/Measure). Either a `rules` field in its row in
	Games/BitLeveling/Bosses*.luau, or, when it needs code, from its own server file:

		BossRules.add("ms_weigher", {
			always = true,                        at any rank and difficulty (else: as every boss)
			learns = true,                        false: it never learns
			big = true,                           the big attacks and the last rage too, in a story's Gate
			own = { say = "…", ask = "…",         a rule by name ({ rule = "after", say = … }), or its own:
				phase = 2 | { 1, 2 } | "all",     the stage or stages it is for
				start = function(c) end,          (c: below; c.data is a table of this rule's own)
				step = function(c, now, dt) end,  every step of the fight, about ten a second
				take = function(c, hit) return share, open end,   how much of a blow gets through (0 to 1)
				stop = function(c) end,
				comes = true },                   it comes to you, even one that fights from afar
			moves = { "tides", { say, pose, secs, run } },   its own attacks, in turn (BossMoves says how)
			last = "last_roof" | { say, pose, secs, run } | false,
		})
		c   = { inst, room, boss, m (the boss's body), mark(…), here, there, everyone, center, half, floorY …
		        (as BossMoves' c), say(line, tone?), open(seconds), data }
		hit = { amount, crit, life, player, w (their walk), move (the id of a move, or nil), blow (true for
		        a blow of the weapon), now }

	Dungeon asks:
		local BR = BossRules.install(H)
		BR.begin(inst, room)                      the boss has just been made
		BR.step(inst, room, now, dt)              each step while it is the room's boss
		BR.pick(inst, pick) -> pick               what it does this turn ("own": its own attack, or what it was)
		BR.perform(inst, target) -> secs          the own attack: laid now, over in so many seconds
		BR.after(inst, wait)                      its blow has been marked, and lands in `wait` seconds
		BR.objective(inst) -> string?             the line at the top
		BR.big(inst) -> boolean                   a trial's or a crown's boss that has the big attacks
		BR.warn(inst, wait, pick) -> wait         nothing is warned about for less than 0.9 seconds
]]
local BossRules = {}

local Moves = require(script.Parent:WaitForChild("BossMoves"))
local Book = require(script.Parent:WaitForChild("BossRuleBook"))

local T = {
	SHUT = 0.2, -- (what gets through a guard: as a class trial's)
	SOFT = 1, -- (at A on Easy and Medium nothing is taken away: those bosses are no harder than they were)
	PAID = 1.3, -- (there it is only worth doing: that much more gets through)
	OWN = 0.35, -- (its own thing at S: a little more, as it is up for a whole stage)
	OPEN = 4, -- (seconds the way in stays open)
	RING = { near = 18, every = 12 }, -- (a lit ring opens this near to it, and stays for so long)
	LEARN = 3, -- (this many times in a row)
	BROKEN = 12, -- (seconds it stands open once its things are broken)
	THING = 0.016, -- (one of them: this much of the boss's own Health)
	TURN = { open = 5, shut = 4 }, -- ("turns": it glows, it doesn't)
	EVERY = 3, -- (its own attack: every third turn)
	LAST = 0.1, HELD = 0.03, -- (the last tenth starts here; it can't fall below that until it's done)
	GATHER = 1.4, PAUSE = 3.5, -- (it stops and gathers; and stands open after it)
	LEAST = 0.9, -- (no mark is shown for less, but on Extreme)
}
BossRules.TUNE = T
BossRules.Moves, BossRules.Book = Moves, Book

-- what a rule asks for (the class trials have words for theirs: ClassTrial.ASK)
local ASK = {
	after = "Strike right after its blow lands",
	turns = "Strike while it glows",
	lit = "Fight from inside the lit ring",
	["break"] = "Break what guards it",
}
BossRules.ASK = ASK
-- (what an A-rank boss says of it on Easy and Medium, where it is a gift and no guard)
local GIFT = {
	back = "Strike it from behind: it hurts more there.",
	heavy = "Heavy blows hurt it more now.",
	string = "The last blow of a string hurts it more now.",
	dash = "Strike straight out of a dash: it hurts more.",
	answer = "Slip its blow and strike back: it hurts more.",
	still = "Stand still, then strike: it hurts more.",
	seal = "Lead it into the lit ring: it hurts more there.",
	lit = "Fight from inside the lit ring: it hurts more.",
	after = "Strike right after its blow lands: it hurts more.",
	turns = "Strike while it glows: it hurts more.",
	["break"] = "Bring down what guards it: then it hurts more.",
}
BossRules.GIFT = GIFT
BossRules.KINDS = { "answer", "string", "heavy", "dash", "back", "still", "seal", "after", "turns", "lit", "break" }

local brought: { [string]: any } = {}
function BossRules.add(id: string, rules: any)
	brought[id] = rules
end

function BossRules.install(H: any): any
	local BR: any = { moves = Moves.MOVES, tune = T }
	local L, CT = H.L, H.classTrial
	local V = Vector3.new

	-- which difficulty a Gate is on: "easy", "normal", "crisis", "extreme"
	local function difficulty(inst: any): string
		local list = H.difficulties()
		for _, id in (list and list.order) or {} do
			if list[id] == inst.level then
				return id
			end
		end
		return "normal"
	end
	-- "S": everything. "A": its own thing, and the rest too when it is Hard. nil: nothing
	function BR.level(inst: any): (string?, boolean)
		if inst.maiden or inst.practice or inst.kind == "practice" or (type(inst.story) == "string" and string.sub(inst.story, 1, 9) == "practice_") then
			return nil, false
		end
		local d = inst.storyDef
		if d then
			if d.hunter then
				return nil, false
			end
			local tier = d.trial and tonumber(d.trial.tier) or 1
			return if d.once or tier >= 2 then "S" else nil, true
		end
		local hard = difficulty(inst)
		hard = hard == "crisis" or hard == "extreme"
		return if inst.rank >= 6 then "S" elseif inst.rank == 5 then "A" else nil, hard
	end
	function BR.big(inst: any): boolean
		local r = inst.boss and inst.boss.rules
		return r ~= nil and r.big == true or inst.storyDef ~= nil and BR.level(inst) == "S"
	end

	-- ── places and marks ──
	local function say(inst: any, line: string, tone: string?)
		H.fxTo(inst, "story", { who = "", line = line, tone = tone })
	end
	local function flat(p: Vector3, y: number): Vector3
		return V(p.X, y, p.Z)
	end
	-- what a move, or a boss's own rule, is told (BossMoves' c). quick: on a scale of the warning
	local function scene(inst: any, room: any, boss: any, k: number, id: string?): any
		local m = boss.m
		local c: any = { inst = inst, room = room, boss = boss, m = m, phase = boss.phase or 1, R = math.random }
		local lay = room.layout
		local y = lay.floorY
		c.floorY, c.center = y, flat(lay.center, y)
		c.half = V(lay.size.X / 2, 0, (if typeof(lay.size) == "Vector3" then lay.size.Z else lay.size.Y) / 2)
		c.span = math.max(c.half.X, c.half.Z) * 2
		local function look(o: any)
			local r = m.model.PrimaryPart
			o.here = flat(if r then r.Position else lay.center, y)
			o.everyone = {}
			local far = math.huge
			for _, p in H.standing(inst) do
				local pr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if pr then
					local at = flat(pr.Position, y)
					table.insert(o.everyone, at)
					local d = (at - o.here).Magnitude
					if p == boss.ruleTarget then
						d = -1
					end
					if d < far then
						far, o.there = d, at
					end
				end
			end
			o.there = o.there or o.here + V(0, 0, 20)
			o.dir = Moves.unit(o.there - o.here)
			o.side = V(-o.dir.Z, 0, o.dir.X)
		end
		look(c)
		function c.mark(shape: string, at: Vector3, opts: any, after: number, share: number?)
			opts.motion = id
			opts.most = opts.most or c.most
			H.telegraph(inst, shape, flat(at, y), opts, after * k, m.def.dmg * (share or 1.2), m)
		end
		local phase = boss.phase
		function c.later(t: number, fn: (any) -> ())
			if t <= 0 then
				fn(c)
				return
			end
			task.delay(t * k, function()
				if inst.done or inst.boss ~= boss or H.hpOf(m) <= 0 or boss.phase ~= phase or (m.inertUntil or 0) > os.clock() then
					return
				end
				look(c)
				fn(c)
			end)
		end
		function c.say(line: string, tone: string?)
			say(inst, line, tone or "danger")
		end
		function c.open(seconds: number)
			boss.rules.openUntil = math.max(boss.rules.openUntil or 0, os.clock() + seconds)
			BR.show(boss, seconds)
		end
		return c
	end
	-- (how long the marks of a move are shown, against what is written: Easy more, Extreme less)
	local function pace(inst: any, boss: any): number
		local k = if boss.m.ease then math.max(1, boss.m.ease.warn) else 1
		if H.cunningOf(inst) then
			k *= H.Cunning.WARN
		end
		return k
	end
	function BR.warn(inst: any, wait: number, pick: string?): number
		if not BR.level(inst) or H.cunningOf(inst) or not (inst.boss and not inst.boss.mid) then
			return wait
		end
		return math.max(wait, if pick == "sweep" then T.LEAST / 0.85 else T.LEAST)
	end
	-- (open: the same mark an exposed foe carries, with nothing added to the blow)
	function BR.show(boss: any, seconds: number)
		local m, now = boss.m, os.clock()
		if (m.exposedUntil or 0) < now + seconds - 0.05 then
			if (m.exposedUntil or 0) < now then
				m.exposeMult = 1
			end
			m.exposedUntil = now + seconds
		end
	end

	-- ── 2. one thing of its own ──
	local function phaseIs(own: any, phase: number): boolean
		local at = own.phase or 2
		return at == "all" or at == phase or (type(at) == "table" and table.find(at, phase) ~= nil)
	end
	local function things(r: any): number
		local n = 0
		for _, m in r.things or {} do
			n += if H.hpOf(m) > 0 then 1 else 0
		end
		return n
	end
	local function clearThings(r: any)
		for _, m in r.things or {} do
			if H.hpOf(m) > 0 then
				m.summoned = true
				m.hum.Health = 0
			end
		end
		r.things = nil
	end
	-- what has to be broken: two or three bodies that stand where they are and do nothing but guard it
	local function raise(inst: any, room: any, boss: any, own: any)
		local r = boss.rules
		r.things = {}
		local c = scene(inst, room, boss, 1)
		local n = own.n or 2
		local out = math.min(30, math.min(c.half.X, c.half.Z) * 0.55)
		for k = 1, n do
			local a = 360 / n * k + (r.raised or 0) * 60
			local at = c.center + Moves.turn(V(1, 0, 0), a) * out
			local m = H.spawnInto(inst, room, at + V(0, 3, 0), own.kind, { summoned = true, wave = 0 })
			if m then
				m.summoned, m.ruleThing = true, true
				m.busyUntil, m.cool = math.huge, math.huge
				m.hum.WalkSpeed, m.baseSpeed = 0, 0
				m.hum.MaxHealth = math.max(1, (boss.maxHp or m.hum.MaxHealth) * T.THING)
				m.hum.Health = m.hum.MaxHealth
				m.lastHp = m.hum.Health
				pcall(function()
					local hl = Instance.new("Highlight")
					hl.Name = "EliteGlow"
					hl.FillColor, hl.OutlineColor = Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 224, 150)
					hl.FillTransparency, hl.OutlineTransparency = 0.8, 0
					hl.DepthMode = Enum.HighlightDepthMode.Occluded
					hl.Parent = m.model
				end)
				table.insert(r.things, m)
			end
		end
		r.raised = (r.raised or 0) + 1
	end
	local function stopOwn(inst: any, room: any, boss: any)
		local r = boss.rules
		if not r.on then
			return
		end
		r.on = false
		boss.m.comes = nil
		clearThings(r)
		if r.spot then
			r.spot = nil
			CT.halls.dark(room)
		end
		boss.m.trialSpot = nil
		if r.own.stop then
			r.own.stop(r.c)
		end
		H.tell(inst)
	end
	local function startOwn(inst: any, room: any, boss: any)
		local r = boss.rules
		local own = r.own
		r.on, r.openUntil, r.at = true, 0, os.clock()
		-- (a ring to fight in, or standing still: nobody could, against one that keeps backing away)
		boss.m.comes = own.comes == true or own.rule == "lit" or own.rule == "seal" or own.rule == "still" or nil
		r.c = scene(inst, room, boss, 1)
		r.c.data = {}
		if own.say then
			say(inst, own.say, "danger")
		end
		if own.start then
			own.start(r.c)
		elseif own.rule == "break" then
			raise(inst, room, boss, own)
		end
		r.shows = (r.shows or 0) + 1
		H.tell(inst)
	end
	local function stepOwn(inst: any, room: any, boss: any, now: number, dt: number)
		local r, m = boss.rules, boss.m
		local own = r.own
		if own.step then
			local fresh = scene(inst, room, boss, 1)
			fresh.data = r.c.data
			r.c = fresh
			own.step(fresh, now, dt)
		elseif own.rule == "turns" then
			local round = T.TURN.open + T.TURN.shut
			local into = (now - r.at) % round
			local lit = into >= T.TURN.shut
			if lit and not r.lit then
				r.openUntil = now + round - into
				BR.show(boss, round - into)
				H.tell(inst)
			elseif r.lit and not lit then
				H.tell(inst)
			end
			r.lit = lit
		elseif own.rule == "lit" or own.rule == "seal" then
			local body = m.model.PrimaryPart
			r.spot = CT.halls.lit(inst, room, now, { near = body and body.Position, reach = T.RING.near, every = T.RING.every })
			m.trialSpot = if own.rule == "seal" then r.spot else nil
		elseif own.rule == "break" then
			if r.things and things(r) == 0 then
				r.things = nil
				r.openUntil = now + T.BROKEN
				BR.show(boss, T.BROKEN)
				say(inst, "Now! It stands open for twelve seconds.", "good")
				H.tell(inst)
			elseif not r.things and now >= r.openUntil and (m.inertUntil or 0) <= now then
				raise(inst, room, boss, own)
				say(inst, own.say, "danger")
				H.tell(inst)
			end
		end
	end
	-- (its blow lands in `wait` seconds: "after" opens then)
	function BR.after(inst: any, wait: number)
		local boss = inst.boss
		local r = boss and boss.rules
		if not r or not r.on or r.own.rule ~= "after" then
			return
		end
		task.delay(wait, function()
			if r.on and not inst.done and inst.boss == boss and H.hpOf(boss.m) > 0 then
				r.openUntil = math.max(r.openUntil, os.clock() + T.OPEN)
				BR.show(boss, T.OPEN)
			end
		end)
	end
	-- how much of this blow its own rule lets through
	local function ownTakes(boss: any, hit: any): number
		local r = boss.rules
		local own, now = r.own, hit.now
		if own.take then
			local share, open = own.take(r.c, hit)
			if open then
				BR.show(boss, 1)
			end
			return share or 1
		end
		if now <= r.openUntil then
			return r.paid
		end
		local rule = own.rule
		local yes = false
		if rule == "lit" then
			local root = hit.player and hit.player.Character and hit.player.Character:FindFirstChild("HumanoidRootPart")
			yes = root ~= nil and r.spot ~= nil and V(root.Position.X - r.spot.X, 0, root.Position.Z - r.spot.Z).Magnitude <= 14
		elseif rule ~= "after" and rule ~= "turns" and rule ~= "break" and hit.player and hit.w then
			yes = CT.found(rule, boss.m, hit.player, hit.w, now)
			if yes and rule ~= "seal" then
				r.openUntil = now + T.OPEN
				BR.show(boss, T.OPEN)
			end
		end
		if yes then
			r.met = (r.met or 0) + 1
			return r.paid
		end
		return r.shut
	end

	-- ── 1. it learns ──
	-- (kept for each Hunter: what one of them repeats is nobody else's fault)
	local function learned(boss: any, hit: any): boolean
		local r = boss.rules
		local seen = r.seen[hit.life]
		if hit.move then
			if not seen or seen.id ~= hit.move then
				r.seen[hit.life] = { id = hit.move, n = 1, cast = hit.cast }
				return false
			elseif seen.cast ~= hit.cast then
				seen.n += 1
				seen.cast = hit.cast
			end
			return seen.n >= T.LEARN
		elseif hit.blow then
			r.seen[hit.life] = nil
		end
		return false
	end
	local function guardOf(inst: any, room: any, boss: any)
		local m = boss.m
		local r = boss.rules
		local under = m.guard or H.guardHit
		m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local now = os.clock()
			if inst.boss ~= boss or (m.inertUntil or 0) > now then
				return under(x, amount, crit, life)
			end
			local cast = m.byCast
			local hit = { amount = amount, crit = crit, life = life, now = now, move = cast and cast.id, cast = cast, blow = m.byBlow == true }
			local shut = false
			-- (a boss moment asks for something of its own, and may shield it: never two demands at once)
			if r.on and not inst.game and not m.byKing then -- (byKing: Measure/KingCall)
				hit.player, hit.w = CT.striker(life)
				local share = ownTakes(boss, hit)
				shut = share < 1
				amount *= share
			end
			-- (a trial's own guard has had its say already: never two of them on one blow)
			local theirs = m.trialRule and m.trialRule ~= "none" and now > (m.trialOpen or 0)
			if r.learns and life and learned(boss, hit) and not shut and not theirs then
				amount *= T.SHUT
				r.caught = (r.caught or 0) + 1
				if now - (r.shownAt or -9) > 0.6 then
					r.shownAt = now
					local root = m.model.PrimaryPart
					if root then
						H.fxTo(inst, "bossKnows", { at = H.v3t(root.Position), size = m.bulk })
					end
				end
				if not r.told then
					r.told = true
					say(inst, "It knows that move now. Use another one!", "danger")
				end
			end
			local through, soaked = under(x, amount, crit, life)
			-- (it doesn't fall before its last tenth has been seen)
			if r.last and not r.lastDone then
				local hp = H.hpOf(m)
				local floor = (boss.maxHp or m.hum.MaxHealth) * (if r.lastAt then T.HELD else T.LAST - 0.002)
				through = math.clamp(through, 0, math.max(0, hp - floor))
			end
			return through, soaked
		end
	end

	-- ── 4. the last tenth ──
	local function lastTenth(inst: any, room: any, boss: any, now: number)
		local r, m = boss.rules, boss.m
		local last = r.last
		r.lastAt = now
		stopOwn(inst, room, boss)
		boss.queue, boss.signature = {}, nil
		local k = pace(inst, boss)
		local secs = T.GATHER + last.secs * k
		m.busyUntil = math.max(m.busyUntil or 0, now + secs)
		m.cool = math.max(m.cool or 0, now + secs + 0.5)
		boss.nextPattern = now + secs + T.PAUSE + 0.5
		local root = m.model.PrimaryPart
		if root then
			m.hum:MoveTo(root.Position)
			H.fxTo(inst, "bossLast", { at = H.v3t(V(root.Position.X, room.layout.floorY, root.Position.Z)), time = T.GATHER, id = r.lastId, size = m.bulk })
		end
		say(inst, last.say, "danger")
		m.model:SetAttribute("BossMotion", last.pose or "light")
		m.model:SetAttribute("BossWind", T.GATHER + 1)
		m.model:SetAttribute("BossImpact", workspace:GetServerTimeNow() + T.GATHER + 1)
		task.delay(T.GATHER, function()
			if inst.done or inst.boss ~= boss or H.hpOf(m) <= 0 then
				return
			end
			r.lasts = (r.lasts or 0) + 1
			local c = scene(inst, room, boss, k, r.lastId)
			c.most = Moves.LAST_MOST
			local ok, err = pcall(last.run, c)
			if not ok then
				warn("[BossRules] the last tenth of " .. tostring(boss.name) .. ": " .. tostring(err))
			end
		end)
		task.delay(secs + 0.1, function()
			r.lastDone = true
			if not inst.done and inst.boss == boss and H.hpOf(m) > 0 then
				H.openBoss(inst, boss, T.PAUSE)
			end
			H.tell(inst)
		end)
	end

	-- ── what Dungeon calls ──
	local function moveOf(what: any, list: any): (any, string?)
		if type(what) == "table" then
			return what, what.id
		end
		return if what then list[what] else nil, what
	end
	function BR.begin(inst: any, room: any)
		local boss = inst.boss
		if not boss or boss.mid or not boss.m then
			return
		end
		local def = boss.def
		local base = string.gsub(tostring(boss.id or ""), "_[edcbas]$", "")
		local own = brought[tostring(boss.id)] or brought[base] or (def and def.rules)
		-- (one that runs its whole fight itself, like the Weigher, already has all of this: it only gets what it brings)
		if boss.own and not own then
			return
		end
		local level, hard = BR.level(inst)
		if own and own.always then
			level, hard = "S", true
		end
		if not level then
			return
		end
		local row = Book.of(boss.id, boss.name, boss.mind and boss.mind.style and boss.mind.style.name)
		if own then
			row = { own = own.own, moves = own.moves, move = if own.moves == nil then row.move else nil, last = if own.last == nil then row.last else own.last, learns = own.learns, a = true }
			if own.own == nil and not own.always then
				row.own = Book.of(boss.id, boss.name, boss.mind and boss.mind.style.name).own
			end
		end
		local all = level == "S" or hard
		local r: any = { level = level, hard = hard, seen = setmetatable({}, { __mode = "k" }), openUntil = 0, shut = T.OWN, paid = 1 }
		r.learns = all and row.learns ~= false
		r.big = own ~= nil and own.big == true
		-- (a trial's keeper has guards already: only a boss that brings its own rule has one in a story's Gate)
		if row.own and (not inst.storyDef or own ~= nil and own.own ~= nil) and (level == "S" or row.a) then
			r.own = row.own
			if not all then
				r.shut, r.paid = T.SOFT, T.PAID
				if row.own.rule then
					r.own = table.clone(row.own)
					r.own.say = GIFT[row.own.rule] or row.own.say
				end
			end
		end
		if all then
			r.last, r.lastId = moveOf(row.last or nil, Moves.LAST)
			r.lastId = r.lastId or "last"
			r.list = row.moves or { row.move }
		end
		boss.rules = r
		guardOf(inst, room, boss)
	end
	function BR.step(inst: any, room: any, now: number, dt: number)
		local boss = inst.boss
		local r = boss and boss.rules
		if not r then
			return
		end
		if H.hpOf(boss.m) <= 0 or inst.done then
			stopOwn(inst, room, boss)
			return
		end
		if inst.intro and now < inst.intro.untilT then
			return
		end
		CT.watch(inst, now)
		if r.own and not r.lastAt then
			local want = phaseIs(r.own, boss.phase or 1)
			if want and not r.on and (boss.m.inertUntil or 0) <= now then
				startOwn(inst, room, boss)
			elseif r.on and not want then
				stopOwn(inst, room, boss)
			elseif r.on then
				stepOwn(inst, room, boss, now, dt)
			end
		end
		-- (a boss moment that is going on is let finish; one that hasn't begun gives way: nobody strong enough to be
		-- here already should stand before a wall until it has come and gone)
		if r.last and not r.lastAt and not inst.game and (boss.m.inertUntil or 0) <= now and H.hpOf(boss.m) <= (boss.maxHp or 1) * T.LAST then
			inst.gameAt, inst.gamePhase = nil, nil
			lastTenth(inst, room, boss, now)
		end
	end
	-- (a turn: every third is its own attack. A new phase's big blow keeps its place)
	function BR.pick(inst: any, pick: string): string
		local boss = inst.boss
		local r = boss.rules
		if not r or not r.list or #r.list == 0 or r.lastAt then
			return pick
		end
		-- (the Bell Eater and the Borrowed Voice have one of their own there already: theirs comes a turn later)
		local theirs = inst.story == "ws_echo" or inst.story == "ws_breaker"
		if (boss.beat or 0) % T.EVERY ~= (if theirs then 0 else 2) then
			return pick
		end
		r.nth = (r.nth or 0) + 1
		local what, id = moveOf(r.list[(r.nth - 1) % #r.list + 1], Moves.MOVES)
		if not what then
			return pick
		end
		boss.queue = {}
		r.move, r.moveId = what, id or "own"
		return "own"
	end
	function BR.perform(inst: any, target: any): number
		local boss = inst.boss
		local r = boss.rules
		local what = r.move
		boss.ruleTarget = target
		local room = inst.rooms[inst.at]
		local k = pace(inst, boss)
		boss.m.model:SetAttribute("BossMotion", what.pose or "slam")
		r.done = r.done or {}
		if not r.done[r.moveId] and what.say then
			say(inst, what.say, "danger")
		end
		r.done[r.moveId] = (r.done[r.moveId] or 0) + 1
		local ok, err = pcall(what.run, scene(inst, room, boss, k, r.moveId))
		if not ok then
			warn("[BossRules] " .. tostring(r.moveId) .. " of " .. tostring(boss.name) .. ": " .. tostring(err))
		end
		return (what.secs or 2) * k
	end
	-- (its last tenth is going on: no boss moment starts in the middle of it)
	function BR.last(inst: any): boolean
		local r = inst.boss and inst.boss.rules
		return r ~= nil and r.lastAt ~= nil and not r.lastDone
	end
	function BR.objective(inst: any): string?
		local boss = inst.boss
		local r = boss and boss.rules
		if not r or H.hpOf(boss.m) <= 0 then
			return nil
		end
		if r.lastAt and not r.lastDone then
			return r.last.say
		end
		if not r.on or inst.game then
			return nil
		end
		local own = r.own
		local ask = own.ask or ASK[own.rule] or (H.ASK and H.ASK[own.rule])
		if own.rule == "break" then
			local n = things(r)
			ask = if n > 0 then string.format("Bring down its %s: %d left", own.name or "guards", n) else "Nothing guards it. Strike now!"
		elseif own.rule == "turns" and r.lit then
			ask = "It glows. Strike now!"
		end
		return ask and (boss.name .. ": " .. string.lower(string.sub(ask, 1, 1)) .. string.sub(ask, 2)) or nil
	end
	-- (tests, and the arc's own bosses)
	BR.scene, BR.difficulty = scene, difficulty
	return BR
end

return BossRules
