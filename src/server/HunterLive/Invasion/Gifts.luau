--[[
	WHAT THE FOUR MONARCHS LEFT IN THEIR WEAPONS, IN A FIGHT (Hunter/Invasion/Regalia GIFT says what each is
	called, its numbers and its words; client/Invasion/Gifts draws it). It stands in front of the passives, as
	server/HunterLive/GateGear does, and asks them first.

		Gifts.install(H, X)      H: init's PW.playHelpers; X: PW.traits (its functions are wrapped)

		corrow    string enders and moves swing a bell over your head; the third rings it
		isaura    blows grow a drop of glass over a foe; at six it comes down
		marrowen  a red seed in the street, and a breath later the grass is up
		saverne   blows raise the water round you; at ten it is high tide for five seconds

	All it does itself is a share of one plain blow of the wearer's (H.unit) through H.hurt, so under the ceiling
	of any blow, and under ONE LID of its own (Regalia.LID): from these gifts a foe never takes more than so much
	of a blow in a second, however fast somebody hits and whatever a move strikes at once.
	What it looks like: fx "gift" { how, lord, class, player, at, n?, ... }.
	ANOTHER MONARCH'S: a row in Regalia.GIFT, its few lines below, and an ON of the same name in the client's file.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gifts = {}

function Gifts.install(H: any, X: any): any
	local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Regalia = require(Hunter:WaitForChild("Invasion"):WaitForChild("Regalia")) :: any
	local LID = Regalia.LID
	local G: any = {}
	local base: any = table.clone(X)
	local V = Vector3.new
	local took: any = setmetatable({}, { __mode = "k" }) -- [foe] = { left, at }: what the lid still lets through

	-- the gift in hand, if it is one: its row, its number, this Hunter's running state
	local function mine(player: any, life: any): (any, number, any)
		local t, v, st = X.of(player, life)
		if t and t.regal then
			return t, v, st
		end
		return nil, 0, nil
	end
	local function rootOf(player: any): any
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		return if root and h and h.Health > 0 then root else nil
	end
	local function alive(m: any): boolean
		return m ~= nil and m.hum ~= nil and m.hum.Health > 0 and not m.rival
	end
	local function strike(life: any, m: any, share: number, element: string)
		if not alive(m) or share <= 0 then
			return
		end
		local now = os.clock()
		local lid = took[m]
		if not lid then
			lid = { left = LID.most, at = now }
			took[m] = lid
		end
		lid.left = math.min(LID.most, lid.left + (now - lid.at) * LID.second)
		lid.at = now
		share = math.min(share, lid.left)
		if share > 0.05 then
			lid.left -= share
			H.hurt(m, H.unit(life) * share, life, false, true, element)
		end
	end
	local function near(at: Vector3, range: number, most: number, skip: any?): { any }
		local list = {}
		for _, m in H.monstersIn(at, range) do
			local p = H.monsterPos(m)
			if m ~= skip and alive(m) and p then
				table.insert(list, { m = m, p = p, d = (p - at).Magnitude })
			end
		end
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		while #list > most do
			table.remove(list)
		end
		return list
	end
	local function later(player: any, t: number, f: () -> ())
		task.delay(t, function()
			if rootOf(player) then
				f()
			end
		end)
	end
	local function v3t(p: Vector3): any
		return { x = p.X, y = p.Y, z = p.Z }
	end
	local function draw(how: string, player: any, t: any, d: any)
		d.how, d.lord, d.class, d.player = how, t.regal, t.class, player.UserId
		for _, k in { "at", "to" } do
			if typeof(d[k]) == "Vector3" then
				d[k] = v3t(d[k])
			end
		end
		H.fx("gift", d)
	end
	-- a word over the Hunter's bar (client/HunterLive reads TraitName, TraitStacks, TraitCount)
	local function say(player: any, t: any, n: number?)
		local ch = player.Character
		if ch then
			ch:SetAttribute("TraitName", t.name)
			ch:SetAttribute("TraitStacks", n or 0)
			ch:SetAttribute("TraitCount", (tonumber(ch:GetAttribute("TraitCount")) or 0) + 1)
		end
	end
	local function floorAt(at: Vector3): Vector3
		local down = H.under and H.under(at + V(0, 1, 0))
		return V(at.X, at.Y + (if down and down < 14 then 1 - down else -2.9), at.Z)
	end
	-- a heal of its own: it swings no bell, grows no drop and sows nothing
	local function heal(player: any, st: any, list: { any }, share: number)
		st.busy = true
		H.as(player, function()
			for _, p in list do
				H.healPlayer(p, share)
			end
		end)
		st.busy = nil
	end

	-- ── CORROW: the bell ──
	local function ring(player: any, life: any, t: any, v: number, st: any, m: any?)
		local root = rootOf(player)
		if not root then
			return
		end
		local me = root.Position
		local mp = alive(m) and H.monsterPos(m) or nil
		local class = t.class
		local at = if (class == "mage" or class == "assassin" or class == "ranger") and mp then mp else me
		local pts, list = nil, nil
		if class == "ranger" and mp then
			-- (through the first, and on to the ones nearest behind it)
			list = near(mp, t.reach, 2, m)
			pts = {}
			for i, q in list do
				pts[i] = v3t(q.p)
			end
		end
		draw("ring", player, t, { at = at, radius = t.radius, pts = pts })
		say(player, t)
		later(player, 0.28, function()
			if class == "fighter" or class == "mage" then
				for _, q in near(at, t.radius, 8) do
					strike(life, q.m, v, t.element)
				end
			elseif class == "assassin" then
				strike(life, m, v, t.element)
			elseif class == "ranger" then
				strike(life, m, v, t.element)
				for _, q in list or {} do
					strike(life, q.m, v, t.element)
				end
			elseif class == "tanker" then
				for _, q in near(me, t.radius, 8) do
					if not q.m.boss then
						H.push(q.m, me, { knock = 34 })
					end
				end
				local h = player.Character:FindFirstChildOfClass("Humanoid")
				if h then
					X.barrier(player, h.MaxHealth * v, t.last)
				end
			else
				heal(player, st, H.playersIn(me, t.radius), v)
				for _, r in H.npcAlliesIn(me, t.radius) do
					H.healNpc(r, v)
				end
			end
		end)
	end
	local function toll(player: any, life: any, t: any, v: number, st: any, m: any?)
		local now = os.clock()
		if (st.cd or 0) > now then
			return
		end
		st.cd = now + t.cd
		st.n = (if now - (st.at or 0) > 9 then 0 else st.n or 0) + 1
		st.at = now
		if st.n >= t.need then
			st.n = 0
			ring(player, life, t, v, st, m)
		else
			draw("toll", player, t, { n = st.n })
			say(player, t, st.n)
		end
	end

	-- ── ISAURA: the drop ──
	local function grow(player: any, life: any, t: any, v: number, st: any, m: any, by: number)
		local now = os.clock()
		local mp = alive(m) and H.monsterPos(m)
		if not mp or (st.cd or 0) > now then
			return
		end
		st.cd = now + 0.12
		st.drops = st.drops or setmetatable({}, { __mode = "k" })
		local d = st.drops[m]
		if not d or d.untilT < now then
			d = { n = 0 }
			st.drops[m] = d
		end
		d.n += by
		d.untilT = now + t.last
		if d.n < t.need then
			draw("drop", player, t, { at = mp, on = m.model, n = d.n, left = t.last })
			return
		end
		st.drops[m] = nil
		draw("fall", player, t, { at = mp, on = m.model, radius = t.radius })
		say(player, t)
		later(player, 0.3, function()
			local at = H.monsterPos(m) or mp
			if t.radius and t.class == "mage" then
				for _, q in near(at, t.radius, 8) do
					strike(life, q.m, v, t.element)
				end
			elseif t.class == "healer" then
				strike(life, m, t.hit, t.element)
				-- (whoever near you is worst off)
				local root = rootOf(player)
				local worst, least = nil, 0.995
				for _, p in root and H.playersIn(root.Position, t.radius) or {} do
					local k = p.hum.Health / math.max(1, p.hum.MaxHealth)
					if k > 0 and k < least then
						worst, least = p, k
					end
				end
				if worst then
					heal(player, st, { worst }, v)
				end
			else
				strike(life, m, v, t.element)
				if t.slow and alive(m) then
					H.slow(m, 0.55, t.slow)
				end
			end
		end)
	end

	-- ── MARROWEN: the seed ──
	local function sow(player: any, life: any, t: any, v: number, st: any, at: Vector3?)
		local now = os.clock()
		if not at or (st.cd or 0) > now then
			return
		end
		st.cd = now + t.cd
		draw("sow", player, t, { at = floorAt(at), radius = t.radius, wait = t.wait })
		say(player, t)
		later(player, t.wait, function()
			for _, q in near(at, t.radius + 1, 8) do
				strike(life, q.m, v, t.element)
				if t.slow and alive(q.m) then
					H.slow(q.m, 0.4, t.slow)
				end
			end
			if t.share then
				heal(player, st, H.playersIn(at, t.radius), t.share)
			end
		end)
	end

	-- ── SAVERNE: the water ──
	local function high(st: any): boolean
		return st ~= nil and (st.tide or 0) > os.clock()
	end
	local function rise(player: any, life: any, t: any, v: number, st: any, m: any?)
		local now = os.clock()
		if high(st) then
			local mp = alive(m) and H.monsterPos(m)
			if t.class == "ranger" and mp and (st.wave or 0) <= now then
				-- (over the foe it struck, and on to the next one)
				st.wave = now + t.cd
				local on = near(mp, t.reach, 1, m)[1]
				draw("wave", player, t, { at = mp, to = on and on.p or nil })
				later(player, 0.18, function()
					strike(life, m, v, t.element)
					if on then
						strike(life, on.m, v, t.element)
					end
				end)
			end
			return
		end
		if (st.cd or 0) > now then
			return
		end
		st.cd = now + 0.1
		st.n = (if now - (st.at or 0) > 8 then 0 else st.n or 0) + 1
		st.at = now
		if st.n >= t.need then
			st.n, st.tide = 0, now + t.last
			draw("tide", player, t, { left = t.last })
			say(player, t)
		elseif st.n % 3 == 0 then
			draw("water", player, t, { n = st.n / 3 })
		end
	end

	-- ── what the fight says ──
	function X.landed(player: any, life: any, m: any, o: any)
		base.landed(player, life, m, o)
		local t, v, st = mine(player, life)
		if not t or not o.first or m.rival then
			return
		end
		local lord, class = t.regal, t.class
		if lord == "corrow" then
			if o.last then
				toll(player, life, t, v, st, m)
			end
		elseif lord == "isaura" then
			local root, mp = rootOf(player), H.monsterPos(m)
			local twice = (t.dash and (st.dashUntil or 0) > os.clock()) or (t.from and root and mp and (mp - root.Position).Magnitude >= t.from)
			grow(player, life, t, v, st, m, if twice then 2 else 1)
		elseif lord == "marrowen" then
			if (class == "fighter" and o.last) or (class == "ranger" and o.crit) then
				sow(player, life, t, v, st, H.monsterPos(m))
			end
		else
			rise(player, life, t, v, st, m)
		end
	end
	function X.moved(player: any, life: any, m: any, o: any)
		base.moved(player, life, m, o)
		local t, v, st = mine(player, life)
		if not t or m.rival then
			return
		end
		local lord, class = t.regal, t.class
		if lord == "corrow" then
			toll(player, life, t, v, st, m)
		elseif lord == "isaura" then
			grow(player, life, t, v, st, m, if class == "mage" then 2 else 1)
		elseif lord == "marrowen" then
			if class == "mage" or (class == "ranger" and o.crit) then
				sow(player, life, t, v, st, H.monsterPos(m))
			end
		else
			rise(player, life, t, v, st, m)
		end
	end
	function X.dashed(player: any, life: any)
		base.dashed(player, life)
		local t, v, st = mine(player, life)
		if not t then
			return
		end
		if t.dash then
			st.dashUntil = os.clock() + t.dash
		elseif t.regal == "marrowen" and t.class == "assassin" then
			local root = rootOf(player)
			sow(player, life, t, v, st, root and root.Position)
		end
	end
	function X.struck(player: any, life: any, m: any, amount: number): number
		local t, v, st = mine(player, life)
		if t and t.class == "tanker" then
			if t.regal == "saverne" then
				if high(st) then
					amount *= 1 - v
				else
					rise(player, life, t, v, st)
				end
			elseif alive(m) then
				if t.regal == "isaura" then
					grow(player, life, t, v, st, m, 1)
				elseif t.regal == "marrowen" then
					sow(player, life, t, v, st, H.monsterPos(m))
				end
			end
		end
		return base.struck(player, life, m, amount)
	end
	function X.healed(healer: any, life: any, p: any, over: number)
		base.healed(healer, life, p, over)
		local t, v, st = mine(healer, life)
		if not t or t.class ~= "healer" or st.busy then
			return
		end
		local root = rootOf(healer)
		if not root then
			return
		end
		if t.regal == "corrow" then
			toll(healer, life, t, v, st)
		elseif t.regal == "isaura" then
			local q = near(root.Position, 40, 1)[1]
			if q then
				grow(healer, life, t, v, st, q.m, 1)
			end
		elseif t.regal == "marrowen" then
			local at = p.root or (p.player and rootOf(p.player)) or root
			sow(healer, life, t, v, st, at.Position)
		else
			rise(healer, life, t, v, st)
		end
	end

	-- ── high tide, for whoever stands in it ──
	local function tide(player: any, life: any, class: string): (number, any)
		local t, v, st = mine(player, life)
		if t and t.regal == "saverne" and t.class == class and high(st) then
			return v, st
		end
		return 0, nil
	end
	function X.moment(player: any, life: any): number
		return base.moment(player, life) + (tide(player, life, "fighter"))
	end
	function X.swing(player: any, life: any, o: any): any?
		local out = base.swing(player, life, o)
		local v = tide(player, life, "assassin")
		if v > 0 then
			out = out or {}
			out.edge, out.behind = (out.edge or 0) + v, true
		end
		return out
	end
	function X.cast(player: any, life: any, ab: any, slot: string, aim: any)
		base.cast(player, life, ab, slot, aim)
		local v = tide(player, life, "mage")
		local mana = v > 0 and H.mana(player)
		if mana then
			mana.cur = math.min(mana.max, mana.cur + mana.max * v)
			H.showMana(player)
		end
	end
	function X.healMore(healer: any, life: any, p: any, share: number?): (number, number?)
		local more, less = base.healMore(healer, life, p, share)
		return more * (1 + (tide(healer, life, "healer"))), less
	end
	G.strike, G.high = strike, high -- (tests)
	return G
end

return Gifts
