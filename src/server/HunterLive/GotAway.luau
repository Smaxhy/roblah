--[[
	THE ONE THAT GOT AWAY, in the Gates (Games/BitLeveling/GotAway: who, when, what a life keeps; GotAwayWho: how each
	of them fights and what it says). Dungeon.install makes this last and asks it:

		G.tick(inst, now)               every step: what this Gate has of it is settled as the Hunters are in (signs)
		G.holds(inst, room, now)        a room is won: does it stay shut a while longer? (the E meeting, after the boss)
		G.fight(inst, room, boss, now)  every step, while boss.ga: all it does is started here (m.byHand)
		G.line(inst) -> words, secs?    what the HUD asks of you meanwhile
		G.start(inst, room, stage)      "e" | "d" | "c" | "b": it comes in, now (the mod menu too)

	ITS STRENGTH is written down in TUNE: one number for each meeting and each difficulty, never by who is in there. It walks and strikes by hand: a MOVE of its row at a time, every blow marked first.
	ITS ENDS: "held" (the clock ran out), "hurt" (beaten back), "felled" (somebody of yours went down: kept alive).
	WHOSE IT IS: one Hunter's of those inside (ga.host); the others fight it with them, and their lives keep nothing.
]]
local LifeSim = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"))
local GA = require(LifeSim:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("GotAway")) :: any
local MonsterKit = require(LifeSim:WaitForChild("Hunter"):WaitForChild("MonsterKit")) :: any

local Signs = require(script.Parent:WaitForChild("GotAwaySigns")) :: any

local GotAway = {}

-- the look in the door after its sign at D (ga_watch). false: whoever it left alive still says how it comes, and the hall goes on
GotAway.WATCH = true

