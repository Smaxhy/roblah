--[[
	THE PASSIVES OF A AND S WEAPONS, IN THE FIGHT (Hunter/WeaponTraits says which weapon has which
	and what it does; this carries them out). server/HunterLive/init.luau tells it what happens and
	asks it for shares; it never changes when a blow lands.

		local X = Traits.install(H)      H: init's PW.playHelpers, with hurt, unit, sheetOf, lifeOf,
		                                 mana, cools, procFx, addBuff, healPlayer
		X.swing(player, life, o)         a blow begins: { moment, edge, sure, behind } or nil
		X.moment(player, life)           what is true for a while (rampage, banner)
		X.edge(player, life, m, d)       against this foe
		X.landed(player, life, m, o)     a blow landed: { last, heavy, crit, unit, element, first, killed }
		X.cost(player, life, ab, slot)   the move's MP, and what a passive adds to it
		X.cast(player, life, ab, slot)   it was cast
		X.moved(player, life, m, o)      a move landed on a foe
		X.killed(player, life, m, proc)
		X.slipped(player, life)          a perfect dodge
		X.parried(player, life)
		X.dashed(player, life, from)
		X.struck(player, life, m, n)     -> what gets through; X.barrier(player, amount, seconds)
		X.lethal(player, life, h)        -> true: they stay standing
		X.healed(healer, p, share, over) someone was healed (over: the part that was past full)
		X.clear(player)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Traits = {}

function Traits.install(H: any): any
	local WeaponTraits = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WeaponTraits")) :: any
	local X: any = {}
	local states: any = setmetatable({}, { __mode = "k" })
	local banners: any = setmetatable({}, { __mode = "k" })
	local shells: any = setmetatable({}, { __mode = "k" })
	local V = Vector3.new

	-- the passive in hand, awake: t, its number, this Hunter's running state
	local function of(player: any, life: any): (any, number, any)
		if not player or not life or H.walking[player] == nil then
			return nil, 0, nil
		end
		local w = H.sheetOf(life).weapon
		local t = w and w.trait
		if not t or (w.traitRank or 0) <= 0 then
			return nil, 0, nil
		end
		local st = states[player]
		if not st or st.id ~= w.id then
			st = { id = w.id, last = -10 }
			states[player] = st
		end
		return t, t.v[w.traitRank], st
	end
	X.of = of
	local function rootOf(player: any): any
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		return if root and h and h.Health > 0 then root else nil, h
	end
	-- one plain blow of this Hunter's
	local function blow(life: any): number
		return H.unit(life)
	end
	local function strike(player: any, life: any, m: any, share: number, element: string?)
		if m and m.hum and m.hum.Health > 0 and not m.rival then
			H.hurt(m, blow(life) * share, life, false, true, element)
		end
	end
	local function burst(player: any, life: any, at: Vector3, radius: number, share: number, element: string?, skip: any?)
		local n = 0
		for _, m in H.monstersIn(at, radius) do
			if m ~= skip and not m.rival and n < 8 then
				n += 1
				strike(player, life, m, share, element)
			end
		end
		H.procFx("burst", element, 5, player, at)
		return n
	end
	-- a word over the Hunter's bar (client/HunterLive reads the attributes TraitName and TraitCount)
	local function say(player: any, t: any, n: number?)
		local ch = player.Character
		if ch then
			ch:SetAttribute("TraitName", t.name)
			ch:SetAttribute("TraitStacks", n or 0)
			ch:SetAttribute("TraitCount", (tonumber(ch:GetAttribute("TraitCount")) or 0) + 1)
		end
	end
	local function share(player: any, amount: number)
		local mana = H.mana(player)
		if mana then
			mana.cur = math.min(mana.max, mana.cur + mana.max * amount)
			H.showMana(player)
		end
	end
	local function sooner(player: any, slots: { string }, seconds: number)
		local cool, now = H.cools[player], os.clock()
		if not cool then
			return
		end
		for _, slot in slots do
			local left = (cool[slot] or 0) - now
			if left > 0 then
				cool[slot] = now + math.max(0, left - seconds)
				H.tell(player, { cooldown = { slot = slot, left = math.max(0, left - seconds) } })
			end
		end
	end

	-- ── barriers: Health in front of Health ──
	function X.barrier(player: any, amount: number, seconds: number, t: any?, life: any?)
		local now = os.clock()
		local b = shells[player]
		if b and b.untilT > now and b.left > amount then
			b.untilT = math.max(b.untilT, now + seconds)
			return
		end
		shells[player] = { left = amount, untilT = now + seconds, t = t, life = life }
		local root = rootOf(player)
		if player.Character then
			player.Character:SetAttribute("Barrier", math.floor(amount + 0.5))
			player.Character:SetAttribute("BarrierUntil", now + seconds)
		end
		if root then
			H.procFx("shield", "holy", 5, player, root.Position)
		end
		task.delay(seconds + 0.05, function()
			local mine = shells[player]
			if mine and mine.untilT <= os.clock() then
				shells[player] = nil
				if player.Character then
					player.Character:SetAttribute("Barrier", 0)
				end
			end
		end)
	end
	local function soak(player: any, amount: number): number
		local b = shells[player]
		if not b or b.untilT <= os.clock() or amount <= 0 then
			return amount
		end
		local took = math.min(b.left, amount)
		b.left -= took
		if player.Character then
			player.Character:SetAttribute("Barrier", math.floor(b.left + 0.5))
		end
		if b.left <= 0.5 then
			shells[player] = nil
			local root = rootOf(player)
			if root and b.t and b.t.share and b.life then
				burst(player, b.life, root.Position, b.t.radius or 10, b.t.share, "earth")
				say(player, b.t)
			end
		end
		return amount - took
	end

	-- ── a blow begins ──
	function X.moment(player: any, life: any): number
		local n = 0
		local b = banners[player]
		if b and b.untilT > os.clock() then
			n += b.n * b.each
		end
		local t, v, st = of(player, life)
		if t and t.id == "rampage" and (st.untilT or 0) > os.clock() then
			n += v * (st.n or 0)
		end
		return n
	end
	function X.swing(player: any, life: any, o: any): any?
		local t, v, st = of(player, life)
		if not t then
			return nil
		end
		local now = os.clock()
		local idle = now - st.last
		st.last = now
		local id = t.id
		if id == "patience" and idle >= t.need then
			say(player, t)
			return { edge = v, sure = true }
		elseif id == "carry" and (st.carryUntil or 0) > now and (st.carry or 0) > 0 then
			st.carry -= 1
			return { moment = v }
		elseif id == "blindside" and (st.dashUntil or 0) > now then
			st.dashUntil = 0
			say(player, t)
			return { edge = v, behind = true }
		elseif id == "manaedge" then
			local mana = H.mana(player)
			if mana and mana.cur > mana.max * 0.5 then
				mana.cur -= mana.max * t.burn
				H.showMana(player)
				return { moment = v }
			end
		elseif id == "ironroot" and o.heavy then
			st.rootUntil = now + math.min(1.4, o.wind or 0.7)
		end
		return nil
	end
	function X.edge(player: any, life: any, m: any, dist: number?): number
		local t, v, st = of(player, life)
		if not t then
			return 0
		end
		if t.id == "farsight" and dist and dist >= t.from then
			return v * math.min(t.most, 1 + math.floor((dist - t.from) / 10))
		elseif t.id == "grudge" and st.foe == m then
			return v * (st.n or 0)
		end
		return 0
	end
	-- red thread: what was done to others reaches the one it is tied to
	local function thread(player: any, life: any, m: any, amount: number, t: any, v: number, st: any)
		local tied = st.tied
		if tied and tied ~= m and (st.tiedUntil or 0) > os.clock() and tied.hum.Health > 0 and amount > 0 then
			H.hurt(tied, amount * v, life, false, true, "void")
			local a, b = H.monsterPos(m), H.monsterPos(tied)
			if a and b and os.clock() - (st.drawn or 0) > 0.3 then
				st.drawn = os.clock()
				H.procFx("chain", "void", 5, player, a, b)
			end
		end
	end

	-- ── a blow landed ──
	function X.landed(player: any, life: any, m: any, o: any)
		local t, v, st = of(player, life)
		if not t or m.rival then
			return
		end
		local now, id = os.clock(), t.id
		local mp = H.monsterPos(m)
		if id == "redthread" then
			thread(player, life, m, o.amount, t, v, st)
		elseif id == "ricochet" and o.crit and o.first and (st.cd or 0) <= now and mp then
			local best, bd = nil, t.range
			for _, x in H.monstersIn(mp, t.range) do
				local xp = H.monsterPos(x)
				if x ~= m and xp and (xp - mp).Magnitude < bd then
					best, bd = x, (xp - mp).Magnitude
				end
			end
			if best then
				st.cd = now + t.cd
				strike(player, life, best, v, o.element)
				H.procFx("chain", o.element, 5, player, mp, H.monsterPos(best) or mp)
			end
		elseif id == "sunder" and o.heavy then
			local n = if (m.sunderUntil or 0) > now then math.min(t.most, (m.sunder or 0) + 1) else 1
			m.sunder, m.sunderUntil = n, now + t.last
			local open = if (m.exposedUntil or 0) > now then m.exposeMult or 1 else 1
			m.exposeMult, m.exposedUntil = math.max(open, 1 + v * n), math.max(m.exposedUntil or 0, now + t.last)
			if o.first then
				say(player, t, n)
			end
		elseif id == "rime" and o.first and ((m.frozenUntil or 0) > now or (m.slowUntil or 0) > now) and (st.cd or 0) <= now then
			st.cd = now + t.cd
			H.slow(m, 0.6, 2)
			share(player, v)
		end
		if id == "opengate" and (m.breakUntil or 0) > now and st.broke ~= m.breakUntil then
			st.broke = m.breakUntil
			st.gateUntil = now + t.last
			sooner(player, { "R" }, 999)
			say(player, t)
		end
		if not o.last or not o.first then
			return
		end
		-- a string's last blow
		if id == "clearmind" then
			st.n = (st.n or 0) + 1
			if st.n >= v then
				st.n, st.freeUntil = 0, now + t.last
				say(player, t)
			end
		elseif id == "drinker" and (st.cd or 0) <= now then
			st.cd = now + t.cd
			share(player, v)
		elseif id == "grudge" and (m.boss or m.mid or m.elite) then
			if st.foe ~= m then
				st.foe, st.n = m, 0
			end
			st.n = math.min(t.most, st.n + 1)
			say(player, t, st.n)
		elseif id == "gather" and o.heavy and (st.cd or 0) <= now then
			local root = rootOf(player)
			if root then
				st.cd = now + t.cd
				for _, x in H.monstersIn(root.Position, v) do
					if not x.boss and not x.rival then
						H.push(x, root.Position, { pull = true })
						H.slow(x, 0.5, 1)
					end
				end
				H.procFx("burst", o.element, 5, player, root.Position)
				say(player, t)
			end
		elseif id == "banner" then
			local root = rootOf(player)
			for _, p in (if root then H.playersIn(root.Position, t.radius) else {}) do
				local b = banners[p.player]
				if not b or b.untilT <= now or b.each <= v then
					banners[p.player] = { n = math.min(t.most, (if b and b.untilT > now then b.n else 0) + 1), each = v, untilT = now + t.last }
				end
			end
			for _, r in (if root then H.npcAlliesIn(root.Position, t.radius) else {}) do
				H.buffNpc(r, { dmg = 1 + v * (banners[player] and banners[player].n or 1) }, t.last)
			end
			say(player, t, banners[player] and banners[player].n or 1)
		elseif id == "kindle" and m.burning and m.burning.untilT > now and mp then
			local dps = m.burning.dps
			local rest = dps * math.max(0, m.burning.untilT - now)
			m.burning.untilT = 0
			H.hurt(m, rest, life, nil, true, "fire")
			H.procFx("burst", "fire", 5, player, mp)
			local n = 0
			for _, x in H.monstersIn(mp, 16) do
				if x ~= m and n < v and not x.rival then
					n += 1
					H.burn(x, dps, player, life, "fire")
				end
			end
			say(player, t)
		elseif id == "moons" and (st.n or 0) > 0 then
			local root = rootOf(player)
			local n = st.n
			st.n = 0
			for i = 1, n do
				task.delay(0.12 * i, function()
					local r = rootOf(player)
					local list = if r then H.monstersIn(r.Position, t.range) else {}
					local foe = if m.hum.Health > 0 and (i == 1 or #list == 0) then m else list[(i - 1) % math.max(1, #list) + 1]
					local fp = foe and H.monsterPos(foe)
					if r and fp then
						strike(player, life, foe, v, "holy")
						H.procFx("chain", "holy", 5, player, r.Position + V(0, 3, 0), fp)
					end
				end)
			end
			if root then
				say(player, t)
			end
		elseif id == "ledger" and (st.owed or 0) > 0 and now - (st.owedAt or 0) < t.last then
			local pay = math.min(st.owed * v, blow(life) * t.most)
			st.owed = 0
			H.hurt(m, pay, life, false, true, o.element)
			if mp then
				H.procFx("execute", o.element, 5, player, mp)
			end
			say(player, t)
		end
	end

	-- ── moves ──
	-- -> the MP it takes, a share for MOMENT, how much sooner it is ready (0 to 1)
	function X.cost(player: any, life: any, ab: any, _slot: string): (number, number, number)
		local t, v, st = of(player, life)
		if not t then
			return ab.mana, 0, 0
		end
		local now, id = os.clock(), t.id
		if id == "answer" and (st.answerUntil or 0) > now then
			return 0, 0, v
		elseif id == "clearmind" and (st.freeUntil or 0) > now then
			return 0, 0, 0
		elseif id == "bloodprice" then
			local _, h = rootOf(player)
			return ab.mana * 0.5, if h and h.Health < h.MaxHealth * 0.5 then v else 0, 0
		elseif id == "opengate" and (st.gateUntil or 0) > now then
			return ab.mana, v, 0
		end
		return ab.mana, 0, 0
	end
	function X.cast(player: any, life: any, ab: any, slot: string, aim: any)
		local t, v, st = of(player, life)
		if not t then
			return
		end
		local now, id = os.clock(), t.id
		if id == "answer" and (st.answerUntil or 0) > now then
			st.answerUntil = 0
			say(player, t)
		elseif id == "clearmind" then
			st.freeUntil = 0
		elseif id == "opengate" then
			st.gateUntil = 0
		elseif id == "bloodprice" then
			local _, h = rootOf(player)
			if h and h.Health > h.MaxHealth * (t.hp + 0.02) then
				h.Health -= h.MaxHealth * t.hp
			end
		elseif id == "carry" and (ab.mult or 0) >= 0 then
			st.carry, st.carryUntil = t.blows, now + t.last
		elseif id == "moons" then
			st.n = math.min(t.most, (st.n or 0) + 1)
			say(player, t, st.n)
		elseif id == "secondbell" and slot == "G" then
			local root = rootOf(player)
			if root then
				local at = H.aimPoint(aim, root.Position, root.CFrame.LookVector, 60)
				task.delay((ab.cast or 0) + 1.6, function()
					if rootOf(player) then
						burst(player, life, V(at.X, root.Position.Y, at.Z), t.radius, v, ab.element)
						say(player, t)
					end
				end)
			end
		end
		st.last = now
	end
	-- a move landed on a foe. o: { ab, pos (the caster), amount }
	function X.moved(player: any, life: any, m: any, o: any)
		local t, v, st = of(player, life)
		if not t or m.rival then
			return
		end
		local now, id = os.clock(), t.id
		local mp = H.monsterPos(m)
		if id == "threefold" then
			m.three = m.three or setmetatable({}, { __mode = "k" })
			local mine = m.three[player]
			if not mine or mine.untilT < now then
				mine = { n = 0, had = {}, untilT = now + t.last }
				m.three[player] = mine
			end
			if not mine.had[o.ab.id] then
				mine.had[o.ab.id] = true
				mine.n += 1
				if mine.n >= 3 then
					m.three[player] = nil
					task.delay(0.35, function()
						strike(player, life, m, v, "lightning")
						local at = H.monsterPos(m)
						if at then
							H.procFx("execute", "lightning", 5, player, at)
						end
					end)
					say(player, t)
				end
			end
		elseif id == "redthread" then
			if not st.tied or st.tied.hum.Health <= 0 or (st.tiedUntil or 0) <= now then
				st.tied, st.tiedUntil = m, now + t.last
				if mp then
					H.procFx("mark", "void", 5, player, mp)
				end
				say(player, t)
			else
				thread(player, life, m, o.amount, t, v, st)
			end
		elseif id == "armslength" and (st.cd or 0) <= now and mp and (mp - o.pos).Magnitude < t.near + m.def.size then
			st.cd = now + t.cd
			H.push(m, o.pos, { knock = 34 })
			H.addGuard(player, 1 - v, t.last)
			say(player, t)
		end
	end

	function X.killed(player: any, life: any, m: any)
		local t, v, st = of(player, life)
		if not t then
			return
		end
		local now, id = os.clock(), t.id
		if id == "harvest" then
			sooner(player, { "Q", "E" }, v)
			say(player, t)
		elseif id == "rampage" then
			st.n = if (st.untilT or 0) > now then math.min(t.most, st.n + 1) else 1
			st.untilT = now + t.last
			H.addBuff(player, { speed = 1 + 0.03 * st.n }, t.last)
			say(player, t, st.n)
		elseif id == "pyre" then
			local body = m.model and m.model.PrimaryPart
			local mp = body and body.Position
			local deep = if now - (st.at or -10) < 0.9 then (st.deep or 0) + 1 else 1
			if mp and deep <= t.deep then
				st.at, st.deep = now, deep
				task.delay(0.18, function()
					if rootOf(player) then
						burst(player, life, mp, t.radius, v, "fire", m)
					end
				end)
				say(player, t, deep)
			end
		end
	end

	-- ── what comes at them ──
	local function shell(player: any, t: any, v: number, life: any)
		local _, h = rootOf(player)
		if h then
			X.barrier(player, h.MaxHealth * v, t.last, t, life)
			say(player, t)
		end
	end
	function X.slipped(player: any, life: any)
		local t, v, st = of(player, life)
		if not t then
			return
		end
		if t.id == "answer" then
			st.answerUntil = os.clock() + t.last
			say(player, t)
		elseif t.id == "turnshell" then
			shell(player, t, v, life)
		elseif t.id == "afterimage" then
			local root = rootOf(player)
			if root and (st.cd or 0) <= os.clock() then
				st.cd = os.clock() + 1
				local at = root.Position
				task.delay(t.wait, function()
					if rootOf(player) then
						burst(player, life, at, t.radius, v, "void")
					end
				end)
				say(player, t)
			end
		end
	end
	function X.parried(player: any, life: any)
		local t, v, st = of(player, life)
		if t and t.id == "answer" then
			st.answerUntil = os.clock() + t.last
			say(player, t)
		elseif t and t.id == "turnshell" then
			shell(player, t, v, life)
		end
	end
	function X.dashed(player: any, life: any)
		local t, v, st = of(player, life)
		if not t then
			return
		end
		local now = os.clock()
		if t.id == "blindside" then
			st.dashUntil = now + t.last
		elseif t.id == "thorns" then
			local root = rootOf(player)
			if not root or (st.cd or 0) > now then
				return
			end
			st.cd = now + 1.5
			local at = root.Position
			say(player, t)
			for i = 0, math.floor(t.last * 2) - 1 do
				task.delay(0.3 + i * 0.5, function()
					if not rootOf(player) then
						return
					end
					local n = 0
					for _, m in H.monstersIn(at, t.radius) do
						if n < 6 then
							n += 1
							H.slow(m, 0.6, 0.8)
							strike(player, life, m, v, "venom")
						end
					end
					if n > 0 or i % 3 == 0 then
						H.procFx("mark", "venom", 5, player, at)
					end
				end)
			end
		end
	end
	-- is someone near them under half Health?
	local function flock(player: any, radius: number): boolean
		local root = rootOf(player)
		if not root then
			return false
		end
		for _, p in H.playersIn(root.Position, radius) do
			if p.hum.Health < p.hum.MaxHealth * 0.5 then
				return true
			end
		end
		for _, r in H.npcAlliesIn(root.Position, radius) do
			if r.hum.Health < r.hum.MaxHealth * 0.5 then
				return true
			end
		end
		return false
	end
	function X.struck(player: any, life: any, _m: any, amount: number): number
		local t, v, st = of(player, life)
		if t then
			local now = os.clock()
			if t.id == "ironroot" and (st.rootUntil or 0) > now then
				amount *= 1 - v
			elseif t.id == "shepherd" and flock(player, t.radius) then
				amount *= 1 - v
			end
		end
		amount = soak(player, amount)
		if t and t.id == "ledger" and amount > 0 then
			st.owed = (if os.clock() - (st.owedAt or 0) < t.last then st.owed or 0 else 0) + amount
			st.owedAt = os.clock()
		end
		return amount
	end
	function X.lethal(player: any, life: any, h: any): boolean
		local t, v, st = of(player, life)
		if not t or t.id ~= "lastlight" or (st.cd or 0) > os.clock() then
			return false
		end
		st.cd = os.clock() + t.cd
		h.Health = math.max(h.Health, h.MaxHealth * v)
		local root = rootOf(player)
		local w = H.walking[player]
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 1.2)
		end
		if root then
			for _, m in H.monstersIn(root.Position, t.radius) do
				if not m.boss then
					H.push(m, root.Position, { knock = 44 })
					H.stun(m, 0.8)
				end
			end
			H.procFx("burst", "holy", 5, player, root.Position)
			H.procFx("shield", "holy", 5, player, root.Position)
		end
		say(player, t)
		return true
	end
	-- p: { player?, hum, root? }; given: the share of Health it was; over: how much of that was past full
	function X.healed(healer: any, life: any, p: any, over: number)
		local t, v, st = of(healer, life)
		if not t then
			return
		end
		if t.id == "overflow" and p.player and over > 0.005 then
			local b = shells[p.player]
			local have = if b and b.untilT > os.clock() then b.left else 0
			local most = p.hum.MaxHealth * v
			if have < most * 0.98 then
				if b then
					b.left = 0
				end
				X.barrier(p.player, math.min(most, have + over * p.hum.MaxHealth), t.last)
				say(healer, t)
			end
		elseif t.id == "mercy" and (st.cd or 0) <= os.clock() then
			local root = p.root or (p.player and rootOf(p.player)) or rootOf(healer)
			if not root then
				return
			end
			local best, bd = nil, t.range
			for _, m in H.monstersIn(root.Position, t.range) do
				local mp = H.monsterPos(m)
				if mp and (mp - root.Position).Magnitude < bd then
					best, bd = m, (mp - root.Position).Magnitude
				end
			end
			if best then
				st.cd = os.clock() + t.cd
				strike(healer, life, best, v, "holy")
				H.procFx("chain", "holy", 5, healer, root.Position, H.monsterPos(best) or root.Position)
			end
		end
	end
	-- how much more a heal does (Shepherd: on whoever is under half Health)
	function X.healMore(healer: any, life: any, p: any): number
		local t, v = of(healer, life)
		return if t and t.id == "shepherd" and p.hum.Health < p.hum.MaxHealth * 0.5 then 1 + v else 1
	end
	function X.clear(player: any)
		states[player], banners[player], shells[player] = nil, nil, nil
	end
	return X
end

return Traits
