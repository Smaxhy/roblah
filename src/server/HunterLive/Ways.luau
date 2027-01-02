--[[
	EACH CLASS'S OWN WAY OF FIGHTING, AND THE MP THEY EARN (Hunter/ClassWays has the numbers and the
	words). It listens where the weapons' passives do (server/HunterLive/Traits: swing, landed, cost,
	cast, moved, killed, slipped, parried, dashed, struck, lethal, healed), by standing in front of
	them, so the fight itself asks one thing only. It never changes when a blow lands.

		local W = Ways.install(H, X)        H: PW.playHelpers; X: PW.traits (its functions are wrapped)
		W.pool(player, session, life, max, regen, faster) -> max, regen a second
		W.earn(player, key, x?, words?)     MP for something done well (ClassWays.EARN)
		W.blocked(victim, life, m, stopped) a blow stopped on a raised guard
		W.cover(victim, m, amount)          -> what is left of it, with a Tanker's guard beside them
		W.guardBroken(player, m)            whoever broke it
		W.saved(victim, h)                  -> true: a Healer near kept them standing

	Attributes for the HUD: WayName, WayStacks, WayMost, WayCount (goes up when something of the way
	went off); ManaLow (true under ClassWays.LOW). A gain is told as { mp = { n, why } }.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ways = {}