GotAway.TUNE = {
	-- hp, dmg: its Health and its plainest blow on Medium, for one Hunter (tools/got_away_table measures them). floor: it
	-- goes when this much is left. rest: seconds between two moves. secs: the clock. least: it stays this long at the least
	e = { hp = 3900, dmg = 17, floor = 0.45, rest = 1.5, secs = 40, least = 20, wind = 1.12, film = 6, take = 6.2 },
	d = { hp = 6600, dmg = 23, floor = 0.5, rest = 1.2, secs = 110, least = 8, wind = 1, film = 3.6, take = 4.6 },
	c = { hp = 35000, dmg = 52, floor = 0.4, rest = 1.1, secs = 150, least = 8, wind = 1, film = 3.85, take = 4.6, free = 1.9 },
	b = { hp = 330000, dmg = 85, floor = 0, rest = 1.25, wind = 1, film = 6.65, take = 0 },
	-- (and what a difficulty makes of them)
	level = { Easy = { hp = 0.72, dmg = 0.7 }, Medium = { hp = 1, dmg = 1 }, Hard = { hp = 1.25, dmg = 1.25 }, Extreme = { hp = 1.5, dmg = 1.45 } },
	calm = 1.4, -- (after the boss's fall, before anything comes)
	hush = 1.7, -- (its first words, before you see it)
	told = 3.4, -- (somebody it left has said their line; then you see what they are looking at)
	watch = 3.9, -- (that film)
	near = 15, -- studs: how close it stands between two moves
	air = 0.85, -- seconds in the air, at most
	run = 88, -- studs a second, at most
	open = 1.35, -- (a blow while it stands open)
	nap = 1.6, -- (and while it is asleep)
	phases = { 0.68, 0.34 }, -- (its den: where it changes)
	fast = { 1, 0.94, 0.88 }, -- (and how much sooner its marks land then)
}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function turned(dir: Vector3, degrees: number): Vector3
	local a = math.rad(degrees)
	local c, s = math.cos(a), math.sin(a)
	return Vector3.new(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c)
end

function GotAway.install(H: any): any
	local D, L, S, HW, Npcs, Monsters, Scaling = H.D, H.L, H.S, H.HW, H.Npcs, H.Monsters, H.Scaling
	local T = GotAway.TUNE
	local G: any = { TUNE = T, GA = GA, insideTele = H.insideTele, WATCH = GotAway.WATCH }
	local Talk = require(script.Parent:WaitForChild("NpcTalk")) :: any

	local function gatesOf(life: any): number
		local op = (S.pack or H.sim.pack).opening
		local ok, n = pcall(op and op.gatesCleared or function() return 0 end, life)
		return if ok and type(n) == "number" then n else 0
	end
	G.gatesOf = gatesOf
	local function rootOf(player: any): BasePart?
		local ch = player and player.Character
		return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	local function say(inst: any, who: string, line: string?, tone: string?)
		if line and #line > 0 then
			H.fxTo(inst, "story", { who = who, line = line, tone = tone or "danger" })
		end
	end
	-- its own words, with its name on them, or what there is to see when it has no voice
	local function speak(ga: any, line: string?, tone: string?)
		say(ga.inst, if ga.row.voice then ga.row.name else "", line and GA.fill(line, ga.keep, { you = ga.you }), tone)
	end
	local function pull(m: any)
		pcall(function()
			m.hum:MoveTo(m.model.PrimaryPart.Position)
		end)
	end

	-- ── which one, and when ──
	-- whose life in here has something of its own waiting: the leader's first
	local function whose(inst: any, want: (any, any) -> string?): (any, any, string?)
		local list = H.standing(inst)
		table.sort(list, function(a, b)
			return (if a == inst.host then 0 else a.UserId) < (if b == inst.host then 0 else b.UserId)
		end)
		for _, player in list do
			local life = inst.lifeRefs and inst.lifeRefs[player]
			local what = life and want(player, life)
			if what then
				return player, life, what
			end
		end
		return nil, nil, nil
	end
	local function plain(inst: any): boolean
		return inst.raid == true and not inst.storyDef and not inst.story and not inst.trial and not inst.maiden and not inst.practice and not inst.forest
			and inst.kind ~= "red" and inst.kind ~= "double" and inst.kind ~= "break" and inst.kind ~= "practice" and (inst.setFor == nil)
	end
	G.plain = plain
	function G.plan(inst: any)
		if inst.gaPlan then
			return inst.gaPlan
		end
		-- (a Gate that gives somebody a move has its own lesson: one new thing at a time)
		local made = inst.lesson and inst.lesson.made
		for _, p in H.standing(inst) do
			local life = inst.lifeRefs and inst.lifeRefs[p]
			made = made or (life and L.lesson and inst.raid and L.lesson.due(life))
		end
		local player, life, what = whose(inst, function(_, life)
			return if made then nil else GA.due(life, gatesOf(life), inst.rank, plain(inst))
		end)
		inst.gaPlan = { player = player, life = life, what = what or "none" }
		if what == "strike" or what == "sign" then
			G.hallFor(inst)
		end
		return inst.gaPlan
	end

	-- ── its body ──
	local function body(inst: any, room: any, row: any, stage: string, at: Vector3): any?
		local step = GA.STAGE[stage]
		local m = H.spawnInto(inst, room, at, row.kind, { wave = room.wave or 1 })
		if not m then
			return nil
		end
		local tune = T[stage]
		m.boss, m.byHand, m.ga = true, true, true
		m.rank = inst.rank
		-- (its own numbers and nobody's else: this meeting's, this difficulty's, and more Health for more Hunters)
		local level = T.level[tostring((inst.level or {}).name)] or T.level.Medium
		local crew = D.crewOf(inst, room)
		local hp = tune.hp * level.hp * Scaling.bossParty(crew) * (if stage == "b" and inst.gaRun and inst.gaRun.keep.c == "trade" then G.CHASE.fed else 1)
		m.def.dmg = tune.dmg * level.dmg
		m.hum.MaxHealth, m.hum.Health = hp, hp
		m.def.reach = (m.def.reach or 6) * 1.5
		-- (dressed for this meeting: your mark on it, what it took, everything it ever took)
		pcall(MonsterKit.rebody, m.model, row.kind, step)
		pcall(function()
			m.model:ScaleTo(row.size[step])
		end)
		m.bulk = (m.def.size or 1) * (1 + (row.size[step] - 1) * 0.6)
		m.model:SetAttribute("Size", m.bulk)
		m.model:SetAttribute("Boss", true)
		m.model:SetAttribute("Kind", row.kind)
		m.model:SetAttribute("BossName", row.name)
		m.model:SetAttribute("FilmedEnd", true)
		m.model.Name = row.name
		m.baseHip = m.hum.HipHeight
		m.baseSpeed = m.def.speed or 18
		m.hum.WalkSpeed = m.baseSpeed
		require(script.Parent.Footing).arm(m)
		return m
	end

	-- ── its blows ──
	local function posOf(ga: any): Vector3
		local r = ga.m.model.PrimaryPart
		local p = if r then r.Position else ga.at
		return Vector3.new(p.X, ga.floorY, p.Z)
	end
	local function inside(ga: any, p: Vector3, edge: number?): Vector3
		local c, s = ga.room.layout.center, ga.room.layout.size
		local e = edge or 5
		return Vector3.new(math.clamp(p.X, c.X - s.X / 2 + e, c.X + s.X / 2 - e), ga.floorY, math.clamp(p.Z, c.Z - s.Y / 2 + e, c.Z + s.Y / 2 - e))
	end
	local function alive(ga: any): boolean
		return ga.inst.ga == ga and not ga.over and not ga.inst.done and H.hpOf(ga.m) > 0 and ga.m.model.Parent ~= nil
	end
	-- who it goes for: whose life it is two moves in three, else whoever is nearest
	local function pick(ga: any): (any, BasePart?)
		local list = H.standing(ga.inst)
		local me = posOf(ga)
		local best, bd = nil, math.huge
		for _, p in list do
			local r = rootOf(p)
			local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then
				if p == ga.host and ga.n % 3 ~= 2 then
					return p, r
				end
				local d = flat(r.Position - me).Magnitude
				if d < bd then
					best, bd = p, d
				end
			end
		end
		return best, rootOf(best)
	end
	-- it goes somewhere fast: down a line, or behind you
	local function dash(ga: any, to: Vector3, secs: number)
		local m = ga.m
		to = inside(ga, to, 7)
		local d = flat(to - posOf(ga)).Magnitude
		m.hum.WalkSpeed = math.clamp(d / math.max(0.15, secs), m.baseSpeed, T.run)
		Npcs.aiCtx.move(m, to)
		task.delay(secs + 0.12, function()
			if alive(ga) then
				m.hum.WalkSpeed = m.baseSpeed
				pull(m)
			end
		end)
	end
	local function leap(ga: any, to: Vector3, after: number)
		local m = ga.m
		local air = math.min(T.air, after)
		task.delay(after - air, function()
			local root = m.model.PrimaryPart
			if not alive(ga) or not root then
				return
			end
			to = inside(ga, to, 7)
			local way = flat(to - root.Position)
			m.model:SetAttribute("Airborne", true)
			m.hum.WalkSpeed = math.max(m.baseSpeed, way.Magnitude / air)
			Npcs.aiCtx.move(m, to)
			pcall(function()
				root.AssemblyLinearVelocity = way / air + Vector3.new(0, 196.2 * air * 0.5, 0)
				m.hum.Jump = true
			end)
			task.delay(air, function()
				m.model:SetAttribute("Airborne", nil)
				if alive(ga) then
					m.hum.WalkSpeed = m.baseSpeed
					pull(m)
				end
			end)
		end)
	end
	-- one beat's marks on the floor
	local function mark(ga: any, move: any, b: any, target: any)
		local inst, m = ga.inst, ga.m
		local r = rootOf(target)
		if not alive(ga) or not r then
			return
		end
		if b.say then
			Talk.bubble(m.model, b.say, 1.4)
		end
		local after = b.after * T[ga.stage].wind * (T.fast[ga.phase] or 1) * (if ga.slow then ga.slow else 1)
		local me = posOf(ga)
		local you = Vector3.new(r.Position.X, ga.floorY, r.Position.Z)
		local v = flat(r.AssemblyLinearVelocity)
		local lead = v * after * 0.65
		if lead.Magnitude > 16 then
			lead = lead.Unit * 16
		end
		local dir = flat(you - me)
		dir = if dir.Magnitude > 0.5 then dir.Unit else flat(m.model.PrimaryPart.CFrame.LookVector).Unit
		local marks: { any } = {}
		local dmg = m.def.dmg * (b.hit or 1)
		if b.same and ga.lastMarks then
			marks = ga.lastMarks
		elseif b.shape == "line" then
			local way = turned(dir, b.turn or 0)
			local from = if b.at == "cross" then you - way * b.len / 2 else me
			from += turned(way, 90) * (b.side or 0)
			table.insert(marks, { "line", from, { dir = way, length = b.len, width = b.w } })
			if b.go == "run" then
				local to = inside(ga, me + way * (b.len - 4), 7)
				task.delay(math.max(0, after - 0.12), function()
					if alive(ga) then
						pcall(Npcs.face, m.model, to)
						dash(ga, to, 0.5)
					end
				end)
			end
		elseif b.shape == "cone" then
			table.insert(marks, { "cone", me, { dir = turned(dir, b.turn or 0), radius = b.r, angle = b.angle } })
		elseif b.shape == "ring" then
			table.insert(marks, { "ring", me, { radius = b.r, inner = b.inner } })
		elseif b.at == "each" then
			for _, p in H.standing(inst) do
				local pr = rootOf(p)
				if pr then
					table.insert(marks, { "circle", Vector3.new(pr.Position.X, ga.floorY, pr.Position.Z), { radius = b.r } })
				end
			end
		else
			local at = if b.at == "me" then me elseif b.at == "lead" then you + lead elseif b.at == "front" then me + dir * (b.off or 8) else you
			for k = 1, if b.at == "spot" then b.fan or 1 else 1 do
				local spot = if b.at == "spot" then you + turned(dir, (b.turn or 0) + 360 * (k - 1) / (b.fan or 1)) * (b.off or 9) else at
				table.insert(marks, { "circle", spot, { radius = b.r }, (k - 1) * (b.gap or 0) })
			end
			if b.go == "leap" then
				leap(ga, at, after)
			end
		end
		ga.lastMarks = marks
		-- (who stood in one as it was drawn: out of it, or behind a guard, when it lands is what it remembers)
		for _, k in marks do
			local shape, at, opts, late = k[1], k[2], table.clone(k[3]), k[4] or 0
			opts.motion = nil
			local stood = {}
			for _, p in H.standing(inst) do
				local pr = rootOf(p)
				if pr and H.insideTele(shape, at, opts, pr.Position) then
					stood[p] = true
				end
			end
			task.delay(late, function()
				if not alive(ga) then
					return
				end
				-- (one move, one blow for anybody: two of its marks over each other hit once)
				D.telegraph(inst, shape, at, opts, after, dmg, m)
				task.delay(after - 0.03, function()
					if not alive(ga) then
						return
					end
					for p in stood do
						local pr, w = rootOf(p), L.walking[p]
						if pr and w then
							local still = H.insideTele(shape, at, opts, pr.Position)
							if still and w.blocking then
								ga.tally.guard += 1
								ga.guarded = true
							elseif not still or (w.dodgeUntil or 0) > os.clock() then
								ga.tally.dodge += 0.5
								ga.dodged = true
							end
						end
					end
				end)
			end)
		end
	end
	-- a move of its own, start to end. Returns how long it takes
	local function perform(ga: any, move: any): number
		local m = ga.m
		local target, r = pick(ga)
		if not target or not r then
			return 0.5
		end
		ga.n += 1
		ga.moving = move.id .. "#" .. ga.n
		local fast = T[ga.stage].wind * (T.fast[ga.phase] or 1) * (ga.slow or 1)
		local last = 0
		pcall(Npcs.face, m.model, r.Position)
		pull(m)
		if move.nap then
			m.model:SetAttribute("Asleep", true)
			m.exposedUntil, m.exposeMult = os.clock() + move.nap, T.nap
			Talk.bubble(m.model, "Zzz...", move.nap)
			task.delay(move.nap, function()
				m.model:SetAttribute("Asleep", nil)
			end)
		end
		for _, b in move.beats do
			for k = 0, (b.rep or 1) - 1 do
				local t = (b.t + k * (b.every or 0.5)) * (if fast < 1 then fast else 1)
				local slip = if b.go == "behind" then 0.45 else 0
				last = math.max(last, t + slip + b.after * fast + (b.gap or 0) * ((b.fan or 1) - 1))
				task.delay(t, function()
					if not alive(ga) then
						return
					end
					local tr = rootOf(target)
					if not tr then
						return
					end
					local function strike()
						if not alive(ga) then
							return
						end
						pcall(Npcs.face, m.model, tr.Position)
						local wait = b.after * fast
						m.model:SetAttribute("BossMotion", if b.go == "leap" then "slam" elseif b.shape == "line" and b.go == "run" then "charge" elseif b.shape == "cone" then (if k % 2 == 0 then "sweep" else "cross") else move.pose)
						m.model:SetAttribute("BossWind", wait)
						m.model:SetAttribute("BossImpact", workspace:GetServerTimeNow() + wait)
						mark(ga, move, b, target)
					end
					if slip > 0 then
						local away = flat(tr.Position - posOf(ga))
						away = if away.Magnitude > 1 then away.Unit else Vector3.new(0, 0, 1)
						dash(ga, tr.Position + away * 10, slip - 0.08)
						task.delay(slip, strike)
					else
						strike()
					end
				end)
			end
		end
		-- (and then it stands open: that is when to hit it)
		if move.open then
			local t = math.max(last + 0.1, move.nap or 0)
			task.delay(t, function()
				if alive(ga) then
					D.openBoss(ga.inst, ga.boss, move.open, true)
				end
			end)
			last = t + move.open
		end
		return last
	end

	-- the order of its moves: the lesson first, then its own, then what it learned. Never dice: you can learn it
	local function program(ga: any): { any }
		local w, st = ga.row, ga.stage
		local ans = ga.keep.how and w.answers[ga.keep.how]
		local function answer(list: { any }, at: number)
			if ans and st ~= "e" then
				table.insert(list, at, { m = ans.move, see = ans.see, tone = "danger" })
			end
		end
		if st == "e" then
			return { { m = w.dodge, see = w.see.dodge, lesson = "dodge" }, { m = w.guard, see = w.see.guard, lesson = "guard" }, { m = w.e[1] }, { m = w.dodge }, { m = w.guard } }
		elseif st == "d" or st == "c" then
			local list: { any } = { { m = w.d[1] }, { m = w.guard }, { m = w.d[2] }, { m = w.dodge } }
			answer(list, 2)
			if st == "d" and ga.keep.aid then
				-- (whoever you helped up told you how it comes: you hear it again, and its first one is slower for you)
				list[1].see, list[1].by, list[1].lesson = w.see.tip, w.see.left[1], "aid"
			end
			if st == "c" then
				table.insert(list, 4, { m = w.den[1][1] })
			end
			return list
		end
		local p = ga.phase
		local list: { any } = {}
		if p == 1 then
			list = { { m = w.den[1][1] }, { m = w.guard }, { m = w.d[1] }, { m = w.dodge } }
			answer(list, 3)
		elseif p == 2 then
			list = { { m = w.den[2][1] }, { m = w.d[2] }, { m = w.den[2][2] }, { m = w.den[1][1] } }
			answer(list, 4)
		else
			list = { { m = w.den[3][1] }, { m = w.den[2][2] }, { m = w.den[2][1] } }
			answer(list, 2)
		end
		return list
	end

	-- ── it comes in ──
	function G.start(inst: any, room: any, stage: string, o: any?): boolean
		if inst.ga or inst.done then
			return false
		end
		local player, life = o and o.player, o and o.life
		if not player then
			player, life = whose(inst, function()
				return stage
			end)
		end
		if not player or not life then
			return false
		end
		local keep = GA.state(life)
		local row = GA.byId[keep.id]
		local ga: any = {
			inst = inst, room = room, stage = stage, host = player, life = life, keep = keep, row = row, you = tostring(life.first or player.DisplayName),
			step = "hush", at = room.layout.bossSpot or room.layout.center, floorY = room.layout.floorY, phase = 1, n = 0, i = 0, was = inst.boss, gates = gatesOf(life),
			tally = { far = 0, near = 0, friends = 0, dodge = 0, guard = 0 }, hits = 0,
		}
		inst.ga = ga
		ga.run = inst.gaRun
		local now = os.clock()
		ga.comeAt = now + (if stage == "e" then T.calm else 0)
		if stage == "d" then
			-- (behind you: the far end of the hall from where you stand)
			local r = rootOf(player)
			local far = -1
			for _, p in room.layout.spawns or {} do
				local d = if r then flat(p - r.Position).Magnitude else 0
				if d > far and d < 60 then
					ga.at, far = p, d
				end
			end
		end
		return true
	end
	-- its first words, then its body, then the film of it
	local function enter(ga: any, now: number)
		local inst, room, row, tune = ga.inst, ga.room, ga.row, T[ga.stage]
		local m = body(inst, room, row, ga.stage, ga.at)
		if not m then
			ga.over = true
			inst.ga = nil
			return
		end
		ga.m = m
		ga.floor = m.hum.MaxHealth * tune.floor
		-- (it can't be brought down before its den: it goes. And whose blows they were, for next time)
		local was = m.guard
		m.guard = function(mm: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local through, soaked = was(mm, amount, crit)
			if through > 0 then
				local kind = "friends"
				if life == ga.life then
					local r = rootOf(ga.host)
					kind = if r and flat(r.Position - posOf(ga)).Magnitude > 20 + (m.bulk or 1) * 2 then "far" else "near"
				end
				ga.tally[kind] += through
				if ga.stage == "b" then
					-- (no blow takes it past its next change, or past its end: both are seen)
					local stop = if ga.step == "down" or ga.step == "gone" then 1 elseif ga.phase < 3 then T.phases[ga.phase] - 0.002 else G.CHASE.fall - 0.002
					through = math.max(0, math.min(through, H.hpOf(mm) - m.hum.MaxHealth * stop))
				elseif tune.floor > 0 then
					through = math.max(0, math.min(through, H.hpOf(mm) - ga.floor))
				end
			end
			return through, soaked
		end
		-- nobody dies of its first two meetings: whoever would is put on their feet again, and for whose life it is, it's over
		m.onLethal = if ga.stage == "b" or ga.stage == "c" then nil else function(_m: any, victim: any, h: any): boolean
			local w = L.walking[victim]
			h.Health = math.max(1, h.MaxHealth * 0.25)
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 1.6)
			end
			if victim == ga.host then
				ga.felled = true
			end
			return true
		end
		local phases = if ga.stage == "b" then 3 else 1
		ga.boss = { ga = true, m = m, def = { name = row.name, title = row.title }, id = row.kind, name = row.name, title = row.title, phase = 1, phases = phases, nextPattern = math.huge, maxHp = math.floor(m.hum.MaxHealth), room = room.index, kind = row.kind, startedAt = now, mid = if ga.stage == "d" then true else nil }
		inst.boss = ga.boss
		inst.bossHp = nil
		H.hold(inst, room, tune.film)
		ga.step, ga.untilT = "film", now + tune.film
		H.cineTo(inst, {
			kind = "bossIntro", boss = row.kind, theme = inst.theme, staging = "ga_" .. ga.stage, seen = false, at = H.v3t(ga.at), look = H.lookAt(room),
			title = row.name, sub = row.title, kicker = G.kicker(ga), rank = inst.rank, monster = row.kind, scale = row.size[GA.STAGE[ga.stage]], hold = tune.film, ga = row.id,
		})
		H.tell(inst)
	end
	function G.kicker(ga: any): string
		return if ga.stage == "e" then "SOMETHING ELSE IS IN HERE" elseif ga.stage == "d" then "IT FOUND YOU AGAIN" elseif ga.stage == "c" then (if ga.run and ga.run.how == "trade" then "IT KEPT ITS WORD" elseif ga.run and ga.run.late then "TOO LATE" else "IT HAS " .. string.upper(ga.run and ga.run.who or "somebody of yours")) else "THE LAST TIME"
	end

	-- (for a film: back to its own spot, where there is room round it. Whoever stands on that spot has it a few steps farther off)
	local function goesHome(ga: any)
		pcall(function()
			local lay, r = ga.room.layout, ga.m.model.PrimaryPart
			local me = rootOf(ga.host)
			local at = Vector3.new(ga.at.X, r.Position.Y, ga.at.Z)
			local stand = if me then nil else H.lookAt(ga.room)
			local to = if me then Vector3.new(me.Position.X, at.Y, me.Position.Z) else Vector3.new(stand[1], at.Y, stand[3])
			local size = ga.row.size[GA.STAGE[ga.stage]] or 1
			local need = 10 + 6 * size
			if (at - to).Magnitude < need then
				local way = flat(lay.center - to)
				way = if way.Magnitude > 4 then way.Unit else (flat((lay.far or lay.center) - (lay.near or to)) + Vector3.new(0, 0, -0.01)).Unit
				at = to + way * need
				at = Vector3.new(at.X, r.Position.Y, at.Z)
			end
			ga.m.model:PivotTo(CFrame.lookAt(at, to))
			-- (and it stays there: it was on its way to somewhere, and would walk out of its own film)
			r.AssemblyLinearVelocity = Vector3.zero
			r.Anchored = true
			pull(ga.m)
		end)
	end

	-- ── it goes ──
	local function leave(ga: any, why: string, now: number)
		local inst, m, tune = ga.inst, ga.m, T[ga.stage]
		ga.why, ga.over = why, true
		-- (the chase: somebody is standing there who can go home now. The film ends on them)
		local run = ga.stage == "c" and inst.gaRun or nil
		local free = run and run.how ~= "trade" and run.person and run.person.model.PrimaryPart and run.person or nil
		local take = tune.take + (if free then tune.free else 0)
		ga.step, ga.untilT = "gone", now + take
		local keep = ga.keep
		pull(m)
		H.hold(inst, ga.room, take, true)
		local title, sub
		if ga.stage == "e" then
			-- what it takes: a friend's charm, if somebody is in there with you; else your ribbon; else the boss's prize
			local friend = nil
			for _, p in H.standing(inst) do
				if p ~= ga.host then
					friend = p
				end
			end
			local ally = inst.allies and inst.allies[1]
			local who = if friend then friend.DisplayName elseif ally and ally.model then ally.model.Name else nil
			keep.took = if who then { k = "charm", who = string.sub(tostring(who), 1, 40) } elseif ga.gates % 2 == 1 then { k = "ribbon" } else { k = "prize" }
			keep.met = 1
			title, sub = "It took " .. GA.thing(keep), "Now it has your mark. And you have its."
		elseif ga.stage == "d" then
			keep.met, keep.sign, keep.aid = 2, nil, nil
			title, sub = if why == "felled" then "It left you standing" else "It ran", if why == "felled" then "It could have. It wants you to come." else "Half its Health, and it was gone."
			if why == "felled" then
				keep.kept = math.min(9, (keep.kept or 0) + 1) -- (what this hall would have paid: it is in the heap at its den)
			end
		elseif ga.stage == "c" then
			title, sub = if free then "It let go of " .. run.who else "It ran for its den", "Next time there's nowhere left to run."
		end
		-- (it goes the way it came in: there is room there, and nothing of the hall between it and you)
		goesHome(ga)
		local near = nil
		pcall(function()
			local r = free and free.model.PrimaryPart
			local me = r and rootOf(ga.host)
			if me then
				free.model:PivotTo(CFrame.lookAt(r.Position, Vector3.new(me.Position.X, r.Position.Y, me.Position.Z)))
				near = H.v3t(r.Position)
			end
		end)
		keep.how = GA.how(ga.tally)
		if ga.stage == "c" then
			keep.next = 0
		end
		keep.felled = (why == "felled") or nil
		GA.rest(keep, ga.gates)
		pcall(G.saved, ga)
		H.cineTo(inst, {
			kind = "bossIntro", boss = ga.row.kind, theme = inst.theme, staging = "ga_take", seen = false, at = H.v3t(posOf(ga)), look = H.lookAt(ga.room),
			title = title, sub = sub, kicker = ga.row.name, rank = inst.rank, monster = ga.row.kind, scale = ga.row.size[GA.STAGE[ga.stage]], hold = take, near = near, ga = ga.row.id, why = why, took = ga.stage == "e" or nil, plain = true,
		})
		speak(ga, if ga.stage == "e" then ga.row.see.take else ga.row.see.away)
		H.tell(inst)
	end
	-- the room is the Gate's again
	local function clear(ga: any)
		local inst, room, m = ga.inst, ga.room, ga.m
		if m then
			local i = table.find(room.monsters, m)
			if i then
				table.remove(room.monsters, i)
			end
			local r = m.model and m.model.PrimaryPart
			if r then
				H.fxTo(inst, "gaGone", { at = H.v3t(r.Position) })
			end
			pcall(Npcs.removeMonster, m)
		end
		if inst.boss == ga.boss then
			inst.boss = ga.was
		end
		if ga.stage == "b" then
			-- (the heap: a chest for getting this far, and one for every time it took what a hall would have paid)
			for k = 1, 1 + math.min(2, ga.keep.kept or 0) do
				pcall(H.chest, inst, room.layout.center + Vector3.new((k - 1.5) * 9, 0, 10), ga.floorY, false)
			end
			ga.keep.kept = nil
		end
		if ga.stage == "d" and ga.why == "hurt" then
			-- (what it dropped as it ran: a chest, and crystals, as a guardian leaves)
			local at = room.layout.center
			pcall(H.crystals, inst, at, 2, ga.floorY)
			pcall(H.chest, inst, at + Vector3.new(0, 0, 8), ga.floorY, false)
		end
		inst.ga, inst.gaDone = nil, ga
		if room.holdUntil then
			room.holdUntil = os.clock()
		end
		if ga.stage == "e" then
			say(inst, if ga.row.voice then ga.row.name else "", GA.fill(ga.row.see.go, ga.keep, { you = ga.you }), "info")
			task.delay(3.4, function()
				if not inst.done or inst.closeAt then
					L.event:FireClient(ga.host, { fx = "story", who = "", line = string.format("There's a mark on your hand that wasn't there before. %s will be back.", ga.row.name), tone = "info" })
				end
			end)
		end
		H.tell(inst)
	end
	-- (the life side, the record: one place for whatever a meeting leaves)
	function G.saved(ga: any)
		local life = ga.life
		life.flags = life.flags or {}
		if ga.stage == "e" then
			life.flags.gaMet = true
			if H.sim and H.sim.highlight then
				pcall(H.sim.highlight, H.sim, life, ga.row.name .. " took " .. GA.thing(ga.keep))
			end
		end
	end

	-- ── its signs: something it left in a hall, and somebody it left alive ──
	-- (the hall it uses: the second or later, a plain fight. What else would have gone on in there makes way for it,
	-- as it does for a lesson: one thing at a time)
	local GIVES = { ambush = true, surge = true, hazard = true }
	-- (want: this one, whatever it is: the mod menu)
	local function hallFor(inst: any, want: number?): number
		if inst.gaHall and not want then
			return inst.gaHall
		end
		local best, score = want or 0, -1
		for _, room in if want then {} else inst.rooms do
			local made = room.turn and (string.sub(room.turn.id, 1, 5) == "made_" or room.turn.mine ~= nil)
			if room.kind == "halls" and room.index >= inst.at and room.state ~= "active" and room.state ~= "cleared" and not room.mid and not room.task and not room.captive and not room.isSide and not room.alt and not room.champion and not made
				and (room.event == nil or GIVES[room.event]) and room.layout.islands == nil and not room.layout.grove and #(room.layout.spawns or {}) >= 4 then
				local s = (if room.index >= 2 then 4 else 0) + (if room.turn == nil then 2 else 0) + (if room.event == nil then 1 else 0) - room.index * 0.1
				if s > score then
					best, score = room.index, s
				end
			end
		end
		inst.gaHall = best
		local room = inst.rooms[best]
		if room then
			local k = room.turn and inst.turns and table.find(inst.turns, room.turn.id)
			if k then
				table.remove(inst.turns, k)
			end
			room.turn, room.event = nil, nil
		end
		return best
	end
	local function plainHall(inst: any, room: any): boolean
		return hallFor(inst) == room.index
	end
	G.plainHall, G.hallFor = plainHall, hallFor
	function G.sign(inst: any, room: any, player: any, life: any)
		local keep = GA.state(life)
		local row = GA.byId[keep.id]
		inst.gaDone = true
		local at, best = room.layout.center, -1
		for _, p in room.layout.spawns or {} do
			local away = math.min(flat(p - (room.layout.near or room.layout.center)).Magnitude, flat(p - (room.layout.far or room.layout.center)).Magnitude)
			if away > best then
				at, best = p, away
			end
		end
		local face = room.layout.near or room.layout.center
		local base = CFrame.lookAt(Vector3.new(at.X, room.layout.floorY, at.Z), Vector3.new(face.X, room.layout.floorY, face.Z + 0.01))
		local model = Signs.build(row, base)
		model.Parent = inst.layout.model or workspace
		-- (whoever it left can be helped up: then they say how it fights, and that is worth something when it comes)
		pcall(function()
			local spot = Instance.new("Part")
			spot.Name, spot.Size, spot.Transparency = "Say", Vector3.new(1, 1, 1), 1
			spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
			spot.CFrame = base * CFrame.new(-2.2, 2, -1.4)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText, prompt.ObjectText = "Help up", row.see.left[1]
			prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0.4, 11, false
			prompt.Parent = spot
			spot.Parent = model
			prompt.Triggered:Connect(function(who: Player)
				G.help(inst, who)
			end)
		end)
		inst.gaSign = { model = model, base = base, at = base.Position, player = player, life = life, row = row, keep = keep, room = room, n = 0 }
		-- (it counts from the moment it is there: whoever walks past it has had it all the same)
		keep.sign = true
		GA.rest(keep, gatesOf(life))
		L.event:FireClient(player, { fx = "story", who = "", line = "The mark on your hand goes cold. Something of its own is in this hall.", tone = "info" })
	end
	-- somebody helped them up
	function G.help(inst: any, _who: any)
		local s = inst.gaSign
		if not s or s.helped then
			return
		end
		s.helped, s.keep.aid = true, true
		local say_ = s.model:FindFirstChild("Say")
		if say_ then
			say_:Destroy()
		end
		pcall(Signs.person, s.model, s.row, s.base * CFrame.new(-2.2, 0, -1.2), true)
		if s.n < 3 then
			s.n, s.next = 2, 0
		else
			s.tipAt = math.max(os.clock() + 0.2, (s.goneAt or s.watchAt or 0) + 0.5)
		end
	end
	-- a film of it where no fight goes with it: it stands where it is, nothing hurts it, and it is gone when the film is
	-- (o: staging, face, to = players, hold, kicker, sub, plus = what else that staging wants to know)
	function G.film(inst: any, m: any, row: any, o: any)
		m.guard = function(): (number, boolean?)
			return 0, true
		end
		m.inertUntil = math.huge
		m.model:SetAttribute("OnlySeen", true) -- (nobody locks on to it: whoever skipped the film fought the empty air)
		local r = m.model.PrimaryPart
		pcall(function()
			local at = r.Position
			m.model:PivotTo(CFrame.lookAt(at, Vector3.new(o.face.X, at.Y, o.face.Z)))
			r.Anchored = true
		end)
		local data: any = {
			fx = "cine", kind = "bossIntro", boss = row.kind, theme = inst.theme, staging = o.staging, seen = false, at = H.v3t(r.Position), look = H.v3t(o.face), body = m.model,
			title = row.name, sub = o.sub, kicker = o.kicker, rank = inst.rank, monster = row.kind, scale = row.size[GA.STAGE[o.stage]], hold = o.hold, ga = row.id, plain = true,
			encounter = string.format("ga_%s_%s_%d", row.id, tostring(inst.id), math.floor(os.clock() * 1000)),
		}
		pcall(function()
			local frame, big = m.model:GetBoundingBox()
			data.center, data.extent = H.v3t(frame.Position), H.v3t(big)
		end)
		for k, v in o.plus or {} do
			data[k] = v
		end
		for _, p in o.to do
			L.event:FireClient(p, data)
		end
		-- (by its own clock: the Gate may be over before that)
		task.delay(o.hold, function()
			local root = m.model and m.model.PrimaryPart
			if root then
				H.fxTo(inst, "gaGone", { at = H.v3t(root.Position) })
			end
			pcall(Npcs.removeMonster, m)
			if o.after then
				o.after()
			end
		end)
	end
	-- (a hall that is won counts as behind you at once: you are in it as long as the next one hasn't begun)
	local function still(inst: any, room: any): boolean
		local now, before = inst.rooms[inst.at], inst.rooms[inst.at - 1]
		return now == room or before == room and now ~= nil and now.state == "wait"
	end
	-- AND IT IS STILL THERE: in the door you came in by, in the dark, looking at you. A look, and it goes. It hits
	-- nobody and nothing hits it
	local function watch(inst: any, s: any): boolean
		if not G.WATCH then
			return false
		end
		local room, lay = s.room, s.room.layout
		local near: { any } = {}
		local you: Vector3? = nil
		for _, p in H.standing(inst) do
			local r = rootOf(p)
			if r and flat(r.Position - s.at).Magnitude < 45 then
				table.insert(near, p)
				you = you or r.Position
			end
		end
		if not you or inst.done or inst.ga or inst.boss or not still(inst, room) then
			return false
		end
		-- (over your shoulder as you look at the stone: the door you came in by, or a good way toward it)
		local best, score = nil, -math.huge
		local c, size = lay.center, lay.size
		local door = lay.near or lay.center
		-- (nothing big between the two of you)
		local rule = RaycastParams.new()
		rule.FilterType = Enum.RaycastFilterType.Exclude
		local out: { any } = { s.model, Npcs.folder }
		for _, p in near do
			table.insert(out, p.Character)
		end
		rule.FilterDescendantsInstances = out
		local function free(p: Vector3): boolean
			local from = you :: Vector3
			local ok, hit = pcall(function()
				return workspace:Raycast(from, p + Vector3.new(0, 7, 0) - from, rule)
			end)
			return not ok or hit == nil
		end
		for k = 0, 11 do
			local way = turned(Vector3.new(0, 0, 1), k * 30)
			for _, far in { 34, 26 } do
				local p = Vector3.new((you :: Vector3).X, lay.floorY, (you :: Vector3).Z) + way * far
				if math.abs(p.X - c.X) < size.X / 2 - 7 and math.abs(p.Z - c.Z) < size.Y / 2 - 7 then
					local v = far * 0.4 - flat(p - door).Magnitude * 0.5 + (if free(p) then 30 else 0)
					if v > score then
						best, score = p, v
					end
				end
			end
		end
		if not best then
			return false
		end
		local m = body(inst, room, s.row, "d", best)
		if not m then
			return false
		end
		local i = table.find(room.monsters, m)
		if i then
			table.remove(room.monsters, i)
		end
		room.total = math.max(0, (room.total or 1) - 1)
		s.seen = m
		G.film(inst, m, s.row, { staging = "ga_watch", stage = "d", face = you, to = near, hold = T.watch, kicker = "IT NEVER LEFT", sub = s.row.see.watch, after = function()
			s.seen = nil
		end })
		return true
	end
	-- (an arena's next round comes up on the same floor: not while somebody stands there and reads, and not before they
	-- have had the time to walk over)
	local function quiet(inst: any, s: any, now: number)
		local nx = inst.rooms[inst.at]
		if not nx or nx == s.room or nx.state ~= "wait" then
			return
		end
		s.from = s.from or now
		local hold_ = s.n == 0 and now - s.from < 9 and D.insideRoom(nx.layout, s.at + Vector3.new(0, 3, 0))
		if not hold_ and (s.n < 3 or s.watchAt or s.seen or s.tipAt) then
			for _, p in H.standing(inst) do
				local r = rootOf(p)
				hold_ = hold_ or r ~= nil and flat(r.Position - s.at).Magnitude < 20
			end
		end
		if hold_ then
			nx.readyAt = math.max(nx.readyAt or 0, now + 1.2)
		end
	end
	local function readSign(inst: any, now: number)
		local s = inst.gaSign
		quiet(inst, s, now)
		if s.n >= 3 then
			if s.watchAt and now >= s.watchAt then
				s.watchAt = nil
				local ok, came = pcall(watch, inst, s)
				if not ok then
					warn("[GotAway] it looks at you: " .. tostring(came))
				end
				s.goneAt = now + (if ok and came then T.watch + 0.1 else 0)
				s.tipAt = if s.helped then s.goneAt + 0.6 else nil
				s.till = s.goneAt + 30
			elseif s.tipAt and now >= s.tipAt then
				s.tipAt, s.till = nil, now
				say(inst, s.row.see.left[1], s.row.see.tip, "party")
			elseif s.till and now >= s.till and not s.seen then
				inst.gaSign = nil
			end
			return
		end
		if now < (s.next or 0) then
			return
		end
		for _, p in H.standing(inst) do
			local r = rootOf(p)
			if r and flat(r.Position - s.at).Magnitude < 16 then
				s.n += 1
				s.next = now + 4.2
				local line = if s.n == 1 then s.row.see.sign elseif s.n == 2 then s.row.see.flag else s.row.see.left[2]
				say(inst, if s.n >= 3 then s.row.see.left[1] else "", GA.fill(line, s.keep), "info")
				if s.n >= 3 then
					s.watchAt = now + T.told
				end
				return
			end
		end
	end

	-- ── the steps ──
	function G.holds(inst: any, room: any, _now: number): boolean
		if inst.ga then
			return true
		elseif inst.gaDone or not room then
			return false
		end
		local plan = G.plan(inst)
		if plan.what == "e" and room.kind == "boss" and inst.at >= #inst.rooms then
			return G.start(inst, room, "e", plan)
		elseif plan.what == "strike" and plainHall(inst, room) then
			return G.start(inst, room, "d", plan)
		elseif plan.what == "sign" and plainHall(inst, room) then
			local ok, err = pcall(G.sign, inst, room, plan.player, plan.life)
			if not ok then
				warn("[GotAway] its signs: " .. tostring(err))
			end
		end
		return false
	end
	function G.fight(inst: any, room: any, boss: any, now: number)
		local ga = inst.ga
		if not ga or ga.boss ~= boss then
			return
		end
		local m, tune = ga.m, T[ga.stage]
		if ga.step == "gone" then
			if now >= ga.untilT or (inst.intro and inst.intro.over and now >= (room.holdUntil or 0)) then
				clear(ga)
			end
			return
		elseif ga.step == "film" then
			if now < (room.holdUntil or 0) then
				return
			end
			ga.step, ga.untilT = "on", now + (tune.secs or 1e6)
			ga.from, ga.nextAt = ga.from or now, now + 0.4
			ga.list = program(ga)
			H.tell(inst)
		end
		local hp = H.hpOf(m)
		-- (the bar, and the clock)
		if now - (inst.toldAt or 0) > 0.25 and (inst.bossHp ~= math.floor(hp) or math.ceil(ga.untilT - now) ~= ga.shown) then
			inst.bossHp, inst.toldAt, ga.shown = math.floor(hp), now, math.ceil(ga.untilT - now)
			H.tell(inst)
		end
		if ga.stage == "b" then
			local share = hp / math.max(1, m.hum.MaxHealth)
			if ga.step == "down" then
				G.waiting(ga, now)
				return
			elseif ga.phase < 3 and share <= T.phases[ga.phase] then
				G.turn(ga, ga.phase + 1, now)
				return
			elseif share <= G.CHASE.fall then
				G.down(ga, now)
				return
			end
		end
		if ga.felled then
			leave(ga, "felled", now)
			return
		elseif tune.floor > 0 and hp <= ga.floor + 1 then
			if not ga.saidHurt then
				ga.saidHurt = true
				speak(ga, ga.row.see.hurt)
			end
			if now - ga.from >= tune.least then
				leave(ga, "hurt", now)
				return
			end
		elseif now >= ga.untilT then
			leave(ga, "held", now)
			return
		end
		if now >= ga.nextAt then
			-- (whoever is down is waited for: it wants a fight)
			ga.i += 1
			local it = ga.list[(ga.i - 1) % #ga.list + 1]
			-- (a lesson is slower the first time, and said again when it went wrong)
			ga.slow = if it.lesson and ga.i <= #ga.list then 1.2 else nil
			if it.see and not it.told then
				it.told = true
				if it.by then
					say(inst, it.by .. " told you", it.see, "party")
				else
					speak(ga, it.see, it.tone or "danger")
				end
			end
			local secs = perform(ga, it.m)
			ga.nextAt = now + secs + tune.rest * (if ga.phase == 3 then 0.8 else 1)
			ga.busyTill = now + secs
		elseif now >= (ga.busyTill or 0) then
			-- between two moves: it comes nearer, or goes round you
			local _, r = pick(ga)
			if r then
				local me = posOf(ga)
				local off = flat(me - r.Position)
				local d = off.Magnitude
				local want = T.near
				local way = if d > 0.5 then off.Unit else Vector3.new(0, 0, 1)
				local to = r.Position + turned(way, if d < want + 8 then (if ga.n % 2 == 0 then 24 else -24) else 0) * want
				local go = inside(ga, to, 7)
				Npcs.aiCtx.move(m, Npcs.aiCtx.steer(m, me, go))
			end
		end
	end
	function G.tick(inst: any, now: number)
		if inst.story then
			G.wrap()
			if #H.standing(inst) > 0 then
				G.chase(inst, now)
			end
		end
		local ga = inst.ga
		if ga and ga.step == "hush" then
			if not ga.said and now >= ga.comeAt then
				ga.said = true
				ga.comeAt = now + T.hush
				speak(ga, if ga.stage == "e" then ga.row.see.come elseif ga.stage == "b" then ga.row.see.den else ga.row.see.strike)
				H.fxTo(inst, "gaCome", { at = H.v3t(ga.at), id = ga.row.id, time = T.hush })
			elseif ga.said and now >= ga.comeAt then
				local ok, err = pcall(enter, ga, now)
				if not ok then
					warn("[GotAway] it didn't come: " .. tostring(err))
					inst.ga, inst.gaDone = nil, ga
					inst.boss = ga.was
				end
			end
			return
		end
		if inst.gaRun then
			return
		end
		if inst.gaSign then
			readSign(inst, now)
		end
		if ga or inst.gaDone or #H.standing(inst) == 0 then
			return
		end
		local plan = G.plan(inst)
		if plan.what == "strike" and not inst.boss then
			-- (in the middle of a hall: half of them are down, and more is coming than you thought)
			local room = inst.rooms[inst.at]
			if room and room.state == "active" and not room.holdUntil and plainHall(inst, room) and (room.wave or 1) >= #(room.waves or {}) then
				local left = 0
				for _, m in room.monsters do
					left += if H.hpOf(m) > 0 then 1 else 0
				end
				if left > 0 and left <= math.max(1, (room.waveSize or room.total or 2) * 0.5) then
					G.start(inst, room, "d", plan)
				end
			end
		end
	end
	function G.line(inst: any): (string?, number?)
		local ga = inst.ga
		local s = inst.gaSign
		if s and not ga and s.n < 3 and still(inst, s.room) then
			return "Look at what it left in this hall", nil
		elseif not ga then
			return G.chaseLine(inst), nil
		elseif ga.step == "hush" then
			return nil, nil
		elseif ga.step == "down" then
			return "It's down. Say how it ends", nil
		end
		if ga.stage == "e" then
			if ga.step ~= "on" then
				return "Something is here", nil
			end
			local left = math.max(0, math.ceil(ga.untilT - os.clock()))
			return string.format("Hold on! You can't win this one yet (%ds)", left), left
		elseif ga.stage == "d" then
			return "Drive off " .. ga.row.name, nil
		end
		return if ga.stage == "c" then "Make " .. ga.row.name .. " let go" else "Bring down " .. ga.row.name, nil
	end
	-- under its bar, where a phone shows it too: what makes it go
	function G.ask(inst: any): string?
		local ga = inst.ga
		if ga.step ~= "on" then
			return nil
		elseif ga.stage == "e" then
			return string.format("Hold on: %d s", math.max(0, math.ceil(ga.untilT - os.clock())))
		end
		return if ga.stage == "d" then "It runs when half is left" elseif ga.stage == "c" then "Hurt it until it lets go" else nil
	end
	require(script.Parent:WaitForChild("GotAwayChase")).install(H, G, { body = body, say = say, speak = speak, rootOf = rootOf, flat = flat, pull = pull, goesHome = goesHome })
	return G
end

return GotAway
