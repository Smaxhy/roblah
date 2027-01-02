--[[
	A CLASS'S OWN TRIAL, RUN (Games/BitLeveling/ClassTrials says what each is). Dungeon builds the
	Gate and does the rest; it asks here what a hall is for, when it is done, and what a foe's guard
	lets through.

		local CT = ClassTrial.install(H)          H: Dungeon's own helpers
		CT.pick(life, class, story, saved?) -> def?   the class's own version of a trial's story Gate
		CT.begin(inst, life)                      the Gate is built: start at the hall they had reached
		CT.fill(inst, room, players) -> bool      a hall's foes (true: they are ours)
		CT.boss(inst)                             the keeper has come out
		CT.step(inst, room, now, dt, left) -> bool    is the hall done?
		CT.objective(inst, room) -> string?       the line at the top
		CT.cleared(inst, room)                    kept: next time starts after it
		CT.fell(inst, player)                     what felled them, and what to do about it
		CT.over(inst, outcome)                    the crown, then one free fight
		CT.stepFree(inst, now)

	A guard is a guard, never a multiplier for the Hunter: shut, a foe takes SHUT of a blow, as an
	armored elite does; open, all of it.
]]
local ClassTrial = {}

local SHUT = 0.2
local OPEN = 3 -- (seconds it stays open once you've found the way in)
local HAND_DOWN = 12
local TRIES = 3 -- (a year)
ClassTrial.TRIES, ClassTrial.SHUT, ClassTrial.OPEN = TRIES, SHUT, OPEN
local FREE = 40 -- (the new kit in hand: seconds of it)
local CROWN = { 3, 4, 5 } -- (the scene's length, by step)

ClassTrial.CROWN = CROWN

local ASK = {
	answer = "Slip its blow, then strike",
	string = "Only the end of a string gets through",
	heavy = "Only heavy blows get through",
	dash = "Strike it out of a dash",
	turn = "Only the marked one can be hurt",
	hand = "Bring down its other half first",
	none = "Nothing guards it now",
	cast = "Only your moves get through",
	far = "Strike it from far off",
	seal = "It can only be hurt inside the lit ring",
	back = "Strike it from behind",
	quiet = "Leave it alone for two seconds, then strike",
	block = "Take its blow on your guard, then strike",
	still = "Stand still for a second, then strike",
	gift = "Heal somebody, you or them, then strike",
	-- (an heir's own: Games/BitLeveling/HeirTrials, asked of HunterLive/AuthorityArts)
	weak = "Strike its weak side: it is marked for you",
	thrown = "Throw something at it, then strike",
	hushed = "Hush it, then strike",
	undone = "Go four seconds back, then strike",
	ordered = "Give the Order, then strike",
}
local HEIR = { weak = true, thrown = true, hushed = true, undone = true, ordered = true }
ClassTrial.ASK = ASK

function ClassTrial.install(H: any): any
	local CT: any = {}
	local L = H.L
	local all: any = nil
	pcall(function()
		all = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("ClassTrials"))
	end)
	CT.all = all
	local Crown: any = nil -- (after the crown: the week's Gate and the rivals)
	pcall(function()
		Crown = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("CrownGates"))
	end)
	local Own: any = nil -- (each Monarch's own Gate: Games/BitLeveling/MonarchTales)
	pcall(function()
		Own = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("MonarchTales"))
	end)
	local Heirs: any = nil -- (the Authority's five: server/HunterLive/AuthorityArts)
	pcall(function()
		Heirs = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("HeirTrials"))
	end)
	local Arc: any = nil -- (the Monarchs against the Measure: its walked places, server/HunterLive/Measure)
	pcall(function()
		Arc = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("MeasureArc"))
	end)
	local measure: any = nil
	local halls: any -- (below: server/HunterLive/TrialHalls)
	local stood: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- (how long each Hunter has stood still)

	-- how far this Hunter has got in a trial: kept on the life, by class and step
	local function keyOf(class: string, tier: number): string
		return "trial_at_" .. class .. "_" .. tier
	end
	local Exams: any = nil -- (the rank exams: Games/BitLeveling/RankExams)
	pcall(function()
		Exams = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("RankExams"))
	end)
	function CT.pick(class: string?, story: any, id: string?, sim: any?, life: any?): any
		if Exams and Exams.letter(id) then
			return Exams.pick(id, life, class, Exams.rivalName(sim, life))
		end
		if Heirs and id and Heirs.gates[id] then
			local d = table.clone(Heirs.gates[id])
			d.safe, d.rooms, d.class, d.once = true, d.stages, class or "fighter", true
			return d
		end
		if Crown and (id == "crown_gate" or id == "crown_rival") then
			local own = if id == "crown_gate" then Crown.weeks[select(2, Crown.week(os.time()))] else Crown.rivals[class or ""] or Crown.rivals.fighter
			local d = table.clone(own)
			d.safe, d.rooms, d.class, d.once = true, d.stages, class or "fighter", true
			return d
		end
		if Own and id and Own.gates[id] then
			local d = table.clone(Own.gates[id])
			d.class, d.once = class or "fighter", true
			return d
		end
		if Arc and id and Arc.gates[id] then
			local d = table.clone(Arc.gates[id])
			d.class, d.once = class or "fighter", true
			return if d.act == 3 then Arc.kings.shape(d, life) else d
		end
		local tier = story and story.trial and story.trial.tier
		local def = all and class and all[class] and tier and all[class][tier]
		if not def then
			return nil
		end
		local d = table.clone(def)
		d.safe, d.rooms, d.class = true, d.stages, class
		return d
	end
	function CT.begin(inst: any, life: any)
		local def = inst.storyDef
		if not def then
			return
		end
		inst.trialLife = life
		if def.measure and measure then
			measure.begin(inst, life)
		end
		if def.once then
			return -- (one go: nothing is kept between tries)
		end
		local at = math.clamp(math.floor(tonumber(life.flags[keyOf(def.class, def.trial.tier)]) or 0), 0, #inst.rooms - 1)
		-- (the halls already taken stand open, and you start at the end of the last of them)
		for i = 1, at do
			local room = inst.rooms[i]
			room.state = "cleared"
			for _, d in { room.door } do
				d:Destroy()
			end
			room.door = nil
			for _, d in room.layout.doors or {} do
				d:Destroy()
			end
		end
		if at > 0 then
			inst.at = at + 1
			inst.state = "cleared"
			inst.startedStage = at + 1
			local c = inst.rooms[at].layout.center
			local ahead = inst.rooms[at + 1].layout.center
			inst.layout.entry = CFrame.lookAt(c + Vector3.new(0, 4, 0), Vector3.new(ahead.X, c.Y + 4, ahead.Z))
		end
	end

	-- ── guards ──
	local function striker(life: any): (any, any)
		for player, w in L.walking do
			local s = H.sessions[player]
			if s and L.lifeOf(s) == life then
				return player, w
			end
		end
		return nil, nil
	end
	local function found(rule: string, m: any, player: any, w: any, now: number): boolean
		local ch = player.Character
		local path = tostring(ch and ch:GetAttribute("String") or "")
		if HEIR[rule] then
			return CT.heir ~= nil and CT.heir(rule, m, player) == true
		elseif rule == "answer" then
			return (w.counterStr or 0) > now or string.sub(path, 1, 1) == "C"
		elseif rule == "string" then
			return w.blowEnd ~= nil and #path >= 3
		elseif rule == "heavy" then
			return w.blowEnd == "heavy" or string.sub(path, -1) == "H"
		elseif rule == "dash" then
			return string.sub(path, 1, 1) == "D" or now - (w.lastDash or -10) < 0.6
		elseif rule == "cast" then
			return m.byMove == true
		elseif rule == "block" then
			return now - (w.turnedAt or -10) < OPEN
		elseif rule == "gift" then
			return now - (w.gaveAt or -10) < OPEN
		elseif rule == "still" then
			local s = stood[player]
			return s ~= nil and now - s.since >= 0.9
		elseif rule == "quiet" then
			return now - (m.trialStruck or 0) >= 2
		end
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local r = m.model and m.model.PrimaryPart
		if not root or not r then
			return false
		end
		local to = Vector3.new(root.Position.X - r.Position.X, 0, root.Position.Z - r.Position.Z)
		if rule == "far" then
			return to.Magnitude >= 20 + r.Size.X / 2
		elseif rule == "back" then
			return to.Magnitude > 0.1 and r.CFrame.LookVector:Dot(to.Unit) < -0.15
		elseif rule == "seal" then
			local spot = m.trialSpot
			return spot ~= nil and Vector3.new(spot.X - r.Position.X, 0, spot.Z - r.Position.Z).Magnitude <= 13 + math.min(6, r.Size.X / 2)
		end
		return false
	end
	-- (server/HunterLive/BossRules: the same guards on a Gate's own boss)
	CT.found, CT.striker = found, striker
	function CT.watch(inst: any, now: number)
		for _, player in H.standing(inst) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local s = stood[player]
			if root and (not s or (s.at - root.Position).Magnitude > 1.2) then
				stood[player] = { at = root.Position, since = now }
			end
		end
	end
	local function guard(inst: any, m: any, rule: string)
		m.trialRule = rule
		m.trialOpen = 0
		if m.trialGuard then
			return
		end
		m.trialGuard = true
		local under = m.guard or H.guardHit
		m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local now = os.clock()
			local r = m.trialRule
			if r and r ~= "none" and now > m.trialOpen then
				local opened = false
				if r ~= "turn" and r ~= "hand" then
					local player, w = striker(life)
					if player and w and found(r, m, player, w, now) then
						opened = true
						-- (a place is a place: it is open while it stands there, and shut when it doesn't)
						m.trialOpen = now + (if r == "seal" or HEIR[r] then 0.1 else OPEN)
						-- (seen: the same mark an exposed foe carries, with nothing added to the blow)
						if (m.exposedUntil or 0) < now then
							m.exposeMult, m.exposedUntil = 1, now + OPEN
						end
					end
				end
				if not opened then
					amount *= SHUT
				end
			end
			if life then
				m.trialStruck = now
			end
			return under(x, amount, crit, life)
		end
	end
	-- (for tests/class_trial_check: one foe with one guard, beside a Hunter)
	function CT.testGuard(player: any, rule: string): any
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local m = root and H.npcs.spawnMonster(6, root.Position + Vector3.new(0, 0, -8), nil, "dragonkin", true)
		if m then
			guard(nil, m, rule)
		end
		return m
	end
	local function ruleOf(stage: any, i: number): string?
		if stage.rule == "mix" then
			return stage.rules[(i - 1) % #stage.rules + 1]
		end
		return stage.rule
	end

	-- ── a hall ──
	local function spotOf(room: any, i: number): Vector3
		local s = room.layout.spawns or {}
		return if #s > 0 then s[(i * 5 - 1) % #s + 1] else room.layout.center
	end
	local function send(inst: any, room: any, stage: any, i: number, hp: number?, kind: string?): any
		local m = H.spawnInto(inst, room, spotOf(room, i), kind)
		if m and hp then
			m.hum.MaxHealth *= hp
			m.hum.Health = m.hum.MaxHealth
			m.lastHp = m.hum.Health
		end
		if m and stage and stage.dmg then
			m.def.dmg *= stage.dmg
		end
		local def = inst.storyDef
		if m and def and def.oath and def.oath.id == "time" and inst.trialFrom then
			m.def.dmg *= 1 + 0.07 * math.floor((os.clock() - inst.trialFrom) / 60)
		end
		return m
	end
	local function say(inst: any, line: string, tone: string?)
		H.fxTo(inst, "story", { who = "", line = line, tone = tone })
	end
	local function ring(inst: any, room: any, radius: number)
		local c = room.layout.center
		local n = 28
		for i = 1, n do
			local a = i / n * math.pi * 2
			local p = Instance.new("Part")
			p.Name = "TrialRing"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size = Vector3.new(0.35, 0.12, radius * 2 * math.pi / n * 0.6)
			p.Material, p.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(236, 200, 112)
			p.CFrame = CFrame.new(c.X + math.cos(a) * radius, room.layout.floorY + 0.12, c.Z + math.sin(a) * radius) * CFrame.Angles(0, -a, 0)
			p.Parent = inst.layout.model
		end
	end
	local function duel(inst: any, room: any, stage: any)
		local T = room.trial
		T.turn += 1
		T.at = ruleOf(stage, T.turn)
		T.foes = {}
		for k = 1, stage.foes[T.turn] do
			local m = send(inst, room, stage, T.turn * 3 + k, stage.hp, stage.kind)
			if m then
				table.insert(T.foes, m)
				if T.at then
					guard(inst, m, T.at)
				end
			end
		end
		if stage.each and T.at then
			say(inst, ASK[T.at] .. ".", nil)
		end
	end
	function CT.fill(inst: any, room: any, players: number): boolean
		local def = inst.storyDef
		local stage = def and def.stages and def.stages[room.index]
		if not stage then
			return false
		end
		inst.trialFrom = inst.trialFrom or os.clock()
		if room.kind == "boss" then
			room.waves = {}
			return true -- (the keeper fights without a crowd)
		end
		room.waves = {}
		room.event = nil
		room.trial = { goal = stage.goal, turn = 0, t = 0, kills = 0, lastKill = os.clock(), sent = 0, sentAt = 0, players = players }
		if stage.goal == "duel" then
			duel(inst, room, stage)
		elseif stage.goal == "hold" then
			ring(inst, room, stage.radius)
		elseif halls[stage.goal] then
			halls[stage.goal].fill(inst, room, stage, room.trial)
		end
		say(inst, stage.name .. ". " .. stage.say)
		return true
	end
	-- the keeper's own guard, a phase at a time
	-- (what the banner of a phase says: the keeper's own line, so one thing is said and not two)
	function CT.phaseLine(inst: any, k: number): string?
		local def = inst.storyDef
		if def and def.own then
			local named = inst.boss and inst.boss.def and inst.boss.def.phases
			return named and named[k - 1] and named[k - 1].line or nil
		end
		local p = def and def.keeper and def.keeper[k]
		return p and p.say or nil
	end
	local STILL = 1.6 -- (it stands and changes: nothing lands on it, and it lands nothing)
	local function keeperPhase(inst: any, k: number)
		local boss = inst.boss
		local def = inst.storyDef
		local p = def.keeper[math.clamp(k, 1, #def.keeper)]
		boss.trialPhase = k
		boss.trialAt = os.clock()
		boss.trialTurn = 1
		guard(inst, boss.m, ruleOf(p, 1) or "none")
		if k == 1 then
			say(inst, p.say, "danger")
		else
			local now = os.clock()
			boss.m.inertUntil = math.max(boss.m.inertUntil or 0, now + STILL)
			boss.m.cool = math.max(boss.m.cool or 0, now + STILL)
			H.tell(inst)
		end
	end
	-- the rival is a Hunter, not a monster: their own body, their class's moves, their crown on them
	function CT.body(inst: any, at: Vector3): any
		local who = inst.storyDef and inst.storyDef.hunter
		local NH = H.npcs and H.npcs.hunters
		if not who or not NH then
			return nil
		end
		return { make = function(): any
			local rank = who.rank or 6
			local m = NH.spawn({ rank = rank, class = who.class, sub = who.sub, tier = who.tier, name = who.name, seed = who.name, boss = true }, at, { boss = true, incident = inst.incident })
			if not m then
				return nil
			end
			-- (this Gate looks after it from here, as it does its monsters)
			for _, list in { NH.all, NH.live[m.incident] or {} } do
				local i = table.find(list, m)
				if i then
					table.remove(list, i)
				end
			end
			m.kind = "npc_hunter"
			m.def = table.clone(m.def)
			m.def.hp, m.def.dmg = H.Monsters.RANK_HP[rank] * 1.5 * (who.hp or 1), H.Monsters.RANK_DMG[rank] * 1.25 * (who.dmg or 1)
			m.hum.MaxHealth, m.hum.Health = m.def.hp, m.def.hp
			task.delay(0.6, function()
				if who.reign and m.model.Parent then
					m.model:SetAttribute("Reign", who.reign)
					L.fx("reign", { id = who.reign, ev = "rival", model = m.model })
				end
			end)
			return m
		end }
	end
	function CT.boss(inst: any)
		if inst.storyDef and inst.storyDef.keeper and inst.boss and not inst.boss.mid then
			inst.boss.phases = #inst.storyDef.keeper
			keeperPhase(inst, 1)
		end
	end
	local function stepKeeper(inst: any, room: any, now: number)
		local boss = inst.boss
		local def = inst.storyDef
		if not def.keeper then
			return -- (one that runs itself: server/HunterLive/Measure)
		end
		if not boss or H.hpOf(boss.m) <= 0 then
			-- (its other half goes with it)
			if room.hand and H.hpOf(room.hand) > 0 then
				room.hand.hum.Health = 0
			end
			return
		end
		if (boss.phase or 1) ~= boss.trialPhase then
			keeperPhase(inst, boss.phase or 1)
			if room.hand and H.hpOf(room.hand) > 0 then
				room.hand.hum.Health = 0
			end
		end
		local p = def.keeper[math.clamp(boss.trialPhase, 1, #def.keeper)]
		if boss.m.trialRule == "seal" then
			boss.m.trialSpot = halls.lit(inst, room, now)
		elseif boss.m.trialSpot then
			boss.m.trialSpot = nil
			halls.dark(room)
		end
		if p.rule == "mix" and now - boss.trialAt > (p.every or 12) then
			boss.trialAt = now
			boss.trialTurn += 1
			boss.m.trialRule, boss.m.trialOpen = ruleOf(p, boss.trialTurn), 0
			say(inst, ASK[boss.m.trialRule] .. ".")
			H.tell(inst)
		elseif p.rule == "hand" and (boss.m.inertUntil or 0) <= now then
			if room.hand and H.hpOf(room.hand) <= 0 and not room.handDown then
				room.handDown = now
				boss.m.trialOpen = now + HAND_DOWN
				boss.m.exposeMult, boss.m.exposedUntil = 1, now + HAND_DOWN
				say(inst, (p.handName or "The Right Hand") .. " is down. Now, before it gets up!")
			elseif not room.hand or (room.handDown and now - room.handDown > HAND_DOWN) then
				room.handDown = nil
				room.hand = send(inst, room, p, room.index + math.floor(now) % 5, 2.2, p.hand or "minotaur_champion")
			end
		end
	end

	-- where everybody stands, and since when
	local function playersAt(inst: any): { any }
		local out = {}
		for _, player in H.standing(inst) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local w = L.walking[player]
				table.insert(out, { player = player, at = root.Position, dashing = w ~= nil and (w.dodgeUntil or 0) > os.clock() })
			end
		end
		return out
	end
	halls = require(script.Parent:WaitForChild("TrialHalls")).install({ say = say, hpOf = H.hpOf, npcs = H.npcs, playersAt = playersAt })
	CT.beds, CT.halls = halls.beds, halls
	function CT.step(inst: any, room: any, now: number, dt: number, left: number): boolean
		local def = inst.storyDef
		CT.watch(inst, now)
		if room.kind == "boss" then
			stepKeeper(inst, room, now)
			-- (one with a film for its end is over when the film is: server/HunterLive/Beneath)
			return left == 0 and not (def.filmEnd and room.endUntil and now < room.endUntil)
		end
		local stage = def.stages[room.index]
		local T = room.trial
		local done = false
		if stage.goal == "duel" then
			if left == 0 then
				if T.turn >= #stage.foes then
					done = true
				elseif not T.nextAt then
					T.nextAt = now + 1.6
				elseif now >= T.nextAt then
					T.nextAt = nil
					duel(inst, room, stage)
				end
			elseif T.at == "turn" then
				-- (one is open, then the other)
				local up = {}
				for _, m in T.foes do
					if H.hpOf(m) > 0 then
						table.insert(up, m)
					end
				end
				if now >= (T.swapAt or 0) or not T.open or H.hpOf(T.open) <= 0 then
					T.swapAt = now + 6
					T.k = (T.k or 0) + 1
					T.open = up[(T.k - 1) % math.max(1, #up) + 1]
					for _, m in up do
						local on = m == T.open or #up == 1
						m.trialOpen = if on then now + 6.3 else 0
						if on then
							m.exposeMult, m.exposedUntil = 1, now + 6
						else
							m.exposedUntil = 0
						end
					end
				end
			end
		else
			-- (they keep coming: `alive` at a time)
			for _, m in room.monsters do
				if stage.goal == "chain" and m.fallen and not m.trialCounted then
					m.trialCounted = true
					do
						T.kills = if T.kills > 0 and now - T.lastKill > stage.gap then 1 else T.kills + 1
						T.lastKill = now
					end
				end
			end
			if stage.goal == "chain" then
				if T.kills > 0 and now - T.lastKill > stage.gap then
					T.kills = 0
					say(inst, "Too slow. From one again.")
				end
				done = T.kills >= stage.count
			elseif halls[stage.goal] then
				done = halls[stage.goal].step(inst, room, stage, T, now, dt, left)
			else
				local c, inside = room.layout.center, false
				for _, player in H.standing(inst) do
					local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					if root and Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude <= stage.radius then
						inside = true
					end
				end
				T.inside = inside
				T.t = math.max(0, T.t + (if inside then dt else -dt * 1.5))
				done = T.t >= stage.time
			end
			if not done and stage.alive and not def.measure and left < stage.alive + (T.called or 0) + (T.players - 1) * 2 and now >= T.sentAt then
				T.sentAt = now + 0.9
				T.sent += 1
				local m = send(inst, room, stage, T.sent, stage.hp, nil)
				if m then
					m.summoned, m.endless = true, true -- (nothing to collect from them: they never stop)
				end
			end
		end
		if done then
			for _, m in room.monsters do
				if H.hpOf(m) > 0 then
					m.summoned = true
					m.hum.Health = 0
				end
			end
		end
		local line = CT.objective(inst, room)
		if line ~= T.said then
			T.said = line
			H.tell(inst)
		end
		return done
	end
	function CT.objective(inst: any, room: any): string?
		local def = inst.storyDef
		if not def or not room or room.state ~= "active" then
			return nil
		end
		if room.kind == "boss" then
			if def.own then
				return measure and measure.line(inst)
			end
			local m = inst.boss and inst.boss.m
			return m and m.trialRule and (def.bossName .. ": " .. string.lower(string.sub(ASK[m.trialRule], 1, 1)) .. string.sub(ASK[m.trialRule], 2)) or nil
		end
		local stage, T = def.stages[room.index], room.trial
		if not T then
			return nil
		end
		if stage.goal == "duel" then
			return (if #stage.foes > 1 then string.format("Duel %d of %d. ", T.turn, #stage.foes) else "") .. (T.at and ASK[T.at] or "")
		elseif stage.goal == "hold" then
			return string.format("Hold the ring: %d of %d seconds%s", math.floor(T.t), stage.time, if T.inside then "" else ". Get back in!")
		elseif stage.goal == "chain" then
			return string.format("%d of %d in a row, %d seconds apart", T.kills, stage.count, stage.gap)
		elseif halls[stage.goal] then
			return halls[stage.goal].line(stage, T)
		end
		return "Clear the hall"
	end

	-- ── kept, lost, won ──
	function CT.cleared(inst: any, room: any)
		local def, life = inst.storyDef, inst.trialLife
		if def and life and life.flags and room.kind ~= "boss" and not def.once then
			local k = keyOf(def.class, def.trial.tier)
			life.flags[k] = math.max(tonumber(life.flags[k]) or 0, room.index)
		end
	end
	function CT.fell(inst: any, player: any)
		local def = inst.storyDef
		local room = inst.rooms[inst.at]
		if not def or not room then
			return
		end
		local tip, where
		if room.kind == "boss" and inst.boss and def.own then
			local tips = Arc.actOf(def).BOSS_TIPS
			tip, where = tips[math.clamp(inst.boss.phase or 1, 1, #tips)], def.bossName
		elseif room.kind == "boss" and inst.boss then
			local k = math.clamp(inst.boss.trialPhase or 1, 1, #def.keeper)
			tip, where = def.keeper[k].tip, def.bossName
		else
			local s = def.stages[room.index]
			tip, where = s.tip, s.name
		end
		inst.felledBy = where
		L.event:FireClient(player, { fx = "story", who = if def.trial.exam then "Proctor Ha" else "Warden Seo", line = string.format("%s stopped you. %s", where, tip), tone = "danger" })
	end
	-- the crown: the scene's data (client/Cinematics "crowning"), then the kit in hand
	function CT.over(inst: any, outcome: string)
		local def, life = inst.storyDef, inst.trialLife
		if not def or not life then
			return
		end
		inst.trialTook = os.clock() - (inst.trialFrom or os.clock())
		if outcome ~= "won" or def.once then
			return
		end
		life.flags[keyOf(def.class, def.trial.tier)] = nil
		local now = os.clock()
		local long = CROWN[math.clamp(def.trial.tier, 1, 3)]
		inst.freeFrom = now + long + 1
		inst.freeUntil = inst.freeFrom + FREE
		inst.closeAt = math.max(inst.closeAt or 0, inst.freeUntil + 20)
		inst.freeSent = 0
		for _, player in H.standing(inst) do
			local w = L.walking[player]
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, inst.freeUntil + 1)
			end
		end
	end
	function CT.stepFree(inst: any, now: number)
		if not inst.freeUntil or now < inst.freeFrom then
			return
		end
		local room = inst.rooms[#inst.rooms]
		local left = 0
		for _, m in table.clone(room.monsters) do
			if H.hpOf(m) > 0 then
				left += 1
			elseif not m.fallen then
				m.fallen = true
				local r = m.model.PrimaryPart
				if r then
					L.fx("kill", { at = { r.Position.X, r.Position.Y, r.Position.Z }, rank = m.rank, kind = m.kind })
				end
				task.delay(0.8, function()
					pcall(H.removeMonster, m)
				end)
			end
		end
		local anyone = #H.standing(inst) > 0
		if now >= inst.freeUntil or not anyone then
			inst.freeUntil = nil
			for _, m in room.monsters do
				if H.hpOf(m) > 0 then
					pcall(H.removeMonster, m)
					m.gone = true
				end
			end
			if anyone then
				say(inst, "That's what you are now. The way out is open.")
			end
			return
		end
		if inst.freeSent == 0 then
			say(inst, "Nothing in here can hurt you now. Try what you've become.")
		end
		if left < 6 and inst.freeSent < 24 then
			inst.freeSent += 1
			local m = send(inst, room, nil, inst.freeSent, 0.7, nil)
			if m then
				m.summoned, m.endless = true, true
			end
		end
	end
	-- (the Measure's acts: their halls, and their bosses that run themselves)
	do
		local ok, made = pcall(function()
			return require(script.Parent:WaitForChild("Measure")).install({ say = say, hpOf = H.hpOf, npcs = H.npcs, playersAt = playersAt, send = send, H = H, L = L, Arc = Arc, D = function(): any
				return H.D
			end })
		end)
		if ok then
			measure = made
			CT.measure = made
			for id, hall in made.halls do
				halls[id] = hall
			end
		else
			warn("[ClassTrial] the Measure's halls: " .. tostring(made))
		end
	end
	return CT
end

-- ── tries: three a year, said before you go in ──
function ClassTrial.left(flags: any, age: number): number
	return if flags.up_try_age == age then math.max(0, TRIES - (tonumber(flags.up_tries) or 0)) else TRIES
end

return ClassTrial
