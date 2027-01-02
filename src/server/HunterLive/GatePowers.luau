--[[
	A POWER FOR THIS GATE, CARRIED OUT (Hunter/GatePowers has the list and the words).

	It listens where the weapons' passives and the classes' ways do (server/HunterLive/Traits, Ways):
	swing, landed, cost, cast, moved, killed, slipped, dashed, struck, lethal, healed. It stands in
	front of them, so the fight itself asks one thing only, and it never changes when a blow lands.
	What a power strikes with goes through the same hurt as every proc: no crit, never sets itself off.

		local G = GatePowers.install(H, X, S)     H: init's PW.playHelpers; X: PW.traits (wrapped)
		G.start(inst, player)      they came in: the first three to pick from
		G.cleared(inst, room, on)  a hall is done (on: who stands): the next pick, if one is due
		G.pick(player, i) -> boolean, string?
		G.step(inst, now)          the clock: sparks, shields, a pick nobody made
		G.waiting(inst) -> boolean somebody is still choosing (the first hall holds for them, HOLD at most)
		G.has(inst, id)            did anyone take this deal?
		G.bossHp(inst)             how much more Health its boss gets for them (Hard and Extreme answer)
		G.view(player) -> { have = { { id, level, kept } }, open = { { id, level, pair, kept } }?, n, most }?
		G.stop(player)
		G.hold(player) -> run?     G.give(player, run)     they lost the connection, and are back

	The client is told { power = view }. On the character, for the HUD: Pow_<id> = how many it holds now
	(sparks, stacks), PowerOrbs. What is seen of it: fx "power" { how, ... } (client/PowerFx) and "proc".
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GatePowers = {}
GatePowers.TUNE = {
	HOLD = 9, -- seconds the first hall waits for whoever is still reading
	LATE = 45, -- a pick left lying is made for them after this
	FOES = 1.3, -- Full House: so many times as many
	-- what the Gate gives back for each power (the boss's Health): nothing on Easy and Normal
	ANSWER = { hard = 0.03, extreme = 0.06 },
}

function GatePowers.install(H: any, X: any, S: any): any
	local P = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("GatePowers")) :: any
	local T = GatePowers.TUNE
	local G: any = { P = P }
	local V = Vector3.new
	local runs: any = setmetatable({}, { __mode = "k" }) -- [player] = { inst, have, lv, st, open, ... }
	local base: any = table.clone(X)
	local rng = Random.new()
	G.rng = rng

	local function rootOf(player: any): (any, any)
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		return if root and h and h.Health > 0 then root else nil, h
	end
	-- this Hunter's run, while they really are in that Gate
	local function runOf(player: any): any
		local r = player and runs[player]
		if not r then
			return nil
		end
		if r.inst.done or r.inst.players[player] == nil or H.walking[player] == nil then
			return nil
		end
		return r
	end
	G.runOf = runOf
	-- a power they have -> its number, its running state
	local function has(r: any, id: string): (number?, any)
		local lv = r and r.lv[id]
		if not lv then
			return nil, nil
		end
		local st = r.st[id]
		if not st then
			st = {}
			r.st[id] = st
		end
		return P.v(P.byId[id], lv), st
	end
	local function count(player: any, id: string, n: number?)
		local ch = player.Character
		if ch then
			ch:SetAttribute("Pow_" .. id, n)
		end
	end
	local function draw(how: string, player: any, d: any)
		d.how, d.player = how, player.UserId
		H.fx("power", d)
	end
	local function v3t(p: Vector3): any
		return { x = p.X, y = p.Y, z = p.Z }
	end
	local function strike(life: any, m: any, blows: number, element: string?)
		if m and m.hum and m.hum.Health > 0 and not m.rival then
			-- (a plain blow is 1.3 of the unit on average: Hunter/Scaling)
			H.hurt(m, H.unit(life) * 1.3 * blows, life, false, true, element)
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
	local function mend(player: any, share: number)
		local _, h = rootOf(player)
		if h and h.Health > 0 then
			h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * share)
		end
	end
	local function mana(player: any, share: number)
		local m = H.mana(player)
		if m then
			m.cur = math.min(m.max, m.cur + m.max * share)
			H.showMana(player)
		end
	end
	-- (this Hunter still in the same run a moment later)
	local function later(player: any, r: any, t: number, fn: () -> ())
		task.delay(t, function()
			if runs[player] == r and runOf(player) and (rootOf(player)) then
				fn()
			end
		end)
	end
	-- the floor under someone standing
	local function feet(root: any): Vector3
		return root.Position - V(0, 3, 0)
	end

	-- ── picking ──
	function G.view(player: any): any
		local r = runs[player]
		if not r then
			return nil
		end
		local have = {}
		for _, id in r.order do
			table.insert(have, { id = id, level = r.lv[id], kept = table.find(r.kept, id) ~= nil or nil })
		end
		local open = nil
		if r.open then
			open = {}
			for i, id in r.open do
				local lv, pair = P.after(r.have, id, r.kept)
				open[i] = { id = id, level = lv, pair = pair or nil, kept = table.find(r.kept, id) ~= nil or nil }
			end
		end
		return { have = have, open = open, n = #r.have + (if r.open then 1 else 0), most = P.most(r.inst.rank), by = r.openAt and r.openAt + T.LATE or nil }
	end
	local function tell(player: any)
		H.tell(player, { power = G.view(player) or { have = {} } })
	end
	-- (what would do nothing for them: an ultimate they haven't got, a potion there is none of)
	local function useless(player: any, r: any): any
		local none: any = {}
		local ch = player.Character
		local w = H.walking[player]
		local bar = S and S.slots and S.slots(player) or nil
		for _, e in { { "stars", "G" }, { "wall", "T" }, { "quake", "R" }, { "fork", "E" } } do
			if bar and not bar[e[2]] then
				none[e[1]] = true
			end
		end
		if not w or (w.potions or 0) < 1 or not ch then
			none.fast = true
		end
		if r.inst.game or (r.inst.at or 1) >= #r.inst.rooms or G.has(r.inst, "game") then
			none.game = true
		end
		if G.has(r.inst, "crowd") then
			none.crowd = true
		end
		return none
	end
	local function offer(player: any, r: any)
		if r.open or #r.have >= P.most(r.inst.rank) then
			return
		end
		local w = H.walking[player]
		local life = H.lifeOf(player)
		local sh = life and H.sheetOf(life)
		local list = P.roll({ class = sh and sh.class, have = r.have, kept = r.kept, rng = G.rng, nth = #r.have + 1, none = useless(player, r) })
		if #list < 2 or not w then
			return
		end
		r.open, r.openAt = list, os.clock()
		tell(player)
	end
	local function relevel(r: any)
		r.lv, r.order = {}, {}
		-- (what they keep for life first, then this Gate's own)
		for _, all in { r.kept, r.have } do
			for _, id in all do
				if not r.lv[id] then
					table.insert(r.order, id)
					r.lv[id] = P.level(r.have, id, r.kept)
				end
			end
		end
	end
	function G.start(inst: any, player: any)
		if not inst.powers then
			return
		end
		local r = runs[player]
		if not r or r.inst ~= inst then
			G.stop(player)
			r = { inst = inst, have = {}, kept = {}, lv = {}, order = {}, st = {}, hurtAt = os.clock() }
			runs[player] = r
			-- (HunterLive/KeepPower: theirs in every Gate)
			if S and S.kept then
				r.kept = S.kept(player) or {}
			end
			relevel(r)
		end
		-- (a life's first Gate has none, and its second asks one thing at a time: a pick comes with a cleared hall)
		if not inst.fresh and P.due(inst.rank, 0, #r.have) then
			offer(player, r)
		end
		tell(player)
	end
	function G.cleared(inst: any, _room: any, on: { any })
		if not inst.powers then
			return
		end
		inst.powersCleared = (inst.powersCleared or 0) + 1
		for _, player in on do
			local r = runs[player]
			if r and r.inst == inst then
				if r.st.hunger then
					r.st.hunger.n = 0
					count(player, "hunger", 0)
				end
				if P.due(inst.rank, inst.powersCleared, #r.have + (if r.open then 1 else 0)) and #inst.rooms > (inst.at or 1) then
					-- (a move has just opened and a stone one stands there to try it on, DungeonLesson: first that,
					-- then the cards. Both at once were two things to read in the same breath)
					local les = inst.lesson
					if les and les.stone and les.who and les.who[player] then
						if r.open then
							G.pick(player, 1) -- (three from the way in, left lying a whole hall: the first of them)
						end
						r.wait = os.clock()
					else
						offer(player, r)
					end
				end
			end
		end
	end
	function G.pick(player: any, i: number): (boolean, string?)
		local r = runOf(player)
		if not r or not r.open then
			return false, "There is nothing to pick right now."
		end
		local id = r.open[i]
		if not id then
			return false, "Pick one of the three."
		end
		r.open, r.openAt = nil, nil
		table.insert(r.have, id)
		relevel(r)
		local root = rootOf(player)
		local p = P.byId[id]
		if id == "fast" then
			local w = H.walking[player]
			if w then
				w.potions = 0
				if player.Character then
					player.Character:SetAttribute("Potions", 0)
				end
			end
		end
		if p.deal then
			r.inst.deals = r.inst.deals or {}
			r.inst.deals[id] = true
		end
		if root then
			draw("take", player, { at = v3t(root.Position), kind = p.kind, level = r.lv[id] })
		end
		tell(player)
		return true
	end
	function G.waiting(inst: any): boolean
		if not inst.powers then
			return false
		end
		for player in inst.players do
			local r = runs[player]
			if r and r.inst == inst and r.open and #r.have == 0 and os.clock() - r.openAt < T.HOLD and runOf(player) then
				return true
			end
		end
		return false
	end
	-- no potions for them in here (the deal's price)
	function G.dry(player: any): boolean
		local r = runOf(player)
		return r ~= nil and r.lv.fast ~= nil
	end
	function G.has(inst: any, id: string): boolean
		return inst.deals ~= nil and inst.deals[id] == true
	end
	function G.foes(inst: any): number
		return if G.has(inst, "crowd") then T.FOES else 1
	end
	function G.bossHp(inst: any): number
		if not inst.powers then
			return 1
		end
		local n, people = 0, 0
		for player in inst.players do
			local r = runs[player]
			if r and r.inst == inst then
				people += 1
				n += #r.have + #r.kept * P.HALF
			end
		end
		local mode = inst.foe and inst.foe.id
		local each = (T.ANSWER :: any)[mode or ""] or 0
		return (1 + each * n / math.max(1, people)) * (if G.has(inst, "game") then 1.25 else 1)
	end
	-- (the Gate is done: a pick nobody made goes from the screen)
	function G.over(inst: any)
		for player, r in runs do
			if r.inst == inst and r.open then
				r.open, r.openAt = nil, nil
				tell(player)
			end
		end
	end
	function G.stop(player: any)
		local r = runs[player]
		if not r then
			return
		end
		runs[player] = nil
		local ch = player.Character
		if ch then
			for _, p in P.LIST do
				if ch:GetAttribute("Pow_" .. p.id) ~= nil then
					ch:SetAttribute("Pow_" .. p.id, nil)
				end
			end
		end
		H.tell(player, { power = { have = {} } })
	end

	-- (their connection went: what they had in here waits with their place in it, GateSeats)
	function G.hold(player: any): any
		local r = runs[player]
		runs[player] = nil
		return r
	end
	function G.give(player: any, r: any)
		if not r or r.inst.done then
			return
		end
		runs[player] = r
		r.hurtAt = os.clock()
		if r.open then
			r.openAt = os.clock()
		end
		tell(player)
	end

	-- ── the clock ──
	function G.step(inst: any, now: number)
		if not inst.powers or now < (inst.powersAt or 0) then
			return
		end
		inst.powersAt = now + 0.2
		for player in inst.players do
			local r = runs[player]
			if not r or r.inst ~= inst or not runOf(player) then
				continue
			end
			if r.wait and not (inst.lesson and inst.lesson.stone) then
				-- (the stone fell a moment ago: a breath to see it)
				r.gone = r.gone or now
				if now - r.gone > 1.1 then
					r.wait, r.gone = nil, nil
					if not r.open and not inst.done then
						offer(player, r)
					end
				end
			end
			-- (left lying: the first of the three)
			if r.open and now - r.openAt > T.LATE then
				G.pick(player, 1)
			end
			local root, h = rootOf(player)
			local life = root and H.lifeOf(player)
			if not root or not life then
				continue
			end
			local v, st = has(r, "orbs")
			if v and (st.n or 0) > 0 and (st.cd or 0) <= now then
				local m = near(root.Position, 19, 1)[1]
				if m then
					st.cd = now + 0.32
					st.n -= 1
					count(player, "orbs", st.n)
					strike(life, m, v, "lightning")
					H.procFx("chain", "lightning", 3, player, root.Position + V(0, 1, 0), H.monsterPos(m) or root.Position)
				end
			end
			v, st = has(r, "charge")
			if v and not st.full then
				local at = V(root.Position.X, 0, root.Position.Z)
				local went = if st.at then (at - st.at).Magnitude else 0
				st.at = at
				-- (walking counts, being thrown or carried off doesn't)
				st.run = if went < 14 then (st.run or 0) + went else st.run or 0
				if st.run >= 42 then
					st.full, st.run = true, 0
					count(player, "charge", 1)
				end
			end
			v, st = has(r, "calm")
			if v and not st.full and now - r.hurtAt >= 5 then
				st.full = true
				count(player, "calm", 1)
			end
			v, st = has(r, "shell")
			if v and (st.next or 0) <= now then
				st.next = now + 10
				X.barrier(player, h.MaxHealth * v, 9.5, { name = P.byId.shell.name, share = 0.8, radius = 11 }, life)
			end
		end
	end

	-- ── a blow ──
	function X.moment(player: any, life: any): number
		local n = base.moment(player, life)
		local r = runOf(player)
		if not r then
			return n
		end
		local v, st = has(r, "fever")
		if v then
			n += v * (st.n or 0)
		end
		v, st = has(r, "hunger")
		if v then
			n += v * (st.n or 0)
		end
		n += (has(r, "glass") or 0) + (has(r, "fast") or 0)
		return n
	end
	function X.swing(player: any, life: any, o: any): any?
		local out = base.swing(player, life, o)
		local r = runOf(player)
		local v, st = has(r, "charge")
		if v and st.full then
			st.full, st.hitBy = false, os.clock() + 1.2
			count(player, "charge", 0)
			out = out or {}
			out.edge = (out.edge or 0) + v
		end
		return out
	end
	function X.edge(player: any, life: any, m: any, dist: number?): number
		local n = base.edge(player, life, m, dist)
		local r = runOf(player)
		local v = has(r, "freeze")
		if v then
			local now = os.clock()
			if (m.frozenUntil or 0) > now or (m.slowUntil or 0) > now then
				n += v
			end
		end
		return n
	end
	function X.landed(player: any, life: any, m: any, o: any)
		base.landed(player, life, m, o)
		local r = runOf(player)
		if not r or m.rival then
			return
		end
		local now = os.clock()
		local mp = H.monsterPos(m)
		if not mp then
			return
		end
		if o.first then
			local v, st = has(r, "bolt")
			if v then
				st.n = (st.n or 0) + 1
				if st.n >= 5 then
					st.n = 0
					local list, each = near(mp, 18, 2, m), v -- (v is the next power's a line further down)
					table.insert(list, 1, m)
					for i, x in list do
						local at = H.monsterPos(x)
						later(player, r, 0.06 * i, function()
							strike(life, x, each, "lightning")
						end)
						if at then
							draw("bolt", player, { at = v3t(at), wait = 0.06 * (i - 1) })
						end
					end
				end
				count(player, "bolt", st.n)
			end
			v, st = has(r, "fever")
			if v then
				st.n = math.min(20, (st.n or 0) + 1)
				count(player, "fever", st.n)
			end
			v, st = has(r, "charge")
			if v and (st.hitBy or 0) > now then
				st.hitBy = 0
				for _, x in near(mp, 18, 2, m) do
					strike(life, x, 0.6 * (1 + v), "lightning")
					H.procFx("chain", "lightning", 4, player, mp, H.monsterPos(x) or mp)
				end
			end
		end
		if o.crit then
			local v = has(r, "freeze")
			if v and (m.powFrozen or 0) <= now then
				m.powFrozen = now + 4
				if m.boss or m.mid then
					H.slow(m, 0.6, 1.6)
				else
					H.stun(m, 1)
				end
				m.frozenUntil = math.max(m.frozenUntil or 0, now + (if m.boss or m.mid then 0.4 else 1))
				draw("freeze", player, { at = v3t(mp), radius = math.clamp((m.def and m.def.size or 3) * 0.7, 2, 9) })
			end
		end
		if not o.last or o.flail then
			return
		end
		local v = has(r, "ember")
		if v and (m.powLit or 0) <= now then
			m.powLit = now + 1.5
			H.burn(m, H.unit(life) * 1.3 * v / 3, player, life, "fire")
			H.procFx("mark", "fire", 3, player, mp)
		end
		if not o.first then
			return
		end
		v = has(r, "wide")
		if v then
			local n = 0
			for _, x in near(mp, 14, 6, m) do
				n += 1
				H.hurt(x, (o.amount or 0) * v, life, false, true, o.element)
			end
			if n > 0 then
				draw("wide", player, { at = v3t(mp), radius = 14 })
			end
		end
		local st: any
		v, st = has(r, "mend")
		if v and (st.cd or 0) <= now then
			st.cd = now + 1
			mend(player, v)
		end
		v, st = has(r, "shards")
		if v then
			st.n = (st.n or 0) + 1
			if st.n >= 3 then
				st.n = 0
				local root, each = rootOf(player), v
				if root then
					draw("shards", player, { at = v3t(root.Position), radius = 17 })
					later(player, r, 0.16, function()
						for _, x in near(root.Position, 17, 8) do
							strike(life, x, each, "frost")
							H.slow(x, 0.7, 1.2)
						end
					end)
				end
			end
			count(player, "shards", st.n)
		end
	end

	-- ── a move ──
	function X.cost(player: any, life: any, ab: any, slot: string): (number, number, number)
		local cost, moment, soon = base.cost(player, life, ab, slot)
		local r = runOf(player)
		if not r then
			return cost, moment, soon
		end
		local v, st = has(r, "spring")
		if v then
			soon = 1 - (1 - soon) * (1 - v)
		end
		v, st = has(r, "calm")
		if v and st.full then
			cost, moment = 0, moment + v
		end
		return cost, moment, soon
	end
	function X.cast(player: any, life: any, ab: any, slot: string, aim: any)
		base.cast(player, life, ab, slot, aim)
		local r = runOf(player)
		if not r then
			return
		end
		r.slot = r.slot or {}
		r.slot[ab.id] = slot
		r.cast = (r.cast or 0) + 1
		local v, st = has(r, "calm")
		if v and st.full then
			st.full, r.hurtAt = false, os.clock()
			count(player, "calm", 0)
		end
		v, st = has(r, "orbs")
		if v then
			st.n = math.min(6, (st.n or 0) + 2)
			count(player, "orbs", st.n)
		end
		local root = rootOf(player)
		if not root then
			return
		end
		v = has(r, "wall")
		if v and slot == "T" then
			for _, p in H.playersIn(root.Position, 24) do
				if p.player and p.hum then
					X.barrier(p.player, p.hum.MaxHealth * v, 7)
				end
			end
			for _, a in H.npcAlliesIn(root.Position, 24) do
				H.guardNpc(a, 1 - v * 2, 7)
			end
		end
		v = has(r, "stars")
		if v and slot == "G" then
			local at, each = H.aimPoint(aim, root.Position, root.CFrame.LookVector, 60), v
			later(player, r, (ab.cast or 0) + 1.3, function()
				local mid = V(at.X, root.Position.Y, at.Z)
				for i = 1, 5 do
					later(player, r, 0.16 * i, function()
						local list = near(mid, 34, 5)
						if #list == 0 then
							list = near(root.Position, 34, 5)
						end
						local x = list[(i - 1) % math.max(1, #list) + 1]
						local down = x and H.monsterPos(x) or mid + V(math.cos(i * 1.3) * 9, 0, math.sin(i * 1.3) * 9)
						draw("star", player, { at = v3t(down), fall = 0.42 })
						later(player, r, 0.42, function()
							for _, m in near(down, 7, 5) do
								strike(life, m, each, "fire")
							end
						end)
					end)
				end
			end)
		end
	end
	function X.moved(player: any, life: any, m: any, o: any)
		base.moved(player, life, m, o)
		local r = runOf(player)
		if not r or m.rival then
			return
		end
		local slot = r.slot and r.slot[o.ab.id]
		local mp = H.monsterPos(m)
		if not slot or not mp then
			return
		end
		local v, st = has(r, "twice")
		if v and slot == "Q" and (o.amount or 0) > 0 then
			local hit = o.amount * v
			later(player, r, 0.42, function()
				if m.hum.Health > 0 then
					H.hurt(m, hit, life, false, true, o.ab.element)
					local at = H.monsterPos(m)
					if at and os.clock() - (m.powEcho or 0) > 0.3 then
						m.powEcho = os.clock()
						H.procFx("echo", o.ab.element, 4, player, at)
					end
				end
			end)
		end
		v, st = has(r, "fork")
		if v and slot == "E" and st.cast ~= r.cast then
			st.cast = r.cast
			for _, x in near(mp, 26, 3, m) do
				H.hurt(x, (o.amount or 0) * v, life, false, true, o.ab.element)
				H.procFx("chain", o.ab.element, 4, player, mp, H.monsterPos(x) or mp)
			end
		end
		v, st = has(r, "quake")
		if v and slot == "R" and st.cast ~= r.cast then
			st.cast = r.cast
			local each = v
			draw("quake", player, { at = v3t(mp), radius = 16 })
			later(player, r, 0.12, function()
				for _, x in near(mp, 16, 10) do
					strike(life, x, each, "earth")
					if not x.boss then
						H.stun(x, 0.6)
					end
				end
			end)
		end
	end

	-- ── a foe finished ──
	function X.killed(player: any, life: any, m: any)
		base.killed(player, life, m)
		local r = runOf(player)
		if not r then
			return
		end
		local now = os.clock()
		local body = m.model and m.model.PrimaryPart
		local at = body and body.Position
		local v, st = has(r, "hunger")
		if v then
			st.n = math.min(10, (st.n or 0) + 1)
			count(player, "hunger", st.n)
		end
		v = has(r, "mote")
		if v and at then
			local each = v
			draw("mote", player, { at = v3t(at), fall = 0.7 })
			later(player, r, 0.7, function()
				mend(player, each)
				mana(player, each)
			end)
		end
		v, st = has(r, "pyre")
		if v and at then
			local deep = if now - (st.at or -10) < 0.9 then (st.deep or 0) + 1 else 1
			if deep <= 4 then
				st.at, st.deep = now, deep
				local each = v
				later(player, r, 0.16, function()
					draw("pyre", player, { at = v3t(at), radius = 12 })
					for _, x in near(at, 12, 8, m) do
						strike(life, x, each, "fire")
					end
				end)
			end
		end
	end

	-- ── a dash, a dodge ──
	-- everyone within `wide` of the way from a to b
	local function along(a: Vector3, b: Vector3, wide: number, most: number): { any }
		local way = b - a
		local len = math.max(0.1, way.Magnitude)
		local dir, out = way / len, {}
		for _, m in near(a:Lerp(b, 0.5), len / 2 + wide + 4, 12) do
			local mp = H.monsterPos(m)
			if mp and #out < most then
				local t = math.clamp((mp - a):Dot(dir), 0, len)
				local off = mp - (a + dir * t)
				if V(off.X, 0, off.Z).Magnitude < wide + (m.def and m.def.size or 2) * 0.4 and math.abs(off.Y) < 12 then
					table.insert(out, m)
				end
			end
		end
		return out
	end
	function X.dashed(player: any, life: any)
		base.dashed(player, life)
		local r = runOf(player)
		local root = r and rootOf(player)
		if not root or not (r.lv.trail or r.lv.ice or r.lv.cut) then
			return
		end
		local from, now = root.Position, os.clock()
		if (r.dashAt or 0) > now then
			return
		end
		r.dashAt = now + 0.35
		later(player, r, 0.24, function()
			local at = rootOf(player)
			local to = at.Position
			if (to - from).Magnitude < 3 then
				return
			end
			local v = has(r, "cut")
			if v then
				local list = along(from, to, 5, 8)
				for _, m in list do
					strike(life, m, v, "void")
				end
				draw("cut", player, { from = v3t(from), to = v3t(to) })
			end
			for _, e in { { "trail", "fire" }, { "ice", "frost" } } do
				local each = has(r, e[1])
				if each then
					draw(e[1], player, { from = v3t(from - V(0, 3, 0)), to = v3t(to - V(0, 3, 0)), left = 3 })
					for i = 0, 5 do
						later(player, r, 0.1 + i * 0.5, function()
							for _, m in along(from, to, 4.5, 8) do
								strike(life, m, each, e[2])
								if e[1] == "ice" then
									H.slow(m, 0.5, 0.8)
								end
							end
						end)
					end
				end
			end
		end)
	end
	function X.slipped(player: any, life: any)
		base.slipped(player, life)
		local r = runOf(player)
		local v, st = has(r, "mirror")
		local root = v and rootOf(player)
		if root and (st.cd or 0) <= os.clock() then
			st.cd = os.clock() + 1
			local at = root.Position
			draw("mirror", player, { at = v3t(at), look = v3t(root.CFrame.LookVector), wait = 0.55, radius = 14 })
			later(player, r, 0.55, function()
				for _, m in near(at, 14, 8) do
					strike(life, m, v, "void")
				end
			end)
		end
	end

	-- ── what comes at them ──
	function X.struck(player: any, life: any, m: any, amount: number): number
		local r = runOf(player)
		if r and r.lv.glass then
			amount *= 1.25
		end
		amount = base.struck(player, life, m, amount)
		if r and amount > 0 then
			local now = os.clock()
			r.hurtAt = now
			local v, st = has(r, "calm")
			if v and st.full then
				st.full = false
				count(player, "calm", 0)
			end
			v, st = has(r, "fever")
			if v and (st.n or 0) > 0 then
				st.n = st.n // 2
				count(player, "fever", st.n)
			end
			v, st = has(r, "thorn")
			if v and m and m.hum and (m.powThorn or 0) <= now then
				m.powThorn = now + 0.3
				local mp = H.monsterPos(m)
				strike(life, m, v, "earth")
				if mp then
					draw("thorn", player, { at = v3t(mp) })
				end
			end
		end
		return amount
	end
	function X.lethal(player: any, life: any, h: any): boolean
		if base.lethal(player, life, h) then
			return true
		end
		local r = runOf(player)
		local v, st = has(r, "notyet")
		if not v or st.used then
			return false
		end
		st.used = true
		count(player, "notyet", 0)
		h.Health = math.max(h.Health, h.MaxHealth * v)
		local w = H.walking[player]
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 1.5)
		end
		local root = rootOf(player)
		if root then
			for _, m in near(root.Position, 20, 12) do
				if not m.boss then
					H.push(m, root.Position, { knock = 46 })
					H.stun(m, 0.9)
				end
			end
			draw("notyet", player, { at = v3t(root.Position), radius = 20 })
		end
		return true
	end
	function X.healed(healer: any, life: any, p: any, over: number)
		base.healed(healer, life, p, over)
		local r = runOf(healer)
		if not r then
			return
		end
		local now = os.clock()
		local v, st = has(r, "over")
		if v and p.player and over > 0.005 then
			local more = p.hum.MaxHealth * math.min(v, over * 1.5)
			X.barrier(p.player, more, 8)
		end
		v, st = has(r, "answer")
		if v and (st.cd or 0) <= now then
			local root = p.root or (p.player and (rootOf(p.player))) or (rootOf(healer))
			local m = root and near(root.Position, 26, 1)[1]
			if m then
				st.cd = now + 0.6
				strike(life, m, v, "holy")
				H.procFx("chain", "holy", 5, healer, root.Position, H.monsterPos(m) or root.Position)
			end
		end
	end
	function X.clear(player: any)
		base.clear(player)
		local r = runs[player]
		if r and (r.inst.done or r.inst.players[player] == nil or player.Parent == nil) then
			G.stop(player)
		end
	end
	return G
end

return GatePowers
