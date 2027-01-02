--[[
	THE FORM ON THE SERVER (Hunter/Forms says what it is): who may take it, the gauge that fills while
	they fight well, the moment it comes over them, what it changes while it lasts, and its end.
	server/HunterLive/Reigns installs it, on the same hooks (Plays' onHurt and step, Traits' cost).

		F.press(player, session) -> { ok, toast?, error? }   Z: take it, or end it in one blow (hwForm)
		F.of(session) -> { tier, untilT, ... }?              the form they are in now
		F.stop(player, session, why)                         over: the body, the bar and the cooldown back
		F.gauge(session, n?) -> number                       how full it is (set it: tests, the mod menu)
		F.wake(session) / F.sleep(session)                   its quest done, or to do again (tests, the mod menu)
		F.arch                                               the fourth tier, the Arch Monarch: HunterLive/Arch

	On the character while it lasts: UpForm (0..3), FormUntil (server time). Always, for one who can take
	it: FormTier (0..3), FormGauge (0..100), and while it still sleeps FormQuest ("1/3|4/8|what it asks"). Everyone is told { fx = "reign", ev = "form", how, ... } and
	client/FormFx draws it. Nothing here has a multiplier of its own: the power goes through
	Hunter/Scaling's MOMENT, the blows through the same hurt and ceiling as every other.
]]
local Forms = {}

