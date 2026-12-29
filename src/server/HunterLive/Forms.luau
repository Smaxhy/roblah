--[[
	THE FORM ON THE SERVER (Hunter/Forms says what it is): who may take it, the gauge that fills while
	they fight well, the moment it comes over them, what it changes while it lasts, and its end.
	server/HunterLive/Reigns installs it, on the same hooks (Plays' onHurt and step, Traits' cost).

		F.press(player, session) -> { ok, toast?, error? }   Z: take it, or end it in one blow (hwForm)
		F.of(session) -> { tier, untilT, ... }?              the form they are in now
		F.stop(player, session, why)                         over: the body, the bar and the cooldown back
		F.gauge(session, n?) -> number                       how full it is (set it: tests, the mod menu)

	On the character while it lasts: UpForm (0..3), FormUntil (server time). Always, for one who can take
	it: FormTier (0..3), FormGauge (0..100). Everyone is told { fx = "reign", ev = "form", how, ... } and
	client/FormFx draws it. Nothing here has a multiplier of its own: the power goes through
	Hunter/Scaling's MOMENT, the blows through the same hurt and ceiling as every other.
]]
local Forms = {}

function Forms.install(PW: any, H: any, L: any, T: any, R: any): any
	local P = H.plays or PW.plays
	local hunter = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter")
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
	-- the tier they can take: 1..3 with a class upgrade, 0 without one, nil: not S-rank yet
	function F.tierOf(session: any): number?
		local U = up()
		if not U then
			return nil
		end
		if not U.awake(session) then
			return nil -- (S-rank and up: a B- or an A-rank who holds an upgrade has its moves, not a form)
		end
		return U.tierOf(session)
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
		local cool = H.cools[player]
		if cool and on.ult then
			-- (what they came in with is as ready as it would have been)
			for slot in on.moves do
				cool[slot] = on.cool[slot] or 0
			end
		end
		F.aims[player] = nil
		if not player.Parent then
			return
		end
		local U = up()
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
		local tier = F.tierOf(session)
		if not tier then
			return { ok = false, error = "Your form wakes at S-rank." }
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
		local U = up()
		local def = Data.TIERS[tier]
		local sub = (U.crowns and U.crowns.path(session)) or U.subOf(session)
		local r = sub and R.Reign.byId[sub]
		local class = classOf(session)
		local look = sub and U.look(sub)
		local w = H.walking[player]
		local cool = H.cools[player] or {}
		H.cools[player] = cool
		local on: any = {
			tier = tier, at = now, time = def.time, untilT = now + def.time + Data.COMING.burst, class = class, ch = ch, room = w.dungeon,
			reign = r and r.id, element = (look and look.element) or ch:GetAttribute("Element") or "physical",
			ult = Data.ultOf(class, r and r.id, tier), cool = table.clone(cool),
		}
		on.moves = Data.movesOf(class, r and r.id, tier)
		on.duel, on.took = duel ~= nil, 0
		s.on, s.gauge = on, 0
		w.invulnUntil = math.max(w.invulnUntil or 0, now + (if on.duel then Data.DUEL.safe else Data.COMING.safe))
		ch:SetAttribute("UpForm", tier)
		ch:SetAttribute("FormGauge", 0)
		ch:SetAttribute("FormUntil", workspace:GetServerTimeNow() + def.time + Data.COMING.burst)
		local mana = H.mana(player)
		if mana then
			mana.cur = math.min(mana.max, mana.cur + mana.max * def.mp)
			H.showMana(player)
		end
		if on.ult then
			-- (another ultimate on G, and the other keys that change: ready)
			for slot in on.moves do
				cool[slot] = now + Data.COMING.burst
			end
			pcall(U.refresh, player, session)
			for slot, id in on.moves do
				H.tell(player, { cooldown = { slot = slot, left = Data.COMING.burst, id = id } })
			end
		end
		tell(player, "go", { at = T.v3t(root.Position), floor = T.floor(root, h), tier = tier, class = class, element = on.element, id2 = on.reign, time = def.time, burst = Data.COMING.burst, line = (Data.RULE[class or ""] or {}).line, radius = Data.COMING.reach[tier] })
		task.delay(Data.COMING.burst, function()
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
			sooner = 1 - (1 - (sooner or 0)) * (1 - Data.TIERS[on.tier].cool)
			if ab.inForm and slot == "G" then
				cost = (cost or 0) * Data.ULT_COST
			else
				cost = (cost or 0) * (Data.TIERS[on.tier].cost or 1)
			end
		end
		return cost, more, sooner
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
			end
		elseif now >= (s.moveAt or 0) then
			s.moveAt = now + 0.5
			fill(session, Data.FILL.move)
		end
		if m.hum.Health <= 0 and not m.rival and s.fell ~= m then
			s.fell = m
			fill(session, if m.boss or m.mid or m.elite then Data.FILL.big else Data.FILL.kill)
		end
	end
	local step = P.step
	local nextT = 0
	function P.step(now: number)
		step(now)
		-- (their class's own rule: a swing and a dash are answered at once)
		for player, w in H.walking do
			local s = states[L.sessions[player]]
			if s and s.on then
				Rules.step(player, s.on, w, now)
			end
		end
		if now < nextT then
			return
		end
		nextT = now + 0.2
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
				end
				-- (into the ring: whatever you bring, it starts at most this full)
				local duel = duelOf(player) ~= nil
				if duel and not s.duel then
					s.gauge = math.min(s.gauge, Data.DUEL.start)
				end
				s.duel = duel
				local on = s.on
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
					local t = F.tierOf(session)
					if ch:GetAttribute("FormTier") ~= t then
						ch:SetAttribute("FormTier", t)
					end
					-- (they have just grown into one, or into a greater one: it is full, and it shows once the
					-- rank's own moment is over)
					local was = s.known
					s.known = t or -1
					if was and s.known > was then
						s.gauge, s.wokeT = 100, now + Data.WOKE
					end
					if s.wokeT and now >= s.wokeT and not s.on and t and not duel then
						s.wokeT = nil
						local _, h, root = place(player)
						if h then
							tell(player, "woke", { at = T.v3t(root.Position), floor = T.floor(root, h), tier = t, class = classOf(session), id2 = ch:GetAttribute("Reign") })
							if L.notice then
								L.notice(player, {
									key = "form", level = "important", tone = "good", title = if t == 0 then "S-rank: your form is awake" else "Your form has grown",
									text = string.format("The round slot beside your ultimate takes it, for %d seconds. Nothing can hurt you while it comes. Fight well to fill it again.", Data.TIERS[t].time),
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
					local crown = t == 3 and sub and U.look(sub) and U.look(sub).monarch
					local title = crown and crown.title or nil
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
	up()
	return F
end

return Forms
