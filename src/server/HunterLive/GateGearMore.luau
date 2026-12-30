--[[
	MORE OF WHAT THE GATE ARMS AND CLOTHES DO (Hunter/WeaponsGate TRAITS, Hunter/WearablesGate ACTS): one small
	table of functions for each, asked by server/HunterLive/GateGear when something happens to its wearer.

		local ARMS, CLOTHES = More.install(K)     K: GateGear's own helpers
		ARMS[trait id]  = { tick, swing, landed, moved, dashed, killed, struck, healed }
		CLOTHES[act id] = { tick, landed, dashed, struck, healed }

	`e` is what they are all given: { player, life, now, t (the passive), v (its number), st (its running state),
	c (what this Hunter's clothes know: the last foe, the last blow), root, at }. The same rules as GateGear: a
	share of one plain blow of the wearer's, through H.hurt, and a drawing of its own (client/GearFxMore).
]]
local More = {}

function More.install(K: any): (any, any)
	local H, ACTS = K.H, K.ACTS
	local draw, mark, say, alive, strike, near, later, rootOf = K.draw, K.mark, K.say, K.alive, K.strike, K.near, K.later, K.rootOf
	local V = Vector3.new
	local ARMS: any, CLOTHES: any = {}, {}
	local OPEN, GROW = "GearOpen", "GearGrow"

	local function flat(v: Vector3, other: Vector3): Vector3
		local f = V(v.X, 0, v.Z)
		return if f.Magnitude > 0.1 then f.Unit else other
	end
	local function heavy(m: any): boolean
		return m.boss == true or m.mid == true
	end
	-- held where it stands: a boss only walks slower
	local function hold(m: any, seconds: number)
		H.slow(m, if heavy(m) then 0.5 else 0.02, seconds)
	end
	-- the foes along a line, its first ones first
	local function along(from: Vector3, to: Vector3, wide: number, most: number): { any }
		local way = V(to.X - from.X, 0, to.Z - from.Z)
		local long = way.Magnitude
		if long < 0.1 then
			return {}
		end
		way = way.Unit
		local list = {}
		for _, m in H.monstersIn(from + way * long / 2, long / 2 + wide) do
			local p = alive(m) and H.monsterPos(m)
			if p then
				local off = V(p.X - from.X, 0, p.Z - from.Z)
				local d = off:Dot(way)
				if d > -1 and d < long + 1 and (off - way * d).Magnitude < wide then
					table.insert(list, { m = m, d = d })
				end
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
	local function spots(list: { any }): { any }
		local out = {}
		for _, m in list do
			local p = H.monsterPos(m)
			if p then
				table.insert(out, { x = p.X, y = p.Y, z = p.Z })
			end
		end
		return out
	end
	-- a passive that may only do its thing once every so many seconds
	local function cool(e: any, seconds: number): boolean
		if (e.st.cd or 0) > e.now then
			return false
		end
		e.st.cd = e.now + seconds
		return true
	end
	-- healing these do themselves lights nothing of their own
	local function mend(e: any, at: Vector3, radius: number, share: number, skip: any?)
		e.st.busy = true
		pcall(function()
			for _, q in H.playersIn(at, radius) do
				if q.player ~= skip then
					H.healPlayer(q, share)
				end
			end
			for _, r in H.npcAlliesIn(at, radius) do
				H.healNpc(r, share)
			end
		end)
		e.st.busy = nil
	end

	-- ══ THE ARMS ══
	-- C: a heavy string is still raining when it's over
	ARMS.rain = {
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if not (o.last and o.first and o.heavy and e.root) or not cool(e, 2) then
				return
			end
			local way = flat(mp - e.at, e.root.CFrame.LookVector)
			draw("rain", e.player, { from = e.at, at = mp, to = mp + way * 8 })
			say(e.player, e.t)
			for i = 0, 2 do
				later(e.player, 0.3 + 0.2 * i, function()
					local at = mp + way * (i * 4.5 - 1)
					for _, x in near(at, 5, 6) do
						strike(e.life, x, e.v, "frost")
						H.slow(x, 0.75, 1.2)
					end
				end)
			end
		end,
	}
	-- C: it counts to five
	ARMS.sums = {
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if not o.first then
				return
			end
			local st = e.st
			st.n = (st.n or 0) + 1
			mark(e.player, GROW, st.n)
			draw("tally", e.player, { at = mp, n = st.n, size = K.size(m) })
			if st.n >= e.t.count then
				st.n, st.wiped = 0, e.now + 0.5
				say(e.player, e.t)
				later(e.player, 0.18, function()
					strike(e.life, m, e.v, "holy")
				end)
			end
		end,
		tick = function(e: any)
			if (e.st.n or 0) == 0 and (e.st.wiped or 0) < e.now then
				mark(e.player, GROW, 0)
			end
		end,
	}
	-- C: every third shot brings the rest of them
	ARMS.shoal = {
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if not o.first or not e.root then
				return
			end
			e.st.n = (e.st.n or 0) + 1
			if e.st.n < e.t.count then
				return
			end
			e.st.n = 0
			local to = mp + flat(mp - e.at, e.root.CFrame.LookVector) * 12
			draw("shoal", e.player, { from = e.at, to = to })
			say(e.player, e.t)
			later(e.player, 0.35, function()
				for _, x in along(e.at, to, 4, 8) do
					strike(e.life, x, e.v, "frost")
				end
			end)
		end,
	}
	-- C: what strikes it heats it
	ARMS.heat = {
		struck = function(e: any)
			local st = e.st
			if (st.n or 0) < e.t.most and (st.hotAt or 0) <= e.now then
				st.hotAt = e.now + 0.6
				st.n = (st.n or 0) + 1
				draw("heat", e.player, { at = e.at, n = st.n })
			end
		end,
		landed = function(e: any, _m: any, o: any, mp: Vector3)
			local n = e.st.n or 0
			if not (o.last and o.first and n > 0) then
				return
			end
			e.st.n = 0
			draw("ringout", e.player, { at = mp, n = n, radius = 6 + 2 * n })
			say(e.player, e.t, n)
			for _, x in near(mp, 6 + 2 * n, 8) do
				strike(e.life, x, e.v * n, "fire")
			end
		end,
	}
	-- C: they open their wings when somebody is quick
	ARMS.wings = {
		dashed = function(e: any)
			e.st.untilT = e.now + e.t.last
			mark(e.player, OPEN, 1)
			say(e.player, e.t)
		end,
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if o.first and (e.st.untilT or 0) > e.now and cool(e, 0.4) then
				draw("moth", e.player, { from = e.at + V(0, 1, 0), to = mp })
				later(e.player, 0.35, function()
					strike(e.life, m, e.v, "void")
				end)
			end
		end,
		tick = function(e: any)
			mark(e.player, OPEN, if (e.st.untilT or 0) > e.now then 1 else 0)
		end,
	}
	-- B: the jaws: open while they are hungry
	ARMS.pinch = {
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if not (o.last and o.first) or not cool(e, e.t.cd) then
				return
			end
			mark(e.player, OPEN, 0)
			hold(m, e.t.hold)
			strike(e.life, m, e.v, "earth")
			draw("pinch", e.player, { at = mp, from = e.at, size = K.size(m), left = e.t.hold })
			say(e.player, e.t)
		end,
		tick = function(e: any)
			mark(e.player, OPEN, if (e.st.cd or 0) <= e.now then 1 else 0)
		end,
	}
	-- B: whatever it lands on breaks into colors
	local function facets(e: any, m: any, mp: Vector3)
		if not cool(e, 1.2) then
			return
		end
		local list = near(mp, 20, 5, m)
		if #list == 0 then
			list = { m }
		end
		draw("facets", e.player, { at = mp, ends = spots(list) })
		say(e.player, e.t, #list)
		later(e.player, 0.28, function()
			for _, x in list do
				strike(e.life, x, e.v, "holy")
			end
		end)
	end
	ARMS.facets = {
		moved = function(e: any, m: any, _o: any, mp: Vector3)
			facets(e, m, mp)
		end,
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if o.last and o.first and o.heavy then
				facets(e, m, mp)
			end
		end,
	}
	-- B: three lines of writing and the sentence is finished
	ARMS.ink = {
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if not (o.last and o.first) then
				return
			end
			local st = e.st
			if (st.inkAt or 0) < e.now - e.t.last then
				st.list = {}
			end
			st.list, st.inkAt = st.list or {}, e.now
			local was = st.list[#st.list]
			table.insert(st.list, { m = m, at = mp })
			draw("ink", e.player, { at = mp, from = if was then was.at else e.at, n = #st.list })
			if #st.list < e.t.count then
				return
			end
			local list, mid = st.list, Vector3.zero
			st.list = {}
			for _, x in list do
				mid += x.at / #list
			end
			say(e.player, e.t)
			later(e.player, 0.25, function()
				local hit, ends = {}, {}
				for _, x in list do
					local p = alive(x.m) and H.monsterPos(x.m)
					if p then
						table.insert(ends, { x = p.X, y = p.Y, z = p.Z })
						strike(e.life, x.m, e.v, "none")
						if not hit[x.m] and not heavy(x.m) and alive(x.m) then
							H.push(x.m, mid, { pull = true })
						end
						hit[x.m] = true
					end
				end
				draw("fullstop", e.player, { at = mid, ends = ends })
			end)
		end,
	}
	-- B: the last gate comes down in front of you
	ARMS.gatefall = {
		struck = function(e: any, m: any, mp: Vector3, amount: number): number
			if not cool(e, e.t.cd) then
				return amount
			end
			draw("gatefall", e.player, { at = mp, from = e.at, left = e.t.hold })
			say(e.player, e.t)
			hold(m, e.t.hold)
			strike(e.life, m, e.v, "earth")
			return amount * 0.5
		end,
	}
	-- B: light blows fill the boiler, a heavy one opens the valve
	ARMS.steam = {
		landed = function(e: any, m: any, o: any, mp: Vector3)
			local st = e.st
			if not o.first or not e.root then
				return
			end
			if not o.heavy then
				if (st.n or 0) < e.t.most then
					st.n = (st.n or 0) + 1
					mark(e.player, GROW, st.n)
					if st.n == e.t.most then
						draw("puff", e.player, { at = e.at, n = st.n })
					end
				end
				return
			end
			local n = st.n or 0
			if not o.last or n == 0 then
				return
			end
			st.n = 0
			mark(e.player, GROW, 0)
			local way = flat(mp - e.at, e.root.CFrame.LookVector)
			draw("steam", e.player, { from = e.at, to = e.at + way * (9 + n * 1.6), n = n })
			say(e.player, e.t, n)
			for _, x in along(e.at, e.at + way * (9 + n * 1.6), 5, 8) do
				strike(e.life, x, e.v * n / e.t.most, "fire")
				if not heavy(x) and alive(x) then
					H.push(x, e.at, { knock = 14 + n * 6 })
				end
			end
		end,
		tick = function(e: any)
			mark(e.player, GROW, e.st.n or 0)
		end,
	}
	-- B: five rings, and then it blooms
	ARMS.bloom = {
		healed = function(e: any, _p: any, at: Vector3)
			if not cool(e, 0.5) then
				return
			end
			local st = e.st
			st.n = (st.n or 0) + 1
			if st.n <= e.t.most then
				mark(e.player, GROW, st.n)
				if st.n == e.t.most then
					say(e.player, e.t, st.n)
				end
				return
			end
			st.n = 0
			mark(e.player, GROW, 0)
			draw("bloom", e.player, { at = at, radius = e.t.radius })
			say(e.player, e.t)
			mend(e, at, e.t.radius, e.t.share)
			for _, x in near(at, e.t.radius, 8) do
				strike(e.life, x, e.v, "holy")
			end
		end,
		tick = function(e: any)
			mark(e.player, GROW, e.st.n or 0)
		end,
	}
	-- B: what is thrown comes home
	ARMS.fall = {
		landed = function(e: any, _m: any, o: any, mp: Vector3)
			if not o.first then
				return
			end
			e.st.n = (e.st.n or 0) + 1
			if e.st.n < e.t.count then
				return
			end
			e.st.n = 0
			draw("fall", e.player, { from = mp, to = e.at })
			say(e.player, e.t)
			later(e.player, 0.4, function()
				for _, x in along(mp + flat(mp - e.at, V(0, 0, 1)) * 2, e.at, 5, 8) do
					strike(e.life, x, e.v, "wind")
				end
			end)
		end,
	}
	-- A: somebody is home
	ARMS.shutter = {
		dashed = function(e: any)
			if not e.root or not cool(e, e.t.cd) then
				return
			end
			local at = e.at
			draw("shutter", e.player, { at = at, left = 1.3 })
			say(e.player, e.t)
			later(e.player, 0.7, function()
				local list = near(at, e.t.radius, 5)
				if #list > 0 then
					draw("hands", e.player, { at = at, ends = spots(list) })
				end
				for _, x in list do
					strike(e.life, x, e.v, "void")
					H.slow(x, 0.5, 1.2)
				end
			end)
		end,
	}
	-- A: blow by blow it gets rounder
	ARMS.moon = {
		landed = function(e: any, _m: any, o: any, mp: Vector3)
			if not o.first then
				return
			end
			local st = e.st
			st.n = math.min(e.t.count, (st.n or 0) + 1)
			if o.last and st.n >= e.t.count then
				st.n = 0
				draw("moonfall", e.player, { at = mp, from = e.at })
				say(e.player, e.t)
				later(e.player, 0.35, function()
					for _, x in near(mp, 13, 8) do
						strike(e.life, x, e.v, "holy")
					end
				end)
			end
			mark(e.player, "GearMoon", st.n)
		end,
		tick = function(e: any)
			mark(e.player, "GearMoon", e.st.n or 0)
		end,
	}
	-- A: half a bridge looks for the other half
	ARMS.span = {
		tick = function(e: any)
			local st = e.st
			if e.now < (st.nextT or 0) then
				return
			end
			st.nextT = e.now + 0.5
			local best, bd, both = nil, e.t.range, false
			for _, q in H.playersIn(e.at, e.t.range) do
				local r = q.player ~= e.player and rootOf(q.player)
				if r then
					local other = K.trait(q.player)
					local pair = other ~= nil and other.id == "span"
					local d = (r.Position - e.at).Magnitude
					if d > 4 and (pair and not both or pair == both and d < bd) then
						best, bd, both = { p = r.Position, id = q.player.UserId, player = q.player }, d, pair
					end
				end
			end
			if not best then
				for _, r in H.npcAlliesIn(e.at, e.t.range) do
					local body = r.root or (r.model and r.model.PrimaryPart)
					local p = body and body.CFrame.Position
					local d = p and (p - e.at).Magnitude or 0
					if p and d > 4 and d < bd then
						best, bd = { p = p }, d
					end
				end
			end
			if not best or e.now - e.c.fight > 5 then
				return
			end
			if (st.drawT or 0) <= e.now then
				st.drawT = e.now + 1
				draw("span", e.player, { from = e.at, to = best.p, on = best.id, both = both or nil })
				if both and (st.saidT or 0) < e.now then
					st.saidT = e.now + 12
					say(e.player, e.t)
				end
			end
			for _, x in along(e.at, best.p, 3.4, 6) do
				strike(e.life, x, e.v * (if both then 1 else 0.5), "earth")
				H.slow(x, 0.75, 0.8)
			end
			if both and H.addGuard then
				H.addGuard(e.player, 0.86, 0.9)
			end
		end,
	}
	-- A: whoever is mended carries the tune (carried out by HYMN below, on whoever has it)
	local hymns: any = setmetatable({}, { __mode = "k" })
	More.hymns = hymns
	ARMS.hymn = {
		healed = function(e: any, p: any, at: Vector3)
			if not p.player then
				return
			end
			local was = hymns[p.player]
			if was and was.n > 1 and e.now < was.untilT then
				return
			end
			hymns[p.player] = { n = e.t.count, untilT = e.now + e.t.last, by = e.player, life = e.life, v = e.v }
			draw("hymn", e.player, { at = at, on = p.player.UserId })
			say(e.player, e.t)
		end,
	}
	-- any blow of whoever has the tune
	function More.landed(player: any, m: any, o: any, mp: Vector3, now: number)
		local h = hymns[player]
		if not h or not o.first or (h.cd or 0) > now then
			return
		end
		if now > h.untilT or h.n <= 0 then
			hymns[player] = nil
			return
		end
		h.cd = now + 0.25
		h.n -= 1
		draw("chord", h.by, { at = mp, on = player.UserId, n = 3 - h.n })
		strike(h.life, m, h.v, "holy")
	end
	-- A: it's nearly that time
	ARMS.noon = {
		tick = function(e: any)
			local st = e.st
			if (st.untilT or 0) > e.now then
				if e.now < (st.nextT or 0) then
					return
				end
				st.nextT, st.k = e.now + 0.5, (st.k or 0) + 1
				for _, x in near(st.at, e.t.radius, 8) do
					strike(e.life, x, e.v / 6, "fire")
				end
				if st.k % 2 == 0 then
					mend(e, st.at, e.t.radius, e.t.share)
				end
			elseif e.now - e.c.fight < 5 and (st.cd or 0) <= e.now then
				st.cd, st.untilT, st.k, st.at = e.now + e.t.every, e.now + 3, 0, e.at
				st.nextT = e.now + 0.5
				draw("noon", e.player, { at = e.at, radius = e.t.radius, left = 3.2 })
				say(e.player, e.t)
			end
		end,
	}
	-- A: one foe's clock stops, and what happened to it meanwhile happens
	local function halt(e: any, m: any, o: any, mp: Vector3)
		local st = e.st
		if st.held then
			if st.held.m == m then
				st.held.sum += tonumber(o.amount) or 0
			end
		elseif (o.last and o.first and o.heavy or o.ab) and cool(e, e.t.cd) then
			st.held = { m = m, untilT = e.now + e.t.hold, sum = 0 }
			hold(m, e.t.hold)
			draw("stop", e.player, { at = mp, left = e.t.hold, size = K.size(m) })
			say(e.player, e.t)
		end
	end
	ARMS.halt = {
		landed = halt,
		moved = halt,
		tick = function(e: any)
			local h = e.st.held
			if h and e.now >= h.untilT then
				e.st.held = nil
				local p = alive(h.m) and H.monsterPos(h.m)
				if p then
					-- (never more than three blows' worth, whatever landed in it)
					strike(e.life, h.m, math.clamp(h.sum / math.max(1, H.unit(e.life)) * e.v, 0.4, 3), "void")
					draw("ticktock", e.player, { at = p, size = K.size(h.m) })
				end
			end
		end,
	}
	-- A: the light string pulls, the heavy one comes
	ARMS.tide = {
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if not (o.last and o.first and e.root) then
				return
			end
			local st = e.st
			local key = if o.heavy then "waveAt" else "pullAt"
			if (st[key] or 0) > e.now then
				return
			end
			st[key] = e.now + 1.5
			say(e.player, e.t)
			if o.heavy then
				local way = flat(mp - e.at, e.root.CFrame.LookVector)
				local from, to = mp - way * 5, mp + way * 11
				draw("wave", e.player, { from = from, to = to })
				later(e.player, 0.2, function()
					for _, x in along(from, to, 6, 8) do
						strike(e.life, x, e.v, "frost")
						if not heavy(x) and alive(x) then
							H.push(x, from, { knock = 30 })
						end
					end
				end)
			else
				draw("moonpull", e.player, { at = mp, radius = 12 })
				for _, x in near(mp, 12, 6, m) do
					strike(e.life, x, e.v * 0.4, "holy")
					if not heavy(x) and alive(x) then
						H.push(x, mp, { pull = true })
					end
				end
			end
		end,
	}
	-- S: one notch for every great thing: 1, 5, 15, 40, 100 and 250 of them, for good
	local NOTCHES = { 1, 5, 15, 40, 100, 250 }
	local function notches(e: any): number
		local n, bosses = 0, if H.record then H.record(e.player, "bosses") else 0
		for i, need in NOTCHES do
			if bosses >= need then
				n = i
			end
		end
		return n
	end
	ARMS.tally = {
		tick = function(e: any)
			if e.now < (e.st.readAt or 0) then
				return
			end
			e.st.readAt = e.now + 2
			local n = notches(e)
			if e.st.had and n > e.st.had then
				draw("notch", e.player, { at = e.at, n = n })
				say(e.player, e.t, n)
			end
			e.st.had = n
			mark(e.player, GROW, n)
		end,
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if not (o.last and o.first and o.heavy) then
				return
			end
			local n = e.st.had or notches(e)
			if n == 0 or not cool(e, 1) then
				return
			end
			draw("notches", e.player, { at = mp, from = e.at, n = n, size = K.size(m) })
			say(e.player, e.t, n)
			for i = 1, n do
				later(e.player, 0.08 + 0.07 * i, function()
					strike(e.life, m, e.v, "none")
				end)
			end
		end,
	}
	-- S: down it comes, and whoever is on your side may stand on it
	ARMS.lowered = {
		landed = function(e: any, _m: any, o: any, mp: Vector3)
			local st = e.st
			if not (o.last and o.first and e.root) then
				return
			end
			if not o.heavy then
				if (st.untilT or 0) > e.now then
					st.untilT = 0
					mark(e.player, OPEN, 0)
				end
				return
			end
			if not cool(e, e.t.cd) then
				return
			end
			st.untilT = e.now + e.t.last
			mark(e.player, OPEN, 1)
			local way = flat(mp - e.at, e.root.CFrame.LookVector)
			local from, to = e.at + way * 2, e.at + way * 24
			draw("bridge", e.player, { from = from, to = to, left = e.t.last })
			say(e.player, e.t)
			later(e.player, 0.3, function()
				for _, x in along(from, to, 4.5, 10) do
					strike(e.life, x, e.v, "earth")
					if alive(x) then
						hold(x, 1.1)
					end
				end
			end)
			st.road = { from = from, to = to, nextT = e.now + 0.5 }
		end,
		tick = function(e: any)
			local st = e.st
			local on = (st.untilT or 0) > e.now
			mark(e.player, OPEN, if on then 1 else 0)
			if on and st.road and e.now >= st.road.nextT and H.addGuard then
				st.road.nextT = e.now + 0.5
				local a, b = st.road.from, st.road.to
				local way = V(b.X - a.X, 0, b.Z - a.Z)
				for _, q in H.playersIn(a:Lerp(b, 0.5), way.Magnitude / 2 + 4) do
					local r = rootOf(q.player)
					local off = r and V(r.Position.X - a.X, 0, r.Position.Z - a.Z)
					if off and (off - way.Unit * off:Dot(way.Unit)).Magnitude < 5 then
						H.addGuard(q.player, 0.85, 0.9)
					end
				end
			end
		end,
	}
	-- S: it took, all of it
	ARMS.twigs = {
		healed = function(e: any, p: any, at: Vector3)
			local st = e.st
			if st.where ~= K.place(e.player) then
				st.where, st.n = K.place(e.player), 0
			end
			if not cool(e, 0.7) then
				return
			end
			if (st.n or 0) < e.t.most then
				st.n = (st.n or 0) + 1
				mark(e.player, GROW, st.n)
				if st.n == e.t.most then
					say(e.player, e.t, st.n)
				end
			end
			-- (a leaf for whoever else is hurt the most)
			local best, low = nil, 0.985
			for _, q in H.playersIn(at, 34) do
				local h = q.hum
				if q.player ~= p.player and h and h.Health > 0 and h.Health / h.MaxHealth < low then
					best, low = q, h.Health / h.MaxHealth
				end
			end
			if best then
				local r = best.root or rootOf(best.player)
				draw("leaf", e.player, { from = at, to = if r then r.CFrame.Position else at, on = best.player and best.player.UserId, n = st.n })
				st.busy = true
				pcall(H.healPlayer, best, e.v * st.n)
				st.busy = nil
			else
				draw("leaf", e.player, { from = e.at, to = at, n = st.n })
			end
		end,
		tick = function(e: any)
			if e.st.where ~= K.place(e.player) then
				e.st.where, e.st.n = K.place(e.player), 0
			end
			mark(e.player, GROW, e.st.n or 0)
		end,
	}

	-- ══ THE CLOTHES ══
	-- the old diver's air: when it's bad, there is a bubble round you
	CLOTHES.diver = {
		struck = function(e: any, _m: any, _mp: Vector3, amount: number): number
			local c = e.c
			if (c.bubble or 0) > e.now then
				return amount * 0.4
			end
			local _, h = rootOf(e.player)
			if h and h.Health - amount < h.MaxHealth * 0.35 and K.ready(c, "diver", e.now) then
				c.bubble = e.now + 4
				draw("bubble", e.player, { at = e.at, on = e.player.UserId, left = 4 })
				return amount * 0.4
			end
			return amount
		end,
		tick = function(e: any)
			local c = e.c
			if c.bubble and e.now >= c.bubble then
				c.bubble = nil
				draw("pop", e.player, { at = e.at, radius = 11 })
				for _, x in near(e.at, 11, 8) do
					strike(e.life, x, ACTS.diver.v, "frost")
					if not heavy(x) and alive(x) then
						H.push(x, e.at, { knock = 34 })
					end
				end
			end
		end,
	}
	-- somebody's garden: it comes up where somebody was looked after
	CLOTHES.garden = {
		healed = function(e: any, _p: any, at: Vector3)
			if K.ready(e.c, "garden", e.now) then
				e.c.garden = { at = at, untilT = e.now + 6, nextT = e.now + 1 }
				draw("garden", e.player, { at = at, radius = 8, left = 6 })
			end
		end,
		tick = function(e: any)
			local g = e.c.garden
			if not g then
				return
			end
			if e.now > g.untilT then
				e.c.garden = nil
			elseif e.now >= g.nextT then
				g.nextT = e.now + 1
				mend({ st = e.st or {} }, g.at, 8, ACTS.garden.v)
				for _, x in near(g.at, 8, 8) do
					H.slow(x, 0.7, 1.2)
				end
			end
		end,
	}
	-- the puppeteer leaves somebody in your place
	CLOTHES.puppet = {
		dashed = function(e: any)
			if not e.root or e.now - e.c.fight > 6 or not K.ready(e.c, "puppet", e.now) then
				return
			end
			local at = e.at
			draw("puppet", e.player, { at = at, left = 1.2 })
			if H.lure then
				for _, x in near(at, 14, 6) do
					if not heavy(x) then
						H.lure(x, at, 1.2)
					end
				end
			end
			later(e.player, 1.2, function()
				for _, x in near(at, 9, 8) do
					strike(e.life, x, ACTS.puppet.v, "void")
				end
			end)
		end,
	}
	-- the forge crew: ten blows and it rings
	CLOTHES.forge = {
		landed = function(e: any, _m: any, o: any, _mp: Vector3)
			if not o.first then
				return
			end
			local c = e.c
			c.heat = (c.heat or 0) + 1
			if c.heat == 5 then
				draw("heat", e.player, { at = e.at, n = 2 })
			elseif c.heat >= ACTS.forge.count then
				c.heat = 0
				draw("sparks", e.player, { at = e.at, radius = 11 })
				for _, x in near(e.at, 11, 8) do
					strike(e.life, x, ACTS.forge.v, "fire")
				end
			end
		end,
	}
	-- Lowharbor's black glass: twelve blows, and the floor taps back. Three quick, one late
	CLOTHES.tap = {
		landed = function(e: any, _m: any, o: any, mp: Vector3)
			if not o.first then
				return
			end
			local c = e.c
			c.taps = (c.taps or 0) + 1
			if c.taps >= ACTS.tap.count then
				c.taps = 0
				for i, after in { 0, 0.3, 0.6, 1.2 } do
					later(e.player, after, function()
						draw("tap", e.player, { at = mp, n = i, radius = 10 })
						for _, x in near(mp, 10, 8) do
							strike(e.life, x, ACTS.tap.v, "fire")
						end
					end)
				end
			end
		end,
	}
	-- the long winter: every eighth blow and it stands still
	CLOTHES.winter = {
		landed = function(e: any, m: any, o: any, mp: Vector3)
			if not o.first then
				return
			end
			local c = e.c
			c.cold = (c.cold or 0) + 1
			if c.cold >= ACTS.winter.count then
				c.cold = 0
				draw("freeze", e.player, { at = mp, left = 1.3, size = K.size(m) })
				strike(e.life, m, ACTS.winter.v, "frost")
				if alive(m) then
					hold(m, 1.3)
				end
			end
		end,
	}
	-- seven stars, and then they fall
	CLOTHES.stars = {
		landed = function(e: any, _m: any, o: any, mp: Vector3)
			if not o.first or not o.crit then
				return
			end
			local c = e.c
			c.stars = (c.stars or 0) + 1
			if c.stars >= ACTS.stars.count then
				c.stars = 0
				local list = near(mp, 26, 7)
				if #list > 0 then
					local ends = {}
					for i = 1, 7 do
						ends[i] = list[(i - 1) % #list + 1]
					end
					draw("starfall", e.player, { from = e.at + V(0, 8, 0), ends = spots(ends) })
					for i, x in ends do
						later(e.player, 0.3 + 0.07 * i, function()
							strike(e.life, x, ACTS.stars.v, "holy")
						end)
					end
				end
			end
			mark(e.player, "GearStars", c.stars)
		end,
		tick = function(e: any)
			mark(e.player, "GearStars", e.c.stars or 0)
		end,
	}
	return ARMS, CLOTHES
end

return More