function Forms.install(PW: any, H: any, L: any, T: any, R: any): any
	local P = H.plays or PW.plays
	local hunter = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Data = require(hunter:WaitForChild("Forms")) :: any
	local Abilities = require(hunter:WaitForChild("Abilities")) :: any
	local F: any = { Data = Data }
	local states: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- [session]
	F.aims = {} :: { [any]: any }

	local function stateOf(session: any): any
		local s = states[session]
		if not s then
			s = { gauge = 100, nextT = 0 } -- (the first one is there to be tried)
			states[session] = s
		end
		return s
	end
	local function up(): any
		local U = L.up()
		if U then
			U.forms = F -- (server/HunterLive/Upgrades asks it for the power, the bar and Z)
		end
		return U
	end
	-- the tier they are of: 1..3 with a class upgrade, 0 without one, nil: not S-rank yet
	function F.rankOf(session: any): number?
		local U = up()
		if not U then
			return nil
		end
		if not U.awake(session) then
			return nil -- (S-rank and up: a B- or an A-rank who holds an upgrade has its moves, not a form)
		end
		local t = U.tierOf(session)
		return if t >= 3 and F.arch and F.arch.awake(session) then 4 else t -- (4: server/HunterLive/Arch)
	end
	-- the tier they can take: the same, once their form is awake
	local function asleep(session: any): any
		local life = L.lifeOf(session)
		return life and Data.quest(life, nil)
	end
	function F.tierOf(session: any): number?
		return if asleep(session) then nil else F.rankOf(session)
	end
	function F.of(session: any): any
		local s = states[session]
		return s and s.on
	end
	function F.gauge(session: any, n: number?): number
		local s = stateOf(session)
		if n then
			s.gauge = math.clamp(n, 0, 100)
		end
		return s.gauge
	end
	local function fill(session: any, n: number)
		local s = stateOf(session)
		if not s.on then
			s.gauge = math.min(100, s.gauge + n)
		end
	end
	local function tell(player: any, how: string, d: any)
		d.ev, d.how, d.player = "form", how, player.UserId
		H.fx("reign", d)
	end
	local function classOf(session: any): string?
		local U = up()
		return U and U.classKeyOf(session)
	end

	-- ══ THE QUEST THAT WAKES IT (Hunter/Forms.QUEST) ══
	function F.wake(session: any)
		local life = L.lifeOf(session)
		if life then
			life.hlForm = { open = true }
			stateOf(session).nextT = 0
		end
	end
	function F.sleep(session: any)
		local life = L.lifeOf(session)
		if life then
			life.hlForm = { at = 1, k = 0 }
			local s = stateOf(session)
			s.known, s.nextT, s.askT = -1, 0, nil
		end
	end
	-- they did it once more: `key` is what it was, `m` the boss it was done to
	local function did(player: any, session: any, key: string, m: any?)
		local s = stateOf(session)
		if not s.sleeps or s.duel then
			return
		end
		local life = L.lifeOf(session)
		local class = classOf(session)
		local now = Data.quest(life, class)
		if not now or now.key ~= key then
			return
		end
		local q = { at = now.at, k = now.k + 1, class = class } :: any
		life.hlForm = q
		s.nextT = 0
		if q.k < now.n then
			return
		end
		q.at, q.k = now.at + 1, 0
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local nextOne = Data.step(q.at, class)
		if nextOne then
			if root then
				tell(player, "step", { at = T.v3t(root.Position), floor = T.floor(root, player.Character:FindFirstChildOfClass("Humanoid")), step = now.at, of = now.of, say = nextOne.say, n = nextOne.n, tip = nextOne.tip, class = class })
			end
		else
			life.hlForm = { open = true }
			s.sleeps, s.quick = nil, m or true
		end
	end
	local function isFar(player: any, m: any): boolean
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local r = m.model and m.model.PrimaryPart
		if not root or not r then
			return false
		end
		return Vector3.new(root.Position.X - r.Position.X, 0, root.Position.Z - r.Position.Z).Magnitude >= Data.FAR + r.Size.X / 2
	end

	-- ══ THE RING (Hunter/Forms.DUEL): it may turn a duel, never decide it on its own ══
	local ring: any = nil
	local function duelOf(player: any): any
		local Ar = L.arena and L.arena()
		if Ar and Ar ~= ring then
			ring = Ar
			-- (all a form may take of the other Hunter's Health; past it, blows count for a little)
			function Ar.fair(attacker: any, dmg: number, max: number): number
				local on = F.of(L.sessions[attacker])
				if not on or not on.duel then
					return dmg
				end
				local free = math.max(0, Data.DUEL.most * max - on.took)
				dmg = math.min(dmg, free) + math.max(0, dmg - free) * Data.DUEL.past
				on.took += dmg
				return dmg
			end
		end
		return Ar and Ar.of(player)
	end
	function F.power(on: any): number
		local p = Data.powerOf(on.tier, on.class)
		return if on.duel then 1 + (p - 1) * Data.DUEL.power else p
	end

	-- (where they aim, if they said so just now)
	function P.aimedAt(player: any): any
		local a = F.aims[player]
		return if a and os.clock() - a.t < 0.6 and type(a.aim) == "table" and type(a.aim[1]) == "number" and type(a.aim[3]) == "number" then a.aim else nil
	end
	local Rules = (require(script.Parent:WaitForChild("FormRules")) :: any).install(P, H, L, T, Data)

	-- ══ over ══
	function F.stop(player: any, session: any, why: string?)
		local s = states[session]
		local on = s and s.on
		if not on then
			return
		end
		s.on, on.over = nil, true
		local now = os.clock()
		if why == "left" then
			-- (a room left in the middle of it: what was left of it stays in the gauge)
			s.gauge = math.floor(100 * math.clamp((on.untilT - now) / on.time, 0, 0.8))
		end
		local ch = player.Character
		if ch then
			ch:SetAttribute("UpForm", nil)
			ch:SetAttribute("FormUntil", nil)
		end
		if on.lit then
			F.arch.stop(on)
		end
		local cool = H.cools[player]
		if cool and on.ult then
			-- (what they came in with is as ready as it would have been)
			for slot in on.moves do
				-- (an ultimate cast in the mode rests its whole time: two in a row by letting the mode end isn't one)
				if slot == "G" and (cool.G or 0) > now then
					on.cool.G = math.max(on.cool.G or 0, cool.G)
				end
				cool[slot] = on.cool[slot] or 0
			end
		end
		F.aims[player] = nil
		if not player.Parent then
			return
		end
		local U = up()
		if U and on.lit then
			pcall(U.move_attrs, player, session) -- (who can't fly without the wings comes down)
		end
		if U and next(on.moves) then
			pcall(U.refresh, player, session)
			for slot in on.moves do
				H.tell(player, { cooldown = { slot = slot, left = math.max(0, (on.cool[slot] or 0) - now) } })
			end
		end
		tell(player, "end", { why = why })
	end

	-- ══ Z ══
	local function place(player: any): (any, any, any)
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not ch or not h or not root or h.Health <= 0 or not H.walking[player] or not ch:GetAttribute("HunterLive") then
			return nil, nil, nil
		end
		return ch, h, root
	end
	-- a blow all round, as every blow is dealt: `worth` of plain blows
	local function around(player: any, life: any, at: Vector3, radius: number, amount: number, element: string?, throw: any?)
		for _, m in H.monstersIn(at, radius) do
			if m.hum.Health > 0 then
				H.hurt(m, amount, life, nil, true, element)
				if throw and P.small(m) and m.hum.Health > 0 then
					H.push(m, at, throw)
					H.stun(m, Data.COMING.stun)
				end
			end
		end
	end
	local function finish(player: any, session: any, on: any): any
		local ch, h, root = place(player)
		if not ch then
			return { ok = false }
		end
		on.ending = true
		local life = L.lifeOf(session)
		local fin = Data.FINISH
		local left = math.clamp((on.untilT - os.clock()) / on.time, 0, 1)
		local w = H.walking[player]
		if not on.duel then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + fin.at + 0.5)
		end
		local reach = fin.reach[on.tier]
		tell(player, "finish", { at = T.v3t(root.Position), floor = T.floor(root, h), radius = reach, left = left, tier = on.tier, class = on.class, element = on.element, id2 = on.reign, time = fin.at })
		task.delay(fin.at, function()
			if F.of(session) ~= on then
				return
			end
			local _, h2, root2 = place(player)
			if h2 then
				local ab = Abilities.byId[on.ult or Data.CLASS[on.class or "fighter"].ult]
				local worth = (ab and ab.mult or 10) * fin.worth * (fin.least + (1 - fin.least) * left) * (if on.tier == 0 then 0.4 else 1) * (if on.duel then Data.DUEL.finish else 1)
				H.as(player, around, player, life, root2.Position, reach, H.unit(life) * worth, on.element, { knock = Data.COMING.knock, launch = true })
			end
			F.stop(player, session, "spent")
		end)
		return { ok = true }
	end
	function F.press(player: any, session: any): any
		if not F.rankOf(session) then
			return { ok = false, error = "Your form wakes at S-rank." }
		end
		local tier = F.tierOf(session)
		if not tier then
			local q = Data.quest(L.lifeOf(session), classOf(session))
			return { ok = false, asleep = true, error = string.format("Your form is asleep. To wake it: %s%s. %s", string.lower(string.sub(q.say, 1, 1)) .. string.sub(q.say, 2), if q.n > 1 then string.format(" (%d of %d)", q.k, q.n) else "", q.tip) }
		end
		local ch, h, root = place(player)
		if not ch then
			return { ok = false, error = "Use it in the city or a Gate." }
		end
		local s, now = stateOf(session), os.clock()
		if s.on then
			if s.on.ending or now - s.on.at < Data.FINISH.after then
				return { ok = true }
			end
			return finish(player, session, s.on)
		end
		if s.gauge < 100 then
			return { ok = false, error = string.format("Your form is %d%% full. Finish strings, use moves and dodge at the last moment.", math.floor(s.gauge)) }
		end
		local duel = duelOf(player)
		if duel and duel.state ~= "fight" then
			return { ok = false, error = "Wait for the count." }
		end
		-- (the very first time, and nobody near: it plays as a film, and they press for the form itself when it ends)
		if tier == 4 and not duel and F.arch.film(player, session) then
			return { ok = true, film = "sixwings" }
		end
		local U = up()
		local def, burst = Data.TIERS[tier], Data.burstOf(tier)
		local sub = (U.crowns and U.crowns.path(session)) or U.subOf(session)
		local r = sub and R.Reign.byId[sub]
		local class = classOf(session)
		local look = sub and U.look(sub)
		local w = H.walking[player]
		local cool = H.cools[player] or {}
		H.cools[player] = cool
		local on: any = {
			tier = tier, at = now, time = def.time, untilT = now + def.time + burst, class = class, ch = ch, room = w.dungeon,
			reign = r and r.id, element = (look and look.element) or ch:GetAttribute("Element") or "physical",
			ult = Data.ultOf(class, r and r.id, tier), cool = table.clone(cool),
		}
		on.moves = Data.movesOf(class, r and r.id, tier)
		on.duel, on.took = duel ~= nil, 0
		s.on, s.gauge = on, 0
		w.invulnUntil = math.max(w.invulnUntil or 0, now + (if on.duel then Data.DUEL.safe elseif tier == 4 then Data.ARCH.SAFE else Data.COMING.safe))
		ch:SetAttribute("UpForm", tier)
		ch:SetAttribute("FormGauge", 0)
		ch:SetAttribute("FormUntil", workspace:GetServerTimeNow() + def.time + burst)
		if tier == 4 then
			F.arch.begin(player, session, on)
			pcall(U.move_attrs, player, session) -- (the wings carry them from now on, not from the next look)
		end
		local mana = H.mana(player)
		if mana then
			mana.cur = math.min(mana.max, mana.cur + mana.max * def.mp)
			H.showMana(player)
		end
		if on.ult then
			-- (another ultimate on G, and the other keys that change: ready)
			for slot in on.moves do
				cool[slot] = now + burst
			end
			pcall(U.refresh, player, session)
			for slot, id in on.moves do
				H.tell(player, { cooldown = { slot = slot, left = burst, id = id } })
			end
		end
		tell(player, "go", { at = T.v3t(root.Position), floor = T.floor(root, h), tier = tier, class = class, element = on.element, id2 = on.reign, time = def.time, burst = burst, line = (Data.RULE[class or ""] or {}).line, radius = Data.COMING.reach[tier] })
		task.delay(burst, function()
			local _, h2, root2 = place(player)
			if h2 and F.of(session) == on and player.Character == ch and not on.duel then
				local life = L.lifeOf(session)
				H.as(player, around, player, life, root2.Position, Data.COMING.reach[tier], H.unit(life) * (1 + tier * 0.5), on.element, { knock = Data.COMING.knock, launch = true })
			end
		end)
		local ab = on.ult and Abilities.byId[on.ult]
		return { ok = true, time = def.time, toast = if ab then string.format("%s. Your ultimate is now %s.", def.word, ab.name) else def.word }
	end

	-- ══ the hooks ══
	-- (moves come back sooner while it lasts, and its own ultimate asks for less)
	local cost0 = PW.traits.cost
	function PW.traits.cost(player: any, life: any, ab: any, slot: string): (number, number, number)
		local cost, more, sooner = cost0(player, life, ab, slot)
		local on = F.of(L.sessions[player])
		if on then
			sooner = 1 - (1 - (sooner or 0)) * (1 - Data.coolOf(on.tier, on.class))
			if ab.inForm and slot == "G" then
				cost = (cost or 0) * Data.ULT_COST
			else
				cost = (cost or 0) * Data.costOf(on.tier, on.class)
			end
		end
		return cost, more, sooner
	end
	-- (a boss brought down in the crown's form lights a wing, whatever it was that finished it)
	local killed0 = PW.traits.killed
	function PW.traits.killed(player: any, life: any, m: any)
		local session = player and L.sessions[player]
		local s = session and states[session]
		if s and s.on and s.on.tier == 3 and not s.on.duel and not m.rival and F.arch.felled(player, session, m) then
			F.stop(player, session, "grown") -- (the sixth wing: the crown's form gives way to what it became)
			s.quick, s.nextT = true, 0
		end
		return killed0(player, life, m)
	end
	local steer0 = P.steer
	function P.steer(player: any, aim: any)
		F.aims[player] = { aim = aim, t = os.clock() }
		return steer0(player, aim)
	end
	local onHurt = P.onHurt
	function P.onHurt(player: any, m: any, amount: number, basic: boolean)
		onHurt(player, m, amount, basic)
		local session = L.sessions[player]
		local s = session and states[session]
		local w = H.walking[player]
		if not s or not w or amount <= 0 then
			return
		end
		local now = os.clock()
		if s.on and not m.leaveBe then
			Rules.landed(player, s.on, m, amount, basic, now)
		end
		if basic then
			if w.blowId ~= s.blow then
				s.blow = w.blowId
				fill(session, Data.FILL.blow + (if w.blowEnd then Data.FILL.ender else 0))
				if w.blowEnd and s.on and s.on.lit then
					F.arch.volley(player, session, s.on)
				end
				if s.sleeps then
					if w.blowEnd then
						did(player, session, "string")
					end
					if string.sub(tostring(player.Character and player.Character:GetAttribute("String") or ""), 1, 1) == "D" or now - (w.lastDash or -10) < 0.6 then
						did(player, session, "dash")
					end
					if isFar(player, m) then
						did(player, session, "far")
					end
				end
			end
		elseif now >= (s.moveAt or 0) then
			s.moveAt = now + 0.5
			fill(session, Data.FILL.move)
			if s.sleeps then
				did(player, session, "move")
				if isFar(player, m) then
					did(player, session, "far")
				end
			end
		end
		if s.sleeps and (m.boss or m.mid or m.worldBoss) and not m.rival and m.hum.Health <= (tonumber(m.hum.MaxHealth) or 0) * Data.HALF then
			did(player, session, "boss", m)
		end
		if m.hum.Health <= 0 and not m.rival and s.fell ~= m then
			s.fell = m
			fill(session, if m.boss or m.mid or m.elite then Data.FILL.big else Data.FILL.kill)
		end
	end
	local step = P.step
	local nextT, heldT = 0, 0
	function P.step(now: number)
		step(now)
		-- (their class's own rule: a swing and a dash are answered at once)
		for player, w in H.walking do
			local s = states[L.sessions[player]]
			if s and s.on then
				Rules.step(player, s.on, w, now)
				if s.on and s.on.lit then
					F.arch.step(player, L.sessions[player], s.on, w, now)
				end
			end
		end
		if now < nextT then
			return
		end
		nextT = now + 0.2
		local held = math.clamp(now - heldT, 0, 1)
		heldT = now
		for player, w in H.walking do
			local session = L.sessions[player]
			if not session then
				continue
			end
			local ok, err = pcall(function()
				local s = stateOf(session)
				local ch = player.Character
				-- (a dodge at the very last moment, or a blow turned: init's openCounter)
				if w.counterStr and w.counterStr ~= s.counter then
					s.counter = w.counterStr
					fill(session, Data.FILL.slip)
					did(player, session, "slip")
				end
				-- (a blow taken on the guard, and somebody healed: once each time)
				if w.turnedAt ~= s.turned then
					s.turned = w.turnedAt
					did(player, session, "guard")
				end
				if w.gaveAt ~= s.gave then
					if (w.gaveAt or 0) - (s.gave or -10) >= 0.5 then
						did(player, session, "mend")
					end
					s.gave = w.gaveAt
				end
				-- (into the ring: whatever you bring, it starts at most this full)
				local duel = duelOf(player) ~= nil
				if duel and not s.duel then
					s.gauge = math.min(s.gauge, Data.DUEL.start)
				end
				s.duel = duel
				local on = s.on
				if on and not on.duel and L.waits and L.waits(player) then
					-- (a film over the whole room, or a boss that is changing: nobody can use it meanwhile, so none of it goes)
					on.untilT += held
					if ch then
						ch:SetAttribute("FormUntil", workspace:GetServerTimeNow() + on.untilT - now)
					end
				end
				if on then
					local h = ch and ch:FindFirstChildOfClass("Humanoid")
					if ch ~= on.ch or not h or h.Health <= 0 then
						F.stop(player, session, "fell")
					elseif w.dungeon ~= on.room then
						F.stop(player, session, "left")
					elseif classOf(session) ~= on.class or F.tierOf(session) ~= on.tier then
						F.stop(player, session, "changed")
					elseif now >= on.untilT and not on.ending then
						F.stop(player, session, "over")
					end
				end
				if ch and now >= s.nextT then
					s.nextT = now + 1
					local of = F.rankOf(session)
					if ch:GetAttribute("FormTier") ~= of then
						ch:SetAttribute("FormTier", of)
					end
					-- (S-rank, and it still sleeps: what wakes it, said once in words, and beside its slot until it's done)
					local q = of and Data.quest(L.lifeOf(session), classOf(session))
					local t = if q then nil else of
					s.sleeps = q ~= nil
					if not of then
						s.asked, s.askT = nil, nil -- (another life: it's told again when they get there)
					end
					local ask = if q then string.format("%d/%d|%d/%d|%s", q.at, q.of, q.k, q.n, q.say) else nil
					if ch:GetAttribute("FormQuest") ~= ask then
						ch:SetAttribute("FormQuest", ask)
					end
					if q and not s.asked then
						s.askT = s.askT or now + Data.WOKE
						if now >= s.askT and not duel then
							s.asked = true
							if L.notice then
								L.notice(player, {
									key = "form", level = "important", tone = "good", title = if q.at == 1 and q.k == 0 then "S-rank: a form sleeps in you" else "Your form still sleeps",
									text = string.format("Three small things in a fight wake it. %s: %s%s. The round slot beside your ultimate counts it.", if q.at == 1 then "First" elseif q.at == 2 then "Second" else "Last", string.lower(string.sub(q.say, 1, 1)) .. string.sub(q.say, 2), if q.n > 1 then string.format(", %d times", q.n) else ""),
								})
							end
						end
					end
					-- (they have just grown into one, or into a greater one: it is full, and it shows once the
					-- rank's own moment is over)
					local was = s.known
					s.known = t or -1
					if was and s.known > was then
						s.gauge, s.wokeT = 100, now + (if s.quick then 0.3 else Data.WOKE)
						s.nextT = if s.quick then s.wokeT else s.nextT
					end
					-- (woken by a boss at half: its own change comes first, on camera, and then this)
					local busy = type(s.quick) == "table" and (s.quick.inertUntil or 0) > now and now < (s.wokeT or 0) + 9
					if s.wokeT and now >= s.wokeT and not s.on and t and not duel and not busy then
						local quest = s.quick ~= nil
						s.wokeT, s.quick = nil, nil
						local _, h, root = place(player)
						if h then
							tell(player, "woke", { at = T.v3t(root.Position), floor = T.floor(root, h), tier = t, class = classOf(session), id2 = ch:GetAttribute("Reign"), quest = quest or nil })
							if L.notice then
								L.notice(player, {
									key = "form", level = "important", tone = "good", title = if t == 4 then "You are the Arch Monarch" elseif quest or t == 0 then "Your form is awake" else "Your form has grown",
									text = if t == 4 then "Six wings, one of every element. Q, E and R each hold two of them. Use all six and G becomes Six Living Lands. Take it in a quiet place the first time." else string.format("The round slot beside your ultimate takes it, for %d seconds. Nothing can hurt you while it comes. Fight well to fill it again.", Data.TIERS[t].time),
								})
							end
							local street = L.street and L.street()
							if street then
								street.woke(player)
							end
						end
					end
					-- (what the others read over them: the name's own letters, and a Monarch's title)
					local U = up()
					local sub = t and t >= 1 and ((U.crowns and U.crowns.path(session)) or U.subOf(session))
					local crown = t and t >= 3 and sub and U.look(sub) and U.look(sub).monarch
					local title = if t == 4 then Data.ARCH.TITLE else crown and crown.title or nil
					-- (a Leveler with a crown, at the end of everything: how many wings are lit. client/UI/FormSlot)
					local wings: number? = nil
					if t == 3 then
						local _, all = F.arch.ready(session)
						wings = if all then Data.ARCH.lit(L.lifeOf(session)) else nil
					end
					if ch:GetAttribute("ArchQuest") ~= wings then
						if wings and ch:GetAttribute("ArchQuest") == nil and wings < Data.ARCH.NEED.wings and L.notice then
							L.notice(player, { key = "form", level = "important", tone = "good", title = "Something stirs behind your crown",
								text = string.format("Bring down six bosses of A-rank or higher while your Monarch form is on. Each one lights a wing. %d of 6 are lit.", wings) })
						end
						ch:SetAttribute("ArchQuest", wings)
					end
					if ch:GetAttribute("CrownTitle") ~= title then
						ch:SetAttribute("CrownTitle", title)
					end
					local hum = ch:FindFirstChildOfClass("Humanoid")
					local mark = if t and t >= 1 then " [" .. Data.TIERS[t].mark .. "]" else nil
					if hum and mark and hum.DisplayName ~= player.DisplayName .. mark then
						hum.DisplayName = player.DisplayName .. mark
					end
				end
				local g = math.floor(s.gauge)
				if ch and ch:GetAttribute("FormGauge") ~= g and ch:GetAttribute("FormTier") then
					ch:SetAttribute("FormGauge", g)
				end
			end)
			if not ok then
				warn("[Forms] " .. tostring(err))
			end
		end
	end
	local clear = P.clear
	function P.clear(player: any)
		clear(player)
		local session = L.sessions[player]
		if session and F.of(session) then
			F.stop(player, session, "left")
		end
	end

	require(script.Parent:WaitForChild("Reigns"):WaitForChild("FormUlts")).install(P, H, T, R, F)
	F.traits, F.PW = PW.traits, PW
	F.arch = (require(script.Parent:WaitForChild("Arch")) :: any).install(P, H, L, T, F) -- (six wings: Hunter/ArchMonarch)
	up()
	return F
end

return Forms