function Ways.install(H: any, X: any): any
	local C = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("ClassWays")) :: any
	local BossMind = require(script.Parent:WaitForChild("BossMind")) :: any
	local W: any = {}
	local states: any = setmetatable({}, { __mode = "k" })
	local weary: any = setmetatable({}, { __mode = "k" }) -- (by who was healed)
	local saves: any = setmetatable({}, { __mode = "k" })
	local ownSaves: any = setmetatable({}, { __mode = "k" })
	local base: any = table.clone(X)

	-- the way this Hunter has, its numbers, its step, its running state
	local function of(player: any, life: any): (string?, any, number, any)
		if not player or not life or H.walking[player] == nil then
			return nil, nil, 0, nil
		end
		local sh = H.sheetOf(life)
		local way = sh.class and C.of[sh.class]
		if not way then
			return nil, nil, 0, nil
		end
		local st = states[player]
		if not st or st.class ~= sh.class then
			st = { class = sh.class, n = 0 }
			states[player] = st
		end
		return sh.class, way.v, C.step(sh.rank), st
	end
	W.of = of
	-- (their class's own thing, done: a hall in the Gate may be waiting for it, HunterLive/DungeonMine)
	local function did(player: any, what: string, m: any)
		if H.did then
			pcall(H.did, player, what, m)
		end
	end
	local function rootOf(player: any): any
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		return if root and h and h.Health > 0 then root else nil, h
	end
	local function show(player: any, st: any, n: number, most: number, fired: boolean?, name: string?)
		local ch = player.Character
		if ch then
			ch:SetAttribute("WayName", name or C.of[st.class].name)
			ch:SetAttribute("WayStacks", n)
			ch:SetAttribute("WayMost", most)
			if fired then
				ch:SetAttribute("WayCount", (tonumber(ch:GetAttribute("WayCount")) or 0) + 1)
			end
		end
	end
	local function strike(life: any, m: any, blows: number, element: string?)
		if m and m.hum and m.hum.Health > 0 and not m.rival then
			-- (a plain blow is 1.3 of the unit on average: Hunter/Scaling)
			return H.hurt(m, H.unit(life) * 1.3 * blows, life, false, true, element)
		end
		return false
	end
	-- (what doing one's own way well gives back: ClassWays, keep)
	local function keep(player: any, share: number)
		local _, h = rootOf(player)
		if h and h.Health > 0 then
			h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * share)
		end
	end
	local function sooner(player: any, slot: string, seconds: number)
		local cool, now = H.cools[player], os.clock()
		local left = cool and (cool[slot] or 0) - now or 0
		if left > 0 then
			cool[slot] = now + math.max(0, left - seconds)
			H.tell(player, { cooldown = { slot = slot, left = math.max(0, left - seconds) } })
		end
	end
	local function near(at: Vector3, range: number, n: number, skip: any?): { any }
		local list = {}
		for _, m in H.monstersIn(at, range) do
			local mp = H.monsterPos(m)
			if m ~= skip and not m.rival and m.hum.Health > 0 and mp then
				table.insert(list, { m = m, d = (mp - at).Magnitude })
			end
		end
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		local out = {}
		for i = 1, math.min(n, #list) do
			out[i] = list[i].m
		end
		return out
	end

	-- THE GROUND A MAGE'S BIG SPELL STRUCK STAYS CHARGED (field...): in the spell's own element, for a few
	-- seconds; once a second everyone on it is hurt and slowed. Two of them at most, the oldest goes first.
	local grounds: any = setmetatable({}, { __mode = "k" })
	local function charge(player: any, life: any, v: any, m: any, ab: any)
		local at = H.monsterPos(m)
		if not at then
			return
		end
		local mine = grounds[player] or {}
		grounds[player] = mine
		while #mine >= v.fieldMost do
			table.remove(mine, 1).over = true
		end
		local g: any = { at = at, r = math.clamp(math.max(ab.radius or 0, ab.splash or 0), v.fieldR[1], v.fieldR[2]) }
		table.insert(mine, g)
		H.fx("proc", {
			kind = "ground", element = if ab.element ~= "none" then ab.element else nil, rank = H.sheetOf(life).rank, player = player.UserId,
			at = { at.X, at.Y, at.Z }, floor = m.model.PrimaryPart.Position.Y - (m.hum.HipHeight or 0) - m.model.PrimaryPart.Size.Y / 2, radius = g.r, hold = v.fieldFor,
		})
		local dungeon = (H.walking[player] or {}).dungeon
		for i = 1, v.fieldFor do
			task.delay(i - 0.5, function()
				local w = H.walking[player]
				if g.over or not w or w.dungeon ~= dungeon then
					return
				end
				for _, q in near(g.at, g.r, 14) do
					H.slow(q, v.fieldSlow, 1.2)
					strike(life, q, v.field, ab.element)
				end
			end)
		end
		task.delay(v.fieldFor, function()
			local k = table.find(mine, g)
			if k then
				table.remove(mine, k)
			end
		end)
	end

	-- ── MP ──
	function W.pool(player: any, max: number, perSecond: number, faster: number): number
		local st = H.walking[player]
		local calm = not st or os.clock() - (st.castAt or -100) > C.CAST_CALM
		return max * perSecond * (1 + math.max(-0.8, faster)) * (if calm then 1 else C.CAST_REGEN)
	end
	function W.earn(player: any, key: string, x: number?, share: number?)
		local mana = H.mana(player)
		if not mana or mana.cur >= mana.max then
			return
		end
		local low = (key == "ender" or key == "heavy") and mana.cur < mana.max * C.LOW
		-- (Intelligence: more of it from every hit, Hunter/Attributes)
		local n = mana.max * C.earned((share or C.EARN[key] or 0) * (x or 1), mana.faster or 0, low) * (1 + (mana.earn or 0))
		if n <= 0 then
			return
		end
		mana.cur = math.min(mana.max, mana.cur + n)
		H.showMana(player)
		if n >= mana.max * 0.015 then
			H.tell(player, { mp = { n = math.floor(n + 0.5), why = C.EARN_WORDS[key] or "", low = low or nil } })
		end
	end

	-- A FIGHTER'S FURY (fury...): each finished string, broken guard and blow taken is one more of it, and it
	-- is gone a few seconds after the last. -> how much of it there is now
	local function furyOf(st: any): number
		return if (st.furyUntil or 0) > os.clock() then st.fury or 0 else 0
	end
	local function showFury(player: any, st: any, v: any, fired: boolean?)
		if (st.followUntil or 0) <= os.clock() then -- (while a Follow Through is ready, that is what is said)
			show(player, st, furyOf(st), v.furyMost, fired, "Fury")
		end
	end
	local function rouse(player: any, st: any, v: any)
		local had = furyOf(st)
		st.fury, st.furyUntil = math.min(v.furyMost, had + 1), os.clock() + v.furyFor
		if had < v.furyMost and st.fury >= v.furyMost then
			local root = rootOf(player)
			if root then
				H.procFx("burst", "physical", 5, player, root.Position)
			end
		end
		showFury(player, st, v)
		local mine = st.furyUntil
		task.delay(v.furyFor + 0.05, function()
			if st.furyUntil == mine and states[player] == st then
				showFury(player, st, v)
			end
		end)
	end

	-- ── a blow ──
	function X.swing(player: any, life: any, o: any): any?
		local out = base.swing(player, life, o)
		local class, v, step, st = of(player, life)
		if class == "assassin" and (st.rushUntil or 0) > os.clock() then
			out = out or {}
			out.backCrit = v.crit
		end
		return out
	end
	function X.edge(player: any, life: any, m: any, dist: number?): number
		local n = base.edge(player, life, m, dist)
		if (m.spotUntil or 0) > os.clock() then
			n += C.of.ranger.v.open -- (a weak spot called out: for everyone)
		end
		return n
	end
	-- (what this very hit gets, asked once for it: o = { last, move, back, dist })
	function X.hitEdge(player: any, life: any, m: any, o: any): number
		local class, v, step, st = of(player, life)
		if not class or m.rival then
			return 0
		end
		local now = os.clock()
		if class == "fighter" then
			local more = furyOf(st) * v.fury
			if o.last and step >= 2 and (st.enderUntil or 0) > now then
				st.enderSpent = true
				more += v.ender
			end
			return more
		elseif class == "assassin" and o.move and o.back and step >= 3 and (st.rushUntil or 0) > now then
			return C.of.assassin.more.behindMove
		elseif class == "ranger" and (o.dist or 0) >= v.far then
			if (st.spotReady or 0) > now then
				st.spotReady, st.hits, st.on = 0, 0, m
				st.found = m
				return v.edge
			end
			st.hits = if st.on == m then (st.hits or 0) + 1 else 1
			st.on = m
			if st.hits >= v.every then
				st.hits = 0
				st.found = m
				return v.edge
			end
			show(player, st, st.hits, v.every)
		end
		return 0
	end
	local function spotFound(player: any, life: any, m: any, v: any, step: number, st: any, element: string?)
		if st.found ~= m then
			return
		end
		st.found = nil
		did(player, "spot", m)
		show(player, st, 0, v.every, true)
		W.earn(player, "way", 1, v.mp)
		keep(player, v.keep)
		local mp = H.monsterPos(m)
		if mp then
			H.procFx("burst", element, 3, player, mp)
		end
		if step >= 3 then
			m.spotUntil = os.clock() + v.openFor
		end
		if step >= 4 and mp then
			local x = near(mp, v.pierceRange, 1, m)[1]
			if x then
				strike(life, x, v.pierce, element)
				H.procFx("slash", element, 5, player, mp, H.monsterPos(x) or mp)
			end
		end
	end
	-- the light: `blows` of it on whatever is nearest. cast: what the cast whose heal threw it has landed so far
	-- (Scaling.whole): it counts into that one's lid, and past the lid it flies all the same and says no number
	local function light(player: any, life: any, v: any, step: number, st: any, at: Vector3, blows: number, cast: any?)
		local list = near(at, v.range, if step >= 4 then v.chain else 1)
		for i, m in list do
			local share = blows * (if i == 1 then 1 else 0.6)
			if not cast then
				strike(life, m, share, "holy")
			elseif m.hum and m.hum.Health > 0 and not m.rival then
				H.lightOf(cast, m, H.unit(life) * 1.3 * share, life, "holy")
			end
			H.procFx("chain", "holy", 5, player, at, H.monsterPos(m) or at)
		end
		return #list > 0
	end
	local function release(player: any, life: any, v: any, step: number, st: any)
		local g = st.grudge or 0
		if g < v.start or (st.releaseAt or 0) > os.clock() then
			return
		end
		local root, h = rootOf(player)
		if not root then
			return
		end
		st.releaseAt = os.clock() + 0.5
		st.grudge = 0
		local most = if step >= 4 then v.big else v.most
		for _, m in H.monstersIn(root.Position, v.radius) do
			strike(life, m, most * g, "earth")
		end
		H.procFx("burst", "earth", 5, player, root.Position)
		if g >= 0.98 and step >= 3 then
			for _, m in H.monstersIn(root.Position, v.pull) do
				local mp = H.monsterPos(m)
				if mp and not m.boss and not m.rival then
					H.push(m, mp + (mp - root.Position), { knock = 24 }) -- (from beyond it: toward them)
				end
				if H.provoke then
					H.provoke(m, player, 4)
				end
			end
			for _, p in H.playersIn(root.Position, v.cover) do
				if p.player and p.hum then
					X.barrier(p.player, p.hum.MaxHealth * v.barrier, v.barrierFor)
				end
			end
		end
		if step >= 4 and h then
			h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * v.mend * g)
		end
		show(player, st, 0, 100, true)
	end
	-- AN ASSASSIN VANISHES (gone...): the common foes that are after them go for where they stood, for a
	-- moment, with their backs turned. A guardian or a boss isn't fooled, nor whoever is after somebody else.
	local function vanish(player: any, v: any, st: any, life: any)
		local now = os.clock()
		local root = rootOf(player)
		if not root or (st.goneAt or 0) > now then
			return
		end
		st.goneAt = now + v.goneAgain
		local at, n = root.Position, 0
		for _, m in H.monstersIn(at, v.goneNear) do
			local by = H.provokedBy(m)
			if not (m.rival or m.boss or m.mid or m.unaware) and (by == nil or by == player) and (m.target == nil or m.target == player) then
				H.lure(m, at, v.gone)
				n += 1
			end
		end
		if n > 0 then
			H.procFx("gone", "void", H.sheetOf(life).rank, player, at)
		end
	end
	-- WHAT A TANKER STRIKES COMES FOR THEM (hold, threat): a common foe leaves everyone else be for some
	-- seconds, unless another player has it; a guardian or a boss counts their blows for more (BossMind)
	local function hold(player: any, m: any, v: any, amount: number)
		did(player, "strike", m)
		if m.mind then
			BossMind.noteDealt(m.mind, player, amount * (v.threat - 1), os.clock())
		elseif H.provoke and not (m.boss or m.mid) then
			local by, left = H.provokedBy(m)
			if by == nil or by == player and left < v.hold then
				H.provoke(m, player, v.hold)
			end
		end
	end
	local function fill(player: any, st: any, amount: number)
		st.grudge = math.min(1, (st.grudge or 0) + amount)
		show(player, st, math.floor(st.grudge * 100), 100)
	end
	-- o: also { light, flail, fresh, back, dist, move = path }
	function X.landed(player: any, life: any, m: any, o: any)
		base.landed(player, life, m, o)
		if m.rival then
			return
		end
		local class, v, step, st = of(player, life)
		local now = os.clock()
		if o.last and o.first and not o.flail then
			W.earn(player, if o.light then "ender" else "heavy", (o.fresh or 1) * (if class == "fighter" then v.enderMp else 1))
		end
		if not class then
			return
		end
		if class == "fighter" and o.last and o.first and not o.flail then
			did(player, "ender", m)
			rouse(player, st, v)
			st.followUntil = now + v.window
			show(player, st, 1, 1)
			task.delay(v.window + 0.05, function()
				if states[player] == st then
					showFury(player, st, v)
				end
			end)
			if st.enderSpent then
				st.enderSpent, st.enderUntil = nil, 0
			end
		elseif class == "assassin" and o.back then
			did(player, "behind", m)
			W.earn(player, "way", 1, v.behindMp)
			keep(player, v.keep)
			if step >= 4 and (st.rushUntil or 0) > now then
				st.n += 1
				if st.n >= v.shadowEvery then
					st.n = 0
					strike(life, m, v.shadow, "void")
					local mp = H.monsterPos(m)
					if mp then
						H.procFx("slash", "void", 5, player, mp, mp)
					end
					show(player, st, 1, 1, true)
				end
			end
		elseif class == "ranger" then
			spotFound(player, life, m, v, step, st, o.element)
		elseif class == "mage" and o.first then
			W.earn(player, "way", 1, v.blowMp)
			keep(player, v.drink)
		elseif class == "tanker" then
			hold(player, m, v, o.amount or 0)
			if o.last and o.heavy and not o.flail and o.first then
				release(player, life, v, step, st)
			end
		elseif class == "healer" and o.last and not o.flail then
			local list = m.dawn
			if not list or list.life ~= life or list.untilT < now then
				list = { life = life, n = 0, untilT = 0 }
				m.dawn = list
			end
			list.n = math.min(if step >= 4 then v.marks4 else v.marks, list.n + (if o.light then 1 else 2))
			list.untilT = now + v.markFor
			if m.model then
				m.model:SetAttribute("DawnMarks", list.n)
				m.model:SetAttribute("DawnUntil", list.untilT)
			end
			show(player, st, list.n, if step >= 4 then v.marks4 else v.marks)
		end
	end

	-- ── a move ──
	function X.cost(player: any, life: any, ab: any, slot: string): (number, number, number)
		local cost, moment, soon = base.cost(player, life, ab, slot)
		local class, v, step, st = of(player, life)
		local now = os.clock()
		if class == "fighter" and (st.followUntil or 0) > now then
			cost *= 1 - v.cheaper
			moment += v.moment
		elseif class == "mage" then
			local same = st.lastMove == ab.id or (st.weaveAt or 0) + v.lasts < now
			local n = if same then 0 else st.n
			moment += n * v.each
			if n >= v.most and step >= 2 and (slot == "R" or slot == "G") then
				cost *= 1 - v.cheaper
			end
		end
		return math.max(0, math.floor(cost + 0.5)), moment, soon
	end
	function X.cast(player: any, life: any, ab: any, slot: string, aim: any)
		base.cast(player, life, ab, slot, aim)
		local w = H.walking[player]
		local now = os.clock()
		if w then
			w.castAt = now
		end
		local class, v, step, st = of(player, life)
		if not class then
			return
		end
		st.caught, st.fed = {}, nil
		if class == "fighter" then
			st.echo = nil
			if (st.followUntil or 0) > now then
				st.followUntil = 0
				st.n += 1
				keep(player, v.keep)
				if step >= 4 and st.n % v.echoEvery == 0 then
					st.echo = { ab = ab.id, left = 6 }
				end
				showFury(player, st, v, true)
			end
		elseif class == "assassin" and slot == "E" then
			st.rushUntil = now + v.last
			show(player, st, 1, 1, true)
			vanish(player, v, st, life)
		elseif class == "mage" then
			local same = st.lastMove == ab.id or (st.weaveAt or 0) + v.lasts < now
			local had = if same then 0 else st.n
			st.echo = if had >= v.most and step >= 4 and (slot == "R" or slot == "G") then { ab = ab.id, left = 8 } else nil
			if had >= v.most and (slot == "R" or slot == "G") then
				local _, h = rootOf(player)
				if h then
					X.barrier(player, h.MaxHealth * v.keep, v.keepFor)
				end
			end
			st.ground = if had >= v.most and step >= 2 and (slot == "R" or slot == "G") then ab.id else nil
			-- (a full pattern is spent by the move it made cheap)
			st.n = if same then 1 elseif had >= v.most and (slot == "R" or slot == "G") and step >= 2 then 1 else math.min(v.most, had + 1)
			st.lastMove, st.weaveAt = ab.id, now
			show(player, st, st.n, v.most, st.echo ~= nil)
		elseif class == "tanker" and slot == "R" then
			st.letGo = true
		elseif class == "healer" and slot == "G" then
			st.ultUntil = now + 4
		end
	end
	-- o: { ab, pos, amount, slot }
	function X.moved(player: any, life: any, m: any, o: any)
		base.moved(player, life, m, o)
		local class, v, step, st = of(player, life)
		if not class or m.rival then
			return
		end
		local now = os.clock()
		if st.echo and st.echo.ab == o.ab.id and st.echo.left > 0 and not (st.echo[m]) then
			st.echo[m] = true
			st.echo.left -= 1
			local amount = o.amount * v.echo
			task.delay(0.55, function()
				if m.hum.Parent and m.hum.Health > 0 then
					H.hurt(m, amount, life, false, true, o.ab.element)
					local mp = H.monsterPos(m)
					if mp then
						H.procFx("burst", o.ab.element, 5, player, mp)
					end
				end
			end)
		end
		if class == "mage" and st.ground == o.ab.id then
			st.ground = nil
			charge(player, life, v, m, o.ab)
		end
		if class == "fighter" then
			if step >= 2 then
				st.enderUntil = now + v.enderFor
			end
		elseif class == "ranger" then
			spotFound(player, life, m, v, step, st, o.ab.element)
		elseif class == "mage" and step >= 3 and not st.fed and st.caught then
			if not st.caught[m] then
				st.caught[m] = true
				st.caught.n = (st.caught.n or 0) + 1
			end
			local set = (m.exposedUntil or 0) > now or (m.burning ~= nil and m.burning.untilT > now) or (m.frozenUntil or 0) > now or (m.slowUntil or 0) > now
			if st.caught.n >= v.caught or set then
				st.fed = true
				local mana = H.mana(player)
				if mana then
					W.earn(player, "way", 1, (o.ab.mana or 0) * v.back / math.max(1, mana.max))
				end
			end
		elseif class == "tanker" then
			hold(player, m, v, o.amount)
			if st.letGo then
				st.letGo = nil
				release(player, life, v, step, st)
			end
		end
	end
	function X.killed(player: any, life: any, m: any)
		base.killed(player, life, m)
		if not player then
			return
		end
		W.earn(player, if m.elite or m.mid or m.boss then "elite" else "kill")
		local class, _, step, st = of(player, life)
		if class == "assassin" and step >= 2 and (st.backAt or 0) <= os.clock() then
			st.backAt = os.clock() + 1.5
			sooner(player, "E", 99)
		end
	end

	-- ── what comes at them ──
	function X.slipped(player: any, life: any)
		base.slipped(player, life)
		W.earn(player, "dodge")
		local class, v, step, st = of(player, life)
		local now = os.clock()
		if class == "assassin" then
			st.rushUntil = now + v.last
			show(player, st, 1, 1, true)
			vanish(player, v, st, life)
			if step >= 2 then
				sooner(player, "E", 99)
			end
			keep(player, v.slip)
		elseif class == "ranger" and step >= 2 then
			st.spotReady = now + 4
			show(player, st, v.every, v.every)
		end
	end
	function X.dashed(player: any, life: any, ...)
		base.dashed(player, life, ...)
		local class, v, step, st = of(player, life)
		if class == "ranger" and step >= 2 and (st.dashSpot or 0) <= os.clock() then
			st.dashSpot = os.clock() + 5
			st.spotReady = os.clock() + 3
			show(player, st, v.every, v.every)
		end
	end
	function X.parried(player: any, life: any)
		base.parried(player, life)
		W.earn(player, "parry")
		local class, v, _, st = of(player, life)
		if class == "tanker" then
			W.earn(player, "way", 1, v.parryMp)
			fill(player, st, 0.34)
		end
	end
	function W.blocked(player: any, life: any, _m: any, stopped: number)
		local class, v, _, st = of(player, life)
		local _, h = rootOf(player)
		if class ~= "tanker" or not h or stopped <= 0 then
			return
		end
		if (st.blockAt or 0) <= os.clock() then
			st.blockAt = os.clock() + 0.45
			W.earn(player, "way", 1, v.blockMp)
		end
		fill(player, st, C.grudge(stopped / math.max(1, h.MaxHealth)))
	end
	function X.struck(player: any, life: any, m: any, amount: number): number
		amount = base.struck(player, life, m, amount)
		local class, v, _, st = of(player, life)
		if class == "tanker" and amount > 0 then
			local _, h = rootOf(player)
			if h then
				fill(player, st, C.grudge(amount / math.max(1, h.MaxHealth)) * v.own)
			end
		elseif class == "fighter" and amount > 0 and not (m and m.rival) then -- (not in a duel)
			amount *= 1 - furyOf(st) * v.furyGuard
			rouse(player, st, v)
		end
		return amount
	end
	-- a Tanker with their guard up beside `victim`
	function W.cover(victim: any, _m: any, amount: number): number
		local root = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart")
		if not root or amount <= 0 then
			return amount
		end
		for player, w in H.walking do
			if player ~= victim and w.blocking and w.dungeon == (H.walking[victim] or {}).dungeon then
				local life = H.lifeOf(player)
				local class, v, step, st = of(player, life)
				local mine, h = rootOf(player)
				if class == "tanker" and step >= 2 and mine and h and (mine.Position - root.Position).Magnitude <= v.cover then
					local cut = amount * v.coverCut
					fill(player, st, C.grudge(cut / math.max(1, h.MaxHealth)))
					return amount - cut
				end
			end
		end
		return amount
	end
	function W.guardBroken(player: any, m: any)
		local mp = H.monsterPos(m)
		for _, p in if mp then H.playersIn(mp, 60) else {} do
			if p.player then
				W.earn(p.player, "guard")
			end
		end
		local life = H.lifeOf(player)
		local class, v, step, st = of(player, life)
		if class == "fighter" then
			rouse(player, st, v)
			if step >= 3 then
				sooner(player, "R", v.sooner)
				W.earn(player, "way", 1, v.mana)
			end
		end
	end

	-- ── healing ──
	-- -> how much more, how much of that gets in: a heal soon after a heal does less
	function X.healMore(healer: any, life: any, p: any, share: number?): (number, number?)
		local n = base.healMore(healer, life, p)
		local less = 1
		if (share or 0) >= 0.05 and p.hum then
			local who = p.player or p.hum
			local w, now, L = weary[who], os.clock(), C.of.healer.v
			if not w or w.untilT < now then
				w = { n = 0 }
				weary[who] = w
			end
			less = (1 - math.min(L.wearyMost, w.n * L.weary)) * (if p.player == healer and C.of.healer == C.of[H.sheetOf(life).class or ""] then L.own * (H.foeOf and (H.foeOf(healer) or {}).wounds or 1) else 1)
			w.n, w.untilT = w.n + 1, now + L.wearyFor
		end
		local class, v, step = of(healer, life)
		if class == "healer" and step >= 2 and p.hum.Health < p.hum.MaxHealth * v.low then
			n += v.more
			if p.player and H.addGuard then
				H.addGuard(p.player, v.guard, v.guardFor)
			end
		end
		return n, less
	end
	function X.healed(healer: any, life: any, p: any, over: number)
		local cast = H.healedOf -- (a cast's own heal: its light is that cast's. Read before anything else heals)
		base.healed(healer, life, p, over)
		local class, v, step, st = of(healer, life)
		if class ~= "healer" then
			return
		end
		local now = os.clock()
		local root = p.root or (p.player and rootOf(p.player)) or rootOf(healer)
		if not root then
			return
		end
		if over > 0.004 then
			-- (held for a moment, so a heal on five of them is one strike, not five)
			local add = over * v.perShare
			st.over = math.min(if (st.ultUntil or 0) > now then v.mostUlt else v.most, (st.over or 0) + add)
			-- (what one light is made of may come from two hands, a cast's and a weapon's: it is whose the most is)
			if cast then
				st.byCast, st.cast = (if st.cast == cast then st.byCast or 0 else 0) + add, cast
			else
				st.byElse = (st.byElse or 0) + add
			end
			if not st.waiting then
				st.waiting = true
				task.delay(0.12, function()
					local blows = st.over or 0
					st.waiting = nil
					if blows < v.least then
						return -- (kept: a weapon's small heals add up to a strike)
					end
					local whose = if (st.byCast or 0) >= (st.byElse or 0) then st.cast else nil
					st.over, st.cast, st.byCast, st.byElse = 0, nil, nil, nil
					local from = rootOf(healer)
					if from and light(healer, life, v, step, st, from.Position, blows, whose) then
						show(healer, st, 0, v.marks, true)
					end
				end)
			end
		end
		-- (and the marks on what stands near)
		if (st.burstAt or 0) <= now then
			local from = rootOf(healer) or root
			local n = 0
			for _, m in H.monstersIn(from.Position, v.range) do
				local d = m.dawn
				if d and d.life == life and d.untilT > now and d.n > 0 then
					n += d.n
					local hits = d.n
					d.n = 0
					if m.model then
						m.model:SetAttribute("DawnMarks", 0)
					end
					strike(life, m, v.burst * hits, "holy")
					local mp = H.monsterPos(m)
					if mp then
						H.procFx("burst", "holy", 5, healer, mp)
					end
				end
			end
			if n > 0 then
				st.burstAt = now + 0.4
				W.earn(healer, "way", math.min(n, 6), v.burstMp)
				show(healer, st, 0, v.marks, true)
			end
		end
	end
	-- a blow that would fell `victim`: a Healer near (or they themselves) keeps them up
	function W.saved(victim: any, h: any): boolean
		local root = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart")
		if not root then
			return false
		end
		local now = os.clock()
		for player, w in H.walking do
			if w.dungeon == (H.walking[victim] or {}).dungeon and (saves[player] or 0) <= now and (player ~= victim or (ownSaves[player] or 0) <= now) then
				local class, v, step = of(player, H.lifeOf(player))
				local mine = rootOf(player)
				if class == "healer" and step >= 3 and mine and (mine.Position - root.Position).Magnitude <= v.saveRange then
					saves[player] = now + v.saveCd
					if player == victim then
						ownSaves[player] = now + v.saveOwn
					end
					h.Health = math.max(h.Health, h.MaxHealth * v.save)
					local vw = H.walking[victim]
					if vw then
						vw.invulnUntil = math.max(vw.invulnUntil or 0, now + 1.2)
					end
					H.procFx("shield", "holy", 5, player, root.Position)
					show(player, states[player], 0, v.marks, true)
					return true
				end
			end
		end
		return false
	end
	function X.clear(player: any)
		base.clear(player)
		states[player], saves[player], ownSaves[player], weary[player] = nil, nil, nil, nil
	end
	-- (how much quicker blows come now: a share added to what the build gives)
	function W.haste(player: any, life: any): number
		local class, v, _, st = of(player, life)
		return if class == "assassin" and (st.rushUntil or 0) > os.clock() then v.haste else 0
	end
	return W
end

return Ways
