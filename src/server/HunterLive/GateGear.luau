--[[
	WHAT THE GATE ARMS AND THE GATE CLOTHES DO IN A FIGHT (Hunter/WeaponsGate TRAITS, Hunter/WearablesGate ACTS;
	server/HunterLive/init.luau). It stands in front of the passives, the ways and the powers (Traits, Ways,
	GatePowers): it has the same functions as they do and asks them first.

		local G = GateGear.install(H, X)      H: init's PW.playHelpers; X: PW.traits
		G.step(now)                           the clock (four times a second)

	Everything it does itself is a share of one plain blow of the wearer's (H.unit) through H.hurt, under the
	same ceiling as any blow, and a drawing of its own: fx "gear" { how, player, at | from, to, ... }
	(client/GearFx). What a weapon has gathered stands on the character for everybody to see it move
	(client/WeaponShift): GearOpen (the shears), GearGrow (the book's pages), GearWind (the bow's turns),
	GearFlames (the candles over a head).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GateGear = {}

function GateGear.install(H: any, X: any): any
	local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Wear = require(Hunter:WaitForChild("Wearables")) :: any
	local ACTS = (require(Hunter:WaitForChild("WearablesGate")) :: any).ACTS
	local More = require(script.Parent:WaitForChild("GateGearMore")) :: any
	local G: any = {}
	local base: any = table.clone(X)
	local V = Vector3.new
	local worn: any = setmetatable({}, { __mode = "k" }) -- [player] = what their clothes are doing
	local jellies: any = setmetatable({}, { __mode = "k" }) -- [whoever was healed] = { untilT, by, life, v, cd }
	local FAR = 60

	local function rootOf(player: any): (any, any)
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		return if root and h and h.Health > 0 then root else nil, h
	end
	local function v3t(p: Vector3): any
		return { x = p.X, y = p.Y, z = p.Z }
	end
	local function draw(how: string, player: any, d: any)
		d.how, d.player = how, player.UserId
		for _, k in { "at", "from", "to" } do
			if typeof(d[k]) == "Vector3" then
				d[k] = v3t(d[k])
			end
		end
		H.fx("gear", d)
	end
	local function mark(player: any, name: string, value: any)
		local ch = player.Character
		if ch and ch:GetAttribute(name) ~= value then
			ch:SetAttribute(name, value)
		end
	end
	local function say(player: any, t: any, n: number?)
		local ch = player.Character
		if ch then
			ch:SetAttribute("TraitName", t.name)
			ch:SetAttribute("TraitStacks", n or 0)
			ch:SetAttribute("TraitCount", (tonumber(ch:GetAttribute("TraitCount")) or 0) + 1)
		end
	end
	local function alive(m: any): boolean
		return m ~= nil and m.hum ~= nil and m.hum.Health > 0 and not m.rival
	end
	local function strike(life: any, m: any, share: number, element: string?)
		if alive(m) and share > 0 then
			H.hurt(m, H.unit(life) * share, life, false, true, element)
		end
	end
	-- the nearest foes to a point, the nearest first
	local function near(at: Vector3, range: number, most: number, skip: any?): { any }
		local list = {}
		for _, m in H.monstersIn(at, range) do
			local p = H.monsterPos(m)
			if m ~= skip and alive(m) and p then
				table.insert(list, { m = m, d = (p - at).Magnitude })
			end
		end
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		local out = {}
		for i = 1, math.min(most, #list) do
			out[i] = list[i].m
		end
		return out
	end
	local function later(player: any, t: number, f: () -> ())
		task.delay(t, function()
			if rootOf(player) then
				f()
			end
		end)
	end
	-- the passive in hand, if it is one of these
	local function mine(player: any, life: any): (any, number, any)
		local t, v, st = X.of(player, life)
		if t and t.gate then
			return t, v, st
		end
		return nil, 0, nil
	end
	-- the place a Hunter is in: its own Gate, or the street
	local function placeOf(player: any): any
		local w = H.walking[player]
		return w and w.dungeon or "street"
	end

	-- ── what they wear ──
	local function clothes(player: any): any
		local c = worn[player]
		if not c then
			c = { n = 0, at = {}, acts = {}, fight = -100 }
			worn[player] = c
		end
		return c
	end
	-- an act they wear, ready again: true once every so many seconds
	local function ready(c: any, id: string, now: number): boolean
		local a = ACTS[id]
		if not c.acts[id] or (c.at[id] or 0) > now then
			return false
		end
		c.at[id] = now + (a.every or 0)
		return true
	end
	-- what they are striking: the last foe a blow of theirs landed on, or the nearest one
	local function target(c: any, at: Vector3, range: number): (any, Vector3?)
		local m = c.foe
		local p = alive(m) and H.monsterPos(m)
		if p and (p - at).Magnitude < range then
			return m, p
		end
		m = near(at, range, 1)[1]
		return m, m and H.monsterPos(m)
	end

	-- ── the rest of them, each a small table of its own (server/HunterLive/GateGearMore) ──
	local ARMS, CLOTHES = More.install({
		H = H, ACTS = ACTS, draw = draw, mark = mark, say = say, alive = alive, strike = strike, near = near, later = later, rootOf = rootOf, ready = ready, place = placeOf,
		size = function(m: any): number
			return math.clamp(m.def and tonumber(m.def.size) or 3, 2, 9)
		end,
		trait = function(player: any): any
			local life = H.lifeOf(player)
			return life and (mine(player, life))
		end,
	})
	require(script.Parent:WaitForChild("CarnivalGear")).install({ H = H, draw = draw, say = say, alive = alive, strike = strike, near = near, later = later }, ARMS)
	G.ARMS, G.CLOTHES = ARMS, CLOTHES
	local function what(player: any, life: any, c: any, now: number, t: any, v: number, st: any): any
		local root = rootOf(player)
		return { player = player, life = life, now = now, t = t, v = v, st = st, c = c, root = root, at = if root then root.Position else Vector3.zero }
	end
	-- something happened: the weapon hears of it, then whatever set is whole
	local function tell(name: string, player: any, life: any, ...: any)
		local c = clothes(player)
		local t, v, st = mine(player, life)
		local arm = t and ARMS[t.id]
		local e = nil
		if arm and arm[name] and not st.busy then
			e = what(player, life, c, os.clock(), t, v, st)
			arm[name](e, ...)
		end
		for id in c.acts do
			local a = CLOTHES[id]
			if a and a[name] then
				e = e or what(player, life, c, os.clock(), t, v, st)
				a[name](e, ...)
			end
		end
	end
	-- (a blow on them: each may take something off it)
	local function soften(player: any, life: any, m: any, mp: Vector3, amount: number): number
		local c = clothes(player)
		local t, v, st = mine(player, life)
		local e = what(player, life, c, os.clock(), t, v, st)
		local arm = t and ARMS[t.id]
		if arm and arm.struck then
			amount = arm.struck(e, m, mp, amount) or amount
		end
		for id in c.acts do
			local a = CLOTHES[id]
			if a and a.struck then
				amount = a.struck(e, m, mp, amount) or amount
			end
		end
		return amount
	end
	local SHOWN = { "GearOpen", "GearGrow", "GearWind", "GearFlames", "GearMoon" }

	-- ── the clock ──
	function G.step(now: number)
		if now < (G.nextAt or 0) then
			return
		end
		G.nextAt = now + 0.25
		for player in H.walking do
			local root = rootOf(player)
			local life = root and H.lifeOf(player)
			if not root or not life then
				continue
			end
			local at = root.Position
			local c = clothes(player)
			-- (what they have on: read again every second, so a piece put on works at once)
			if now >= (c.readAt or 0) then
				c.readAt = now + 1
				local had = c.acts
				c.acts = {}
				for _, id in Wear.acts(life) do
					c.acts[id] = true
				end
				for id in c.acts do
					if had[id] == nil and ACTS[id] and ACTS[id].every then
						c.at[id] = now + math.min(2, ACTS[id].every)
					end
				end
				if had.stars and not c.acts.stars then
					c.stars = 0
					mark(player, "GearStars", nil)
				end
			end
			local went = if c.was then (V(at.X, 0, at.Z) - V(c.was.X, 0, c.was.Z)).Magnitude else 9
			c.was = at
			c.still = if went < 0.6 then (c.still or 0) + 1 else 0
			local fighting = now - c.fight < 5
			if fighting and next(c.acts) ~= nil then
				if ready(c, "storm", now) then
					local m, p = target(c, at, 45)
					if m and p then
						draw("storm", player, { from = at + V(0, 9, 0), to = p })
						later(player, 0.22, function()
							strike(life, m, ACTS.storm.v, "lightning")
						end)
					else
						c.at.storm = now + 0.5
					end
				end
				-- (the small companions that go and do it themselves: ACTS' `who`)
				for id in c.acts do
					local a = ACTS[id]
					if a and a.who and ready(c, id, now) then
						local m, p = target(c, at, 34)
						if m and p then
							draw(id, player, { from = at + V(0, 2, 0), to = p })
							later(player, 0.42, function()
								strike(life, m, a.v, a.el)
							end)
						else
							c.at[id] = now + 0.5
						end
					end
				end
				if c.acts.snail and c.still >= 3 and ready(c, "snail", now) then
					if now - (c.snailAt or -10) > 4 then
						c.snailAt = now
						draw("snail", player, { at = at, radius = 8 })
					end
					for _, m in H.monstersIn(at, 9) do
						if alive(m) then
							H.slow(m, 1 - ACTS.snail.v, 1.3)
						end
					end
				end
			end
			-- the weapon in hand
			local t, v, st = mine(player, life)
			if c.shown and (not t or c.shown ~= st.id) then
				c.shown = nil
				for _, name in SHOWN do
					mark(player, name, nil)
				end
			end
			for id in c.acts do
				local a = CLOTHES[id]
				if a and a.tick then
					a.tick(what(player, life, c, now, t, v, st))
				end
			end
			if not t then
				continue
			end
			c.shown = st.id
			local arm = ARMS[t.id]
			if arm then
				if arm.tick then
					arm.tick(what(player, life, c, now, t, v, st))
				end
				continue
			end
			if t.id == "wound" then
				if c.still == 0 then
					st.windAt = now
				elseif (st.n or 0) < t.most and now - (st.windAt or now) >= t.each then
					st.windAt = now
					st.n = (st.n or 0) + 1
					mark(player, "GearWind", st.n)
					draw("wind", player, { at = at, n = st.n })
				end
			elseif t.id == "snip" then
				if st.open and now > (st.openUntil or 0) then
					st.open = nil
				end
				mark(player, "GearOpen", if st.open then 1 else 0)
			elseif t.id == "notes" then
				if st.place ~= placeOf(player) then
					st.place, st.had, st.n = placeOf(player), {}, 0
				end
				mark(player, "GearGrow", st.n or 0)
			elseif t.id == "candles" then
				mark(player, "GearFlames", st.n or 0)
			elseif t.id == "gravelight" and st.lights then
				for i = #st.lights, 1, -1 do
					local l = st.lights[i]
					if now > l.untilT then
						table.remove(st.lights, i)
					elseif now < (st.dashUntil or 0) and (V(l.at.X, 0, l.at.Z) - V(at.X, 0, at.Z)).Magnitude < t.radius then
						table.remove(st.lights, i)
						st.lit = now + 6
						local mana = H.mana(player)
						if mana then
							mana.cur = math.min(mana.max, mana.cur + mana.max * t.mp)
							H.showMana(player)
						end
						draw("lightTaken", player, { at = l.at, id = l.id })
						say(player, t)
					end
				end
			elseif t.id == "fairyring" and st.ring then
				local r = st.ring
				if now > r.untilT then
					st.ring = nil
				elseif now >= r.nextT then
					r.nextT = now + 1
					for i, m in H.monstersIn(r.at, t.radius) do
						if i <= 8 and alive(m) then
							H.slow(m, 0.6, 1.2)
							strike(life, m, v, "venom")
						end
					end
				end
			end
		end
	end

	-- ── a blow begins ──
	function X.moment(player: any, life: any): number
		local n = base.moment(player, life)
		local t, v, st = mine(player, life)
		if t and t.id == "notes" and st.place == placeOf(player) then
			n += v * (st.n or 0)
		end
		return n
	end
	function X.swing(player: any, life: any, o: any): any?
		local out = base.swing(player, life, o)
		local t, v, st = mine(player, life)
		if not t then
			return out
		end
		local now = os.clock()
		if t.id == "stagrush" and (st.dashUntil or 0) > now and (st.cd or 0) <= now then
			st.dashUntil, st.cd = 0, now + t.cd
			st.rush = now + 1.2
		elseif t.id == "gravelight" and (st.lit or 0) > now then
			st.lit = 0
			out = out or {}
			out.edge, out.behind = (out.edge or 0) + v, true
			say(player, t)
		elseif t.id == "doors" then
			st.n = (st.n or 0) + 1
			if st.n >= t.every then
				st.n, st.door = 0, now + 1.4
				out = out or {}
				out.behind = true
			end
		elseif t.id == "wound" and (st.n or 0) > 0 then
			local n = st.n
			st.n, st.windAt = 0, now
			mark(player, "GearWind", 0)
			say(player, t, n)
			for i = 1, n do
				later(player, (tonumber(o.wind) or 0.3) + 0.09 * i, function()
					local root = rootOf(player)
					local look = root.CFrame.LookVector
					-- (what stands in front: the nearest to the line of the shot)
					local best, bd, bp = nil, 1e9, nil
					for _, m in H.monstersIn(root.Position, t.range) do
						local p = H.monsterPos(m)
						local off = p and p - root.Position
						if alive(m) and off and off.Magnitude > 0.1 and off.Unit:Dot(look) > 0.55 then
							local d = off.Magnitude * (1.6 - off.Unit:Dot(look))
							if d < bd then
								best, bd, bp = m, d, p
							end
						end
					end
					local to = bp or root.Position + look * 40
					draw("bolts", player, { from = root.Position + V(0, 0.8, 0), to = to, n = i })
					if best then
						later(player, 0.12, function()
							strike(life, best, v, "lightning")
						end)
					end
				end)
			end
		end
		return out
	end

	-- ── a blow landed ──
	function X.landed(player: any, life: any, m: any, o: any)
		base.landed(player, life, m, o)
		if m.rival then
			return
		end
		local now = os.clock()
		local c = clothes(player)
		c.foe, c.fight = m, now
		local mp = H.monsterPos(m)
		-- the Night Post: every fifth is sent on
		if o.first and c.acts.night_post and mp then
			c.n += 1
			if c.n >= ACTS.night_post.count then
				local to = near(mp, 30, 1, m)[1]
				local tp = to and H.monsterPos(to)
				if to and tp then
					c.n = 0
					draw("post", player, { from = mp, to = tp })
					later(player, 0.45, function()
						strike(life, to, ACTS.night_post.v, "wind")
					end)
				end
			end
		end
		if mp then
			More.landed(player, m, o, mp, now)
			tell("landed", player, life, m, o, mp)
		end
		local t, v, st = mine(player, life)
		if not t or not mp then
			return
		end
		local root = rootOf(player)
		if t.id == "stagrush" and (st.rush or 0) > now and root then
			st.rush = 0
			local way = V(mp.X - root.Position.X, 0, mp.Z - root.Position.Z)
			way = if way.Magnitude > 0.1 then way.Unit else root.CFrame.LookVector
			local n = 0
			for _, x in H.monstersIn(root.Position + way * t.reach * 0.6, t.reach) do
				local p = H.monsterPos(x)
				if alive(x) and p and n < 6 then
					local off = V(p.X - root.Position.X, 0, p.Z - root.Position.Z)
					if x == m or off:Dot(way) > 0 and (off - way * off:Dot(way)).Magnitude < 6 then
						n += 1
						strike(life, x, v, "wind")
						if not x.boss and alive(x) then
							H.push(x, root.Position - way * 6, { knock = 46 })
						end
					end
				end
			end
			draw("rush", player, { from = root.Position, to = root.Position + way * (t.reach + 7) })
			say(player, t)
		elseif t.id == "doors" and (st.door or 0) > now and o.first then
			st.door = 0
			local from = if root then root.Position else mp
			draw("door", player, { from = from, at = mp, size = math.clamp((m.def and m.def.size or 3), 2, 9) })
			strike(life, m, v, "void")
			say(player, t)
		end
		if not o.last or not o.first then
			return
		end
		if t.id == "anchor" and o.heavy and (st.cd or 0) <= now then
			st.cd = now + t.cd
			H.slow(m, if m.boss or m.mid then 0.45 else 0.02, v)
			for _, x in near(mp, t.reach, 6, m) do
				if not x.boss then
					H.push(x, mp, { pull = true })
					H.slow(x, 0.6, 1.2)
				end
			end
			draw("anchor", player, { at = mp, left = v, from = if root then root.Position else mp })
			say(player, t)
		elseif t.id == "snip" then
			if o.heavy then
				st.open, st.openUntil = true, now + t.last
				mark(player, "GearOpen", 1)
				say(player, t)
			elseif st.open and now <= (st.openUntil or 0) then
				st.open = nil
				mark(player, "GearOpen", 0)
				local low = m.hum.Health < m.hum.MaxHealth * t.low
				strike(life, m, v * (if low then 1.5 else 1), "void")
				draw("snip", player, { at = mp, from = if root then root.Position else mp, big = low })
				say(player, t)
			end
		end
	end

	-- ── moves, dashes, what falls ──
	function X.moved(player: any, life: any, m: any, o: any)
		base.moved(player, life, m, o)
		if not m.rival then
			local c = clothes(player)
			c.foe, c.fight = m, os.clock()
			local mp = H.monsterPos(m)
			if mp then
				tell("moved", player, life, m, o or {}, mp)
			end
		end
	end
	function X.dashed(player: any, life: any)
		base.dashed(player, life)
		local t, _, st = mine(player, life)
		if t and (t.id == "stagrush" or t.id == "gravelight") then
			st.dashUntil = os.clock() + (t.last and t.id == "stagrush" and t.last or 1)
		end
		tell("dashed", player, life)
	end
	function X.killed(player: any, life: any, m: any)
		base.killed(player, life, m)
		local t, _, st = mine(player, life)
		if not t then
			return
		end
		local now = os.clock()
		if t.id == "notes" then
			if st.place ~= placeOf(player) then
				st.place, st.had, st.n = placeOf(player), {}, 0
			end
			local kind = tostring(m.kind or (m.def and m.def.name) or "?")
			if not st.had[kind] and st.n < t.most then
				st.had[kind] = true
				st.n += 1
				mark(player, "GearGrow", st.n)
				local root = rootOf(player)
				if root then
					draw("page", player, { at = root.Position, n = st.n })
				end
				say(player, t, st.n)
			end
		elseif t.id == "gravelight" then
			local body = m.model and m.model.PrimaryPart
			local at = body and body.CFrame.Position
			if at then
				st.lights = st.lights or {}
				if #st.lights >= t.most then
					draw("lightTaken", player, { at = st.lights[1].at, id = st.lights[1].id, out = true })
					table.remove(st.lights, 1)
				end
				st.nth = (st.nth or 0) + 1
				table.insert(st.lights, { at = at, id = st.nth, untilT = now + t.last })
				draw("light", player, { at = at, id = st.nth, left = t.last })
			end
		end
	end

	-- ── what comes at them ──
	function X.struck(player: any, life: any, m: any, amount: number): number
		local out = base.struck(player, life, m, amount)
		local now = os.clock()
		local root = rootOf(player)
		local mp = alive(m) and H.monsterPos(m)
		if not root or not mp then
			return out
		end
		local c = clothes(player)
		c.fight = now
		if ready(c, "hive", now) then
			draw("bees", player, { from = root.Position + V(0, 1, 0), to = mp })
			later(player, 0.4, function()
				strike(life, m, ACTS.hive.v, "venom")
			end)
		end
		local j = jellies[player]
		if j then
			if now > j.untilT then
				jellies[player] = nil
			elseif (j.cd or 0) <= now then
				j.cd = now + j.t.cd
				draw("sting", j.by, { from = root.Position + V(1.8, 2.6, 0), to = mp, on = player.UserId })
				strike(j.life, m, j.v, "lightning")
				H.slow(m, 0.6, 1.5)
			end
		end
		return soften(player, life, m, mp, out)
	end

	-- ── healing ──
	function X.healed(healer: any, life: any, p: any, over: number)
		base.healed(healer, life, p, over)
		local t, v, st = mine(healer, life)
		if st and st.busy then
			return
		end
		local now = os.clock()
		local root = p.root or (p.player and rootOf(p.player)) or rootOf(healer)
		if not root then
			return
		end
		tell("healed", healer, life, p, root.CFrame.Position)
		if not t then
			return
		end
		if t.id == "candles" and (st.cd or 0) <= now then
			st.cd = now + t.cd
			st.n = (st.n or 0) + 1
			if st.n < t.most then
				mark(healer, "GearFlames", st.n)
				say(healer, t, st.n)
				return
			end
			st.n = 0
			mark(healer, "GearFlames", 0)
			local me = rootOf(healer)
			local from = if me then me.Position else root.Position
			local list = near(from, t.range, t.most)
			for i = 1, t.most do
				local m = list[(i - 1) % math.max(1, #list) + 1]
				local mp = m and H.monsterPos(m)
				if m and mp then
					later(healer, 0.1 * i, function()
						draw("flame", healer, { from = from + V(0, 3.4, 0), to = mp, n = i })
					end)
					later(healer, 0.1 * i + 0.35, function()
						strike(life, m, v, "fire")
					end)
				end
			end
			-- (this warmth lights no candle of its own)
			st.busy = true
			pcall(function()
				for _, q in H.playersIn(from, 24) do
					H.healPlayer(q, t.share)
				end
				for _, r in H.npcAlliesIn(from, 24) do
					H.healNpc(r, t.share)
				end
			end)
			st.busy = nil
			draw("warm", healer, { at = from, radius = 24 })
			say(healer, t)
		elseif t.id == "fairyring" and (st.cd or 0) <= now then
			st.cd = now + t.cd
			local at = root.CFrame.Position
			st.ring = { at = at, untilT = now + t.last, nextT = now + 0.6 }
			draw("ring", healer, { at = at, radius = t.radius, left = t.last })
			say(healer, t)
		elseif t.id == "drift" and p.player then
			local j = jellies[p.player]
			local new = not j or now > j.untilT
			jellies[p.player] = { untilT = now + t.last, by = healer, life = life, v = v, t = t, cd = if new then 0 else j.cd }
			if new or j.untilT - now < t.last - 1.5 then
				draw("jelly", healer, { at = root.CFrame.Position, on = p.player.UserId, left = t.last })
				if new then
					say(healer, t)
				end
			end
		end
	end
	function X.clear(player: any)
		base.clear(player)
		worn[player], jellies[player], More.hymns[player] = nil, nil, nil
	end
	return G
end

return GateGear
