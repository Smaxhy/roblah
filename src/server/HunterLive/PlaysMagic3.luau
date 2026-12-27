--[[
	PLAYS OF SHOT AND SPELL, ON THE SERVER: the third part (BitLeveling, ORIGINAL). Hunter/PlaysMagic3 says
	what each is. Installed by server/HunterLive/PlaysMagic with what that one made for all of them (M).

		current    a stream along the floor: it takes them along, and you run in it
		upturn     up they go; what matters is the moment they come down
		phase      keep moving: nothing touches you, what you go through is struck
		burnin     the longer your aim stays on one, the hotter
		weather    a cloud: it strikes where you strike; or it sticks to one, and spreads
		scissor    two blades of light that close
		pitfall    the floor under them: mud that sets, weight that turns over, cracks that open
		catcher    what is shot at you stops, or turns round
		overhead   it hangs there until you say so: weights, a great stone, an arrow in the sky, a burning rock
		cell       shut in: ice that closes, a ball of water you carry off, crystal that keeps your blows
		stormeye   calm where you stand, and all round it light, fire or arrows

	WHAT IS LIFTED (lift, below): only small ones leave the floor. A big one keeps its feet and pays for it
	another way: the same blow, and it is open for a while. S is server/HunterLive/PlaysBlades' own set.
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, S, flat, turn, small = T.H, T.S, T.flat, T.turn, T.small
	local V = Vector3.new
	local level, friends, quiet, open, spots = M.level, M.friends, M.quiet, M.open, M.spots

	-- ══ what these share ══════════════════════════════════════════════════════
	-- small foes taken off the floor and held there: up to about `high` in `rise` seconds, and they hang
	-- until L.fall(time), all of them at once (at the latest after `stay` more)
	local function lift(c: any, list: { any }, high: number, rise: number, stay: number): any
		local L: any = { held = {}, t = 0 }
		for i, m in list do
			local mp = small(m) and H.monsterPos(m)
			if mp then
				L.held[m] = { from = mp, high = high * (0.82 + (i * 0.37) % 0.36), y = 0, k = i }
				H.stun(m, rise + stay)
				S.limp(m, V(1, 0, 0), rise + stay)
				m.airUntil = os.clock() + rise + stay
			end
		end
		c.run(rise + stay, 0.05, function()
			L.t += 0.05
			for m, h in L.held do
				if m.hum.Health <= 0 or not m.model.PrimaryPart then
					L.held[m] = nil
					continue
				end
				if L.fell then
					local k = math.min(1, (L.t - L.fell) / L.over)
					S.move(m, h.from + V(0, h.y * (1 - k * k), 0))
					if k >= 1 then
						L.held[m] = nil
					end
				else
					local k = math.min(1, L.t / rise)
					h.y = h.high * (1 - (1 - k) * (1 - k)) + math.sin(L.t * 3 + h.k * 2) * 0.35 * k
					S.move(m, h.from + V(0, h.y, 0))
				end
			end
			return next(L.held) ~= nil
		end, function()
			for m, h in L.held do
				S.move(m, h.from)
			end
			table.clear(L.held)
		end)
		function L.fall(time: number)
			L.fell, L.over = L.t, math.max(0.05, time)
		end
		return L
	end
	M.lift = lift
	-- small foes near a crash: up off their feet
	local function throwUp(list: { any }, from: Vector3)
		for _, m in list do
			if small(m) and m.hum.Health > 0 then
				H.push(m, from, { launch = true })
				m.airUntil = os.clock() + 0.9
			end
		end
	end
	M.throwUp = throwUp

	-- ══ current: a stream along the floor ════════════════════════════════════
	function R.current(c, ab, form)
		local a, look = c.root.Position, c.look
		local len = math.max(9, H.clearDistance(a, look, ab.range))
		local b, side = a + look * len, turn(look, 1.5708)
		local lash = form == "lash"
		local way, t0, over = 1, os.clock(), false
		c.say("flow", { at = a, to = b, dir = look, left = ab.duration, width = ab.width })
		c.after(0.1, function()
			c.all(H.along(a, look, len, ab.width), if lash then 0.3 else 0.25, a)
		end)
		local function crash(at: Vector3, share: number, r: number)
			local list = H.monstersIn(at, r)
			c.all(list, share, at)
			throwUp(list, at)
			c.say("crash", { at = at, dir = look * way, radius = r, targets = T.spotsOf(list) })
		end
		local ticks, k = ab.duration / ab.tick, 0
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			k += 1
			local list = H.along(a - look * 2, look, len + 4, ab.width)
			for _, m in list do
				local mp = H.monsterPos(m)
				if not mp then
					continue
				end
				-- (along it, and in to its middle)
				local far, off = (mp - a):Dot(look), (mp - a):Dot(side)
				local to = math.clamp(far + (if way > 0 then 1.5 else -len * 0.12), 4, math.max(4, len - 1.5))
				T.put(m, V(a.X, mp.Y, a.Z) + look * to + side * off * 0.9)
				H.slow(m, 0.5, 0.35)
				if k % 2 == 0 then
					c.hit(m, (if lash then 0.45 else 0.8) / ticks, nil, true)
				end
			end
			if k % 2 == 0 then
				for _, f in friends(c, (a + b) / 2, len / 2 + 4, true) do
					if f.p and M.off(f.root.Position, a, b) < ab.width + 1.5 then
						H.addBuff(f.p.player, { speed = if lash then 1.4 else 1.55 }, 0.7)
					end
				end
			end
			if k % 4 == 0 and #list > 0 then
				c.say("bite", { at = a, targets = T.spotsOf(list) })
			end
			return true
		end, function(ok: boolean)
			if ok and lash and not over then
				c.stopWaiting()
				crash(b - look * 3, 0.3, 6.5)
			end
			over = true
			c.say("gone", { at = a })
		end)
		if lash then
			c.again(ab.duration - 0.2, "TURN IT", function()
				way = -1
				local left = math.clamp(1 - (os.clock() - t0) / ab.duration, 0, 1)
				c.say("turn", { at = b, to = a, dir = -look, left = 0.9, width = ab.width })
				-- (it never runs dry before it is back: what was still to come comes with it)
				c.after(math.min(0.85, math.max(0.3, ab.duration * left - 0.05)), function()
					if not over then
						over = true
						crash(a + look * 4, 0.4 + 0.3 * left, 8)
					end
				end)
				return false
			end)
		end
	end

	-- ══ upturn: up they go ═══════════════════════════════════════════════════
	function R.upturn(c, ab, form)
		local all, wind = form == "all", form == "wind"
		local at = if all then c.root.Position else c.smartAim(ab.range, ab.radius)
		-- (top: when the ring is shut. wait: the wind falls on them first)
		local top, high, wait = if all then 3 else 0.95, if all then 15 elseif wind then 13 else 11, if wind then 0.45 else 0
		local t0 = os.clock() + wait
		local over, L = false, nil :: any
		local first = if wind then 0.15 else 0.2
		local function up()
			local list = H.monstersIn(at, ab.radius)
			c.all(list, first, at)
			L = lift(c, list, high, if all then top else 0.6, ab.duration)
			c.say("rise", { at = at, radius = ab.radius, left = ab.duration - wait, time = top, targets = T.spotsOf(list) })
		end
		local function down(share: number, k: number, clean: boolean)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			if L then
				L.fall(0.16)
			end
			c.say("down", { at = at, radius = ab.radius, k = k, good = clean })
			c.after(0.16, function()
				local list = H.monstersIn(at, ab.radius + 1)
				for _, m in list do
					c.hit(m, share, at)
					if not small(m) then
						open(m, 1.12, 3)
					elseif clean then
						H.stun(m, 0.8)
						S.limp(m, V(1, 0, 0), 0.8)
					end
				end
				c.say("land", { at = at, radius = ab.radius, k = k, good = clean, targets = T.spotsOf(list) })
			end)
		end
		if wind then
			c.say("weigh", { at = at, radius = ab.radius, time = wait })
			c.after(0.12, function()
				for _, m in H.monstersIn(at, ab.radius) do
					c.hit(m, 0.15, at)
					H.slow(m, 0.1, 0.4)
				end
			end)
			c.after(wait, up)
		else
			up()
		end
		c.again(ab.duration, "DROP", function(_aim)
			local age = os.clock() - t0
			if all then
				local k = math.clamp(age / top, 0.15, 1)
				down(0.35 + 0.65 * k, k, k > 0.9)
				return
			end
			local clean = math.abs(age - top) < 0.25
			if not wind then
				down(if clean then 0.95 else 0.55, 1, clean)
				return
			end
			-- (up after them, and all of them down with you)
			local here = c.root.Position
			S.untouchable(c, 0.6)
			if level(here, at) > 9 then
				T.go(c, at - flat(at - here) * 6, flat(at - here))
			end
			H.tell(c.player, { fx = "playMove", kind = "spring", up = 82 })
			c.say("join", { at = here, to = at, dir = flat(at - here), radius = ab.radius })
			c.after(0.2, function()
				down(if clean then 0.85 else 0.5, 1, clean)
			end)
		end)
		c.after(wait + top - 0.22, function()
			if not over then
				c.show({ word = "NOW" })
			end
		end)
		c.after(if all then ab.duration else ab.duration - 0.1, function()
			down(if all then 0.8 else 0.55, 1, false)
		end)
	end

	-- ══ phase: half out of the world ═════════════════════════════════════════
	function R.phase(c, ab, _form)
		local pos, look = c.root.Position, c.look
		local took: { [any]: number }, lastAt: { [any]: number } = {}, {}
		local over = false
		-- whoever stands between where you were and where you are
		local function through(a: Vector3, b: Vector3, share: number)
			local cut = {}
			for _, m in M.between(a, b, 2.4) do
				if (took[m] or 0) < 0.75 and os.clock() - (lastAt[m] or 0) > 0.5 then
					lastAt[m] = os.clock()
					took[m] = (took[m] or 0) + share
					c.hit(m, share, a)
					table.insert(cut, m)
				end
			end
			if #cut > 0 then
				c.say("cut", { at = a, to = b, dir = flat(b - a), targets = T.spotsOf(cut) })
			end
		end
		S.untouchable(c, 0.4)
		local was = T.go(c, pos + look * ab.range, look)
		c.say("out", { at = pos, to = was, dir = look, left = ab.duration, radius = ab.radius })
		through(pos, was, 0.5)
		H.addBuff(c.player, { speed = 1.5 }, ab.duration)
		local function back()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local here = c.root.Position
			local list = H.monstersIn(here, ab.radius)
			c.all(list, 0.35, here)
			for _, m in list do
				H.push(m, here, { knock = 28 })
			end
			c.say("back", { at = here, dir = T.facing(c), radius = ab.radius })
		end
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			local here = c.root.Position
			if level(here, was) > 0.5 then
				S.untouchable(c, 0.28)
				through(was, here, 0.28)
			end
			was = here
			return true
		end, function(ok: boolean)
			if ok then
				back()
			end
		end)
		c.again(ab.duration, "STEP IN", function()
			back()
		end)
	end

	-- ══ burnin: the longer on one, the hotter ════════════════════════════════
	function R.burnin(c, ab, _form)
		local who: any, heat, over = nil, 0, false
		local full = math.floor(ab.hold / ab.tick + 0.5)
		c.msg.hold, c.msg.steer = ab.hold, ab.hold + 0.4
		local function now(): any
			return M.streamed(c) or c.aim
		end
		local function where(): Vector3
			local mp = who and who.hum.Health > 0 and H.monsterPos(who)
			return mp or M.aimed(c, now(), ab.range)
		end
		local function burst()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local k = math.clamp(heat / full, 0.12, 1)
			local at = where()
			local r = ab.splash * (0.5 + 0.5 * k)
			for _, m in H.monstersIn(at, r) do
				-- (the one it was on has all of it; what stands by it, near two thirds)
				c.hit(m, if m == who then 0.1 + 0.52 * k else 0.08 + 0.34 * k, at)
				if k >= 1 and not small(m) then
					open(m, 1.12, 3)
				end
			end
			c.say("burst", { at = at, radius = r, k = k })
		end
		c.say("lit", { at = c.root.Position, dir = c.look, left = ab.hold + 0.3, range = ab.range })
		c.run(ab.hold + 0.05, ab.tick, function()
			if over then
				return false
			end
			local m = T.picked(c, now(), ab.range)
			if m ~= who then
				who, heat = m, math.floor(heat * 0.4)
			end
			if m then
				heat += 1
				c.hit(m, 0.02 + 0.06 * heat / full, nil, heat % 3 > 0)
			end
			c.say("heat", { at = c.root.Position, to = where(), k = math.min(1, heat / full), of = if m then 1 else 0 })
			return heat < full
		end, function(ok: boolean)
			if ok then
				burst()
			end
		end)
		T.P.hold(c, ab.hold, function()
			burst()
		end)
	end

	-- ══ weather: a cloud ═════════════════════════════════════════════════════
	function R.weather(c, ab, form)
		-- a cloud on one foe: whoever comes close has one too, five at the most
		local function fog()
			local first = T.picked(c, c.aim, ab.range)
			local list: { any } = { { m = first, at = first and H.monsterPos(first) or M.aimed(c, c.aim, ab.range) } }
			local has: { [any]: boolean } = {}
			if first then
				has[first] = true
				c.hit(first, 0.12, list[1].at)
			end
			local ticks = ab.duration / ab.tick
			local function tell()
				local at = {}
				for i, e in list do
					at[i] = e.at
				end
				c.say("cling", { at = list[1].at, targets = spots(at), left = 1.2, radius = ab.radius })
			end
			c.say("puff", { at = c.root.Position, to = list[1].at, dir = c.look, radius = ab.radius })
			c.after(0.15, tell)
			c.run(ab.duration, ab.tick, function()
				for i = 1, #list do
					local e = list[i]
					local mp = e.m and e.m.hum.Health > 0 and H.monsterPos(e.m)
					if not mp then
						-- (nobody under it: it drifts to whoever is nearest)
						local o = T.nearest(e.at, 14, has)
						e.m = o
						mp = o and H.monsterPos(o)
						if o then
							has[o] = true
						end
					end
					if mp then
						e.at = mp
						c.hit(e.m, 1 / ticks, mp, true)
						H.slow(e.m, ab.slow, ab.tick + 0.2)
						local o = if #list < 5 then T.nearest(mp, ab.radius, has) else nil
						local op = o and H.monsterPos(o)
						if op then
							has[o] = true
							table.insert(list, { m = o, at = op })
						end
					end
				end
				tell()
				return true
			end, function()
				c.say("gone", { at = list[1].at })
			end)
		end
		if form == "fog" then
			fog()
			return
		end
		local at = c.smartAim(ab.range, ab.radius)
		local own: { [any]: number }, given: { [any]: number } = {}, {}
		local nextAt = 0
		c.say("gather", { at = at, radius = ab.radius, left = ab.duration + 0.3 })
		local function bolt(m: any)
			local mp = H.monsterPos(m)
			if not mp then
				return
			end
			quiet(c, function()
				c.hit(m, 0.12, mp)
				for _, o in H.monstersIn(mp, 3) do
					if o ~= m then
						c.hit(o, 0.05, mp, true)
					end
				end
			end)
			c.say("bolt", { at = mp, targets = { T.v3t(mp) }, radius = ab.radius })
		end
		c.run(ab.duration + 0.05, 1, function()
			-- (by itself, once a second: whoever has had the least of it)
			local best, least = nil, math.huge
			for _, m in H.monstersIn(at, ab.radius) do
				local n = (own[m] or 0) + math.random() * 0.5
				if n < least then
					best, least = m, n
				end
			end
			if best then
				own[best] = (own[best] or 0) + 1
				bolt(best)
			else
				c.say("rumble", { at = at, radius = ab.radius })
			end
			return true
		end, function()
			c.say("gone", { at = at })
		end)
		c.onBlow(ab.duration, function(m: any)
			local mp = not c.mine and H.monsterPos(m)
			if mp and os.clock() > nextAt and (given[m] or 0) < 4 and level(mp, at) < ab.radius + 2 then
				nextAt = os.clock() + 0.3
				given[m] = (given[m] or 0) + 1
				c.after(0.08, function()
					bolt(m)
				end)
			end
			return true
		end)
	end

	-- ══ scissor: two blades of light ═════════════════════════════════════════
	function R.scissor(c, ab, _form)
		local pos, look = c.root.Position, c.look
		local side = turn(look, 1.5708)
		local time = 0.24
		c.say("close", { at = pos, dir = look, range = ab.range, width = ab.width, time = time })
		c.after(time, function()
			local cut = {}
			for _, m in T.cone(pos, look, ab.range, 0.3) do
				local mp = H.monsterPos(m)
				if not mp then
					continue
				end
				local far, off = (mp - pos):Dot(look), (mp - pos):Dot(side)
				if math.abs(off) < ab.width + m.def.size * 1.5 then
					table.insert(cut, m)
				else
					-- (swept in toward the middle, by the blade on its side)
					T.put(m, V(pos.X, mp.Y, pos.Z) + look * math.max(far, 4) + side * off * 0.35)
				end
				c.hit(m, 0.6, pos)
			end
			c.after(0.1, function()
				for _, m in cut do
					c.hit(m, 0.55, pos)
					open(m, 1.15, 4)
				end
				c.say("meet", { at = pos, dir = look, range = ab.range, targets = T.spotsOf(cut), radius = 5 })
			end)
		end)
	end

	-- ══ pitfall: the floor under them ════════════════════════════════════════
	-- a small foe stands so many studs deep in the floor (0: on it again). It goes on standing: it is its legs
	-- that are gone, not the floor (m.baseHip: MonsterAI's dive does the same)
	local function sink(m: any, depth: number)
		if not small(m) then
			return
		end
		pcall(function()
			local whole = m.wholeHip or m.hum.HipHeight
			if depth <= 0 then
				m.hum.HipHeight, m.wholeHip = whole, nil
			else
				m.wholeHip = whole
				m.hum.HipHeight = math.max(math.min(whole, 0.2), whole - depth)
			end
		end)
	end
	M.sink = sink
	function R.pitfall(c, ab, form)
		-- a stamp: cracks to all who are near, off their feet; then it opens under those who lie there
		if form == "crack" then
			local here = c.root.Position
			local list = H.monstersIn(here, ab.radius)
			table.sort(list, function(a, b)
				return level(H.monsterPos(a) or here, here) < level(H.monsterPos(b) or here, here)
			end)
			local down: { any } = {}
			for i = 1, math.min(8, #list) do
				down[i] = list[i]
			end
			c.say("stamp", { at = here, dir = c.look, radius = ab.radius, targets = T.spotsOf(down), left = ab.duration })
			for _, m in down do
				local mp = H.monsterPos(m)
				c.after(0.06 + (if mp then level(mp, here) else 0) * 0.013, function()
					c.hit(m, 0.5, here)
					if small(m) then
						H.stun(m, 1.5)
						S.limp(m, if mp then flat(mp - here) else c.look, 1.5)
					else
						open(m, 1.12, 3)
					end
				end)
			end
			local over = false
			local function gape(share: number)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local at = {}
				for _, m in down do
					local mp = m.hum.Health > 0 and H.monsterPos(m)
					if mp then
						table.insert(at, mp)
						c.hit(m, share, mp)
						sink(m, 3)
						c.after(0.55, function()
							sink(m, 0)
							throwUp({ m }, mp)
						end)
					end
				end
				if #at > 0 then
					c.say("gape", { at = here, targets = spots(at), radius = 3.4, k = share })
				else
					c.say("gone", { at = here })
				end
			end
			c.again(ab.duration, "OPEN IT", function()
				gape(0.65)
			end)
			c.after(ab.duration + 0.05, function()
				gape(0.35)
			end)
			return
		end
		local mud = form == "mire"
		local at = c.smartAim(ab.range, ab.radius)
		local full, k, over = 2.2, 0, false
		local deep: { [any]: number } = {} -- how long each has been in it
		if mud then
			c.say("mud", { at = at, radius = ab.radius, left = ab.duration, time = full })
		else
			c.say("heavy", { at = at, radius = ab.radius, left = ab.duration, time = full })
		end
		c.after(0.12, function()
			c.all(H.monstersIn(at, ab.radius), 0.12, at)
		end)
		local function out()
			for m in deep do
				sink(m, 0)
			end
		end
		-- it sets, and breaks / it turns over / nobody said anything
		local function close(pressed: boolean)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local list = H.monstersIn(at, ab.radius + 1)
			local worth: { [any]: number } = {}
			for _, m in list do
				worth[m] = math.min(1, (deep[m] or 0) / full)
			end
			if mud then
				c.say("set", { at = at, radius = ab.radius, targets = T.spotsOf(list), k = if pressed then 1 else 0 })
				for _, m in list do
					H.stun(m, if pressed then 0.6 else 0.3)
				end
				c.after(0.42, function()
					out()
					for _, m in list do
						c.hit(m, if pressed then 0.25 + 0.55 * worth[m] else 0.35, at)
					end
					throwUp(list, at)
					c.say("burst", { at = at, radius = ab.radius, targets = T.spotsOf(list), k = if pressed then 1 else 0 })
				end)
				return
			end
			out()
			if not pressed then
				c.all(list, 0.35, at)
				c.say("slam", { at = at, radius = ab.radius, k = 0, targets = T.spotsOf(list) })
				return
			end
			-- (up: you too, if you stand in it)
			local L = lift(c, list, 10, 0.4, 0.4)
			c.all(list, 0.2, at)
			if level(c.root.Position, at) < ab.radius then
				H.tell(c.player, { fx = "playMove", kind = "spring", up = 70 })
			end
			c.say("flip", { at = at, radius = ab.radius, targets = T.spotsOf(list) })
			c.after(0.5, function()
				L.fall(0.14)
			end)
			c.after(0.64, function()
				for _, m in list do
					c.hit(m, 0.15 + 0.45 * worth[m], at)
				end
				c.say("slam", { at = at, radius = ab.radius, k = 1, targets = T.spotsOf(list) })
			end)
		end
		c.run(ab.duration, 0.25, function()
			if over then
				return false
			end
			k += 1
			local here: { [any]: boolean } = {}
			for _, m in H.monstersIn(at, ab.radius) do
				here[m] = true
				deep[m] = math.min(full, (deep[m] or 0) + 0.25)
				local u = deep[m] / full
				H.slow(m, if mud then 0.75 - 0.55 * u else 0.25, 0.4)
				sink(m, if mud then 1.7 * u else 0.5 * u)
				if k % 2 == 0 then
					c.hit(m, 0.05, nil, true)
				end
			end
			for m in deep do
				if not here[m] then
					sink(m, 0)
					deep[m] = nil
				end
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				close(false)
			elseif not ok then
				out()
			end
		end)
		c.again(ab.duration - 0.1, if mud then "SET" else "TURN OVER", function()
			close(true)
		end)
	end

	-- ══ catcher: what is sent at you ═════════════════════════════════════════
	function R.catcher(c, ab, form)
		local here = c.root.Position
		local hand = form == "hand"
		local near = H.monstersIn(here, ab.radius)
		c.say("blast", { at = here, dir = c.look, radius = ab.radius, left = ab.duration, targets = T.spotsOf(near) })
		c.all(near, if hand then 0.6 else 0.55, here)
		for _, m in near do
			H.push(m, here, { knock = if hand then 62 else 48 })
		end
		local n, over = 0, false
		local function far(m: any): Vector3?
			local mp = m and H.monsterPos(m)
			return if mp and level(mp, c.root.Position) > 9 then mp else nil
		end
		if not hand then
			-- (three shots turned round, and whoever comes close is blown off again, twice at most)
			local off: { [any]: number } = {}
			c.onStruck(ab.duration, function(m: any, amount: number): number
				local from = far(m)
				if over or not from or n >= 3 then
					return amount
				end
				n += 1
				local d = level(from, c.root.Position)
				c.say("turn", { at = c.root.Position, to = from, dir = flat(from - c.root.Position), time = 0.2 + d / 160 })
				c.after(0.2 + d / 160, function()
					c.hit(m, 0.15, c.root.Position)
				end)
				return 0
			end)
			c.run(ab.duration, 0.3, function()
				local me = c.root.Position
				local blown = {}
				for _, m in H.monstersIn(me, 6) do
					if (off[m] or 0) < 2 and small(m) then
						off[m] = (off[m] or 0) + 1
						c.hit(m, 0.08, me, true)
						H.push(m, me, { knock = 40 })
						table.insert(blown, m)
					end
				end
				if #blown > 0 then
					c.say("off", { at = me, targets = T.spotsOf(blown), dir = c.look })
				end
				return true
			end, function(ok: boolean)
				over = true
				if ok then
					local me = c.root.Position
					local list = H.monstersIn(me, ab.radius)
					c.all(list, 0.35, me)
					for _, m in list do
						H.push(m, me, { knock = 48 })
					end
					c.say("blow", { at = me, dir = T.facing(c), radius = ab.radius })
				end
			end)
			return
		end
		c.msg.steer = ab.duration + 0.2
		c.onStruck(ab.duration, function(m: any, amount: number): number
			local from = far(m)
			if over or not from then
				return if over then amount else amount * 0.7 -- (up close your hand only takes the edge off it)
			end
			if n >= 4 then
				return amount
			end
			n += 1
			c.show({ pips = n, of = 4 })
			c.say("catch", { at = c.root.Position, to = from, k = n })
			return 0
		end)
		local function throw(aim: any)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local me = c.root.Position
			local m = T.picked(c, aim, ab.range)
			local at = m and H.monsterPos(m) or M.aimed(c, aim, ab.range)
			local time = 0.1 + level(at, me) / 150
			c.say("throw", { at = me, to = at, dir = flat(at - me), k = n, time = time })
			c.after(time, function()
				local list = H.monstersIn(at, 5.5)
				c.all(list, 0.35 + 0.1 * n, at)
				c.say("smash", { at = at, radius = 5.5, k = n, dir = flat(at - me) })
			end)
		end
		c.again(ab.duration, "THROW", function(aim)
			throw(aim)
		end)
		c.after(ab.duration, function()
			throw(M.streamed(c) or c.aim)
		end)
	end

	-- ══ overhead: it hangs there ═════════════════════════════════════════════
	function R.overhead(c, ab, form)
		-- one weight, another on it, and another
		local function weight()
			local m = T.picked(c, c.aim, ab.range)
			local at = m and H.monsterPos(m) or M.aimed(c, c.aim, ab.range)
			local SHARE = { 0.3, 0.35, 0.5 }
			local n, last = 0, 0
			local function drop(pressed: boolean)
				if n >= 3 then
					return
				end
				n += 1
				last = os.clock()
				local k = n
				at = m and m.hum.Health > 0 and H.monsterPos(m) or at
				c.show({ pips = k, of = 3 })
				local r = ab.radius * (0.7 + 0.15 * k)
				c.say("drop", { at = at, k = k, radius = r, time = 0.2, left = 1.6 })
				c.after(0.2, function()
					for _, o in H.monstersIn(at, r) do
						local s = SHARE[k] * (if pressed or k == 1 then 1 else 0.55)
						c.hit(o, if o == m then s else s * 0.6, at)
						H.slow(o, 0.8 - 0.25 * k, 1.1)
						if small(o) then
							sink(o, 0.5 * k)
						end
						if k == 3 then
							if small(o) then
								H.stun(o, 0.8)
							else
								open(o, 1.12, 3)
							end
						end
					end
					if k == 3 then
						c.say("crash", { at = at, k = k, radius = r })
					else
						c.say("land", { at = at, k = k, radius = r })
					end
				end)
				if k == 3 then
					c.stopWaiting()
				end
			end
			drop(true)
			c.again(ab.duration, "HEAVIER", function()
				if os.clock() - last > 0.22 then
					drop(true)
				end
				return n < 3
			end)
			-- (left alone the next one falls by itself, and lighter)
			c.run(ab.duration + 1.4, 0.1, function()
				if n < 3 and os.clock() - last > 0.95 then
					drop(false)
				end
				return n < 3 or os.clock() - last < 0.7
			end, function()
				for _, o in H.monstersIn(at, ab.radius + 4) do
					if o.wholeHip then
						sink(o, 0)
					end
				end
				c.say("gone", { at = at })
			end)
		end
		-- a great stone before you: it stops what comes from there, until it is fired
		local function stone()
			local took, over = 0, false
			c.msg.steer = ab.duration + 0.2
			c.say("raise", { at = c.root.Position, dir = c.look, left = ab.duration + 0.2, radius = 3.4 })
			c.onStruck(ab.duration, function(m: any, amount: number): number
				local mp = m and H.monsterPos(m)
				if over or not mp or took >= 4 or flat(mp - c.root.Position):Dot(T.facing(c)) < 0.2 then
					return amount
				end
				took += 1
				c.show({ pips = took, of = 4 })
				c.say("took", { at = c.root.Position, to = mp, k = took })
				return amount * 0.15
			end)
			local function fire(aim: any)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local me = c.root.Position
				local look = T.toward(c, aim)
				local goal = M.aimed(c, aim, ab.range)
				local len = math.max(8, math.min(level(goal, me), H.clearDistance(me, look, ab.range)))
				-- (through what is small. The first big one stops it)
				local way = {}
				for _, m in H.along(me, look, len + 2, ab.width) do
					local mp = H.monsterPos(m)
					if mp then
						local d = (mp - me):Dot(look)
						if not small(m) and d > 0 then
							len = math.min(len, d)
						end
						table.insert(way, { m = m, d = d })
					end
				end
				local SPEED = 95
				c.say("fire", { at = me, to = me + look * len, dir = look, time = len / SPEED, k = took })
				for _, w in way do
					if w.d <= len + 1 then
						c.after(math.max(0.03, w.d / SPEED), function()
							c.hit(w.m, 0.5, me)
							H.push(w.m, me, { knock = 34 })
						end)
					end
				end
				c.after(len / SPEED + 0.03, function()
					local at = me + look * len
					local list = H.monstersIn(at, ab.radius)
					c.all(list, 0.5 + 0.05 * took, at)
					throwUp(list, at)
					c.say("burst", { at = at, dir = look, radius = ab.radius, k = 1 })
				end)
			end
			c.again(ab.duration, "FIRE", function(aim)
				fire(aim)
			end)
			c.after(ab.duration, function()
				fire(M.streamed(c) or c.aim)
			end)
		end
		-- an arrow that stays up there, until you hit somebody
		local function arrow()
			local t0, over = os.clock(), false
			local first = M.aimed(c, c.aim, ab.range)
			local over_ = c.root.Position:Lerp(first, 0.6)
			c.say("up", { at = c.root.Position, to = over_, dir = c.look, left = ab.duration + 0.6, time = 2.5 })
			local function call(at: Vector3)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local k = math.clamp((os.clock() - t0) / 2.5, 0, 1)
				local time = 0.38
				c.say("fall", { at = at, to = over_, radius = ab.radius, time = time, k = k })
				c.after(time, function()
					local list = H.monstersIn(at, ab.radius)
					for _, m in list do
						local mp = H.monsterPos(m)
						local mid = mp and level(mp, at) < 3 + (m.def.size or 1)
						c.hit(m, if mid then 0.75 + 0.4 * k else 0.5 + 0.25 * k, at)
					end
					throwUp(list, at)
					c.say("crash", { at = at, radius = ab.radius, k = 0.5 + 0.5 * k })
				end)
			end
			c.onBlow(ab.duration, function(m: any)
				if over then
					return false
				end
				local mp = H.monsterPos(m)
				if mp and os.clock() - t0 > 0.5 then
					call(mp)
					return false
				end
				return true
			end)
			c.again(ab.duration, "CALL IT", function(aim)
				local m = T.picked(c, aim, ab.range)
				call(m and H.monsterPos(m) or M.aimed(c, aim, ab.range))
			end)
			c.after(ab.duration + 0.05, function()
				local m = T.nearest(first, 14)
				call(m and H.monsterPos(m) or first)
			end)
		end
		-- a burning rock: it hangs, it grows, it goes where you aim, and it falls when you say so
		local function rock()
			local at = M.aimed(c, c.aim, ab.range)
			local t0, over, k = os.clock(), false, 0
			local full = 3
			c.msg.steer = ab.duration + 0.2
			c.say("hang", { at = at, dir = c.look, radius = ab.radius, left = ab.duration + 0.3, time = full })
			local function fall()
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local u = math.clamp((os.clock() - t0) / full, 0.1, 1)
				local r = ab.radius * (0.6 + 0.4 * u)
				c.say("fall", { at = at, radius = r, time = 0.5, k = u })
				c.after(0.5, function()
					local list = H.monstersIn(at, r)
					for _, m in list do
						local mp = H.monsterPos(m)
						c.hit(m, if mp and level(mp, at) < r * 0.5 + (m.def.size or 1) then 0.38 + 0.54 * u else 0.24 + 0.36 * u, at)
						if small(m) then
							H.stun(m, 0.9)
						end
					end
					throwUp(list, at)
					c.say("crash", { at = at, radius = r, k = u })
					-- (and it goes on burning where it lies)
					local n = 0
					c.run(2, 0.6, function()
						n += 1
						c.all(H.monstersIn(at, r * 0.6), 0.04, at, true)
						return n < 3
					end)
				end)
			end
			c.run(ab.duration, 0.2, function()
				if over then
					return false
				end
				k += 1
				local off = M.aimNow(c, ab.range) - at
				local far = V(off.X, 0, off.Z).Magnitude
				if far > 0.5 then
					local dir = flat(off)
					at += dir * math.min(far, 3.4)
					c.say("go", { to = at })
				end
				if k % 3 == 0 then
					c.all(H.monstersIn(at, ab.radius * 0.5), 0.02, at, true) -- (it is hot under it)
				end
				return true
			end, function(ok: boolean)
				if ok then
					fall()
				end
			end)
			c.again(ab.duration - 0.05, "LET IT FALL", function()
				fall()
			end)
		end
		if form == "weight" then
			weight()
		elseif form == "stone" then
			stone()
		elseif form == "rock" then
			rock()
		else
			arrow()
		end
	end

	-- ══ cell: shut in ════════════════════════════════════════════════════════
	function R.cell(c, ab, form)
		local t0, over = os.clock(), false
		-- crystal over one of them: it keeps what you deal to it
		local function crystal()
			local m = T.picked(c, c.aim, ab.range)
			local at = m and H.monsterPos(m) or M.aimed(c, c.aim, ab.range)
			local n, full = 0, 5
			c.say("grow", { at = at, radius = 3, left = ab.duration + 0.3, of = full })
			if m then
				c.hit(m, 0.25, at)
				H.stun(m, if small(m) then ab.duration else 0.6)
				if not small(m) then
					H.slow(m, 0.5, ab.duration)
				end
			end
			local function burst()
				if over then
					return
				end
				over = true
				c.stopWaiting()
				at = m and H.monsterPos(m) or at
				local list = H.monstersIn(at, ab.radius)
				for _, o in list do
					c.hit(o, (if o == m then 0.5 else 0.35) + 0.08 * n, at)
					if o ~= m then
						H.push(o, at, { knock = 30 })
					end
				end
				c.say("burst", { at = at, radius = ab.radius, k = n / full })
			end
			c.onBlow(ab.duration, function(o: any)
				if over then
					return false
				end
				if not c.mine and o == m and n < full then
					n += 1
					c.show({ pips = n, of = full })
					c.say("feed", { at = H.monsterPos(m) or at, k = n })
					if n >= full then
						c.after(0.12, burst)
					end
				end
				return true
			end)
			c.again(ab.duration, "BREAK", function()
				burst()
			end)
			c.run(ab.duration + 0.05, 0.15, function()
				-- (dead in it: what it kept is for the others, now)
				return not over and (not m or m.hum.Health > 0)
			end, function(ok: boolean)
				if ok then
					burst()
				end
			end)
		end
		-- walls of ice that walk inward
		local function ice()
			local at = c.smartAim(ab.range, ab.radius)
			local shut, k = 1.6, 0
			c.say("walls", { at = at, radius = ab.radius, left = ab.duration + 0.2, time = shut })
			local function near_(): (number, number)
				local u = math.clamp((os.clock() - t0) / shut, 0, 1)
				return ab.radius * (1 - 0.66 * u), u
			end
			c.after(0.1, function()
				c.all(H.monstersIn(at, ab.radius), 0.12, at)
			end)
			local function shatter(pressed: boolean)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local r, u = near_()
				local list = H.monstersIn(at, r + 2)
				c.all(list, if pressed then 0.3 + 0.5 * u else 0.45, at)
				for _, m in list do
					H.push(m, at, { knock = 34 })
					if u >= 1 and not small(m) then
						open(m, 1.12, 3)
					end
				end
				c.say("snap", { at = at, radius = math.max(6, r + 3), k = if pressed then u else 0.4, targets = T.spotsOf(list) })
			end
			c.run(ab.duration, 0.1, function()
				if over then
					return false
				end
				k += 1
				local r, u = near_()
				for _, m in H.monstersIn(at, ab.radius + 0.5) do
					local mp = H.monsterPos(m)
					if not mp then
						continue
					end
					local d = level(mp, at)
					if d > r - 1.6 and small(m) then
						T.put(m, at + flat(mp - at) * math.max(0, r - 1.8))
					end
					H.slow(m, 0.35, 0.3)
					if u >= 1 and small(m) then
						H.stun(m, 0.3)
					end
					if k % 5 == 0 then
						c.hit(m, 0.05, nil, true)
					end
				end
				return true
			end, function(ok: boolean)
				if ok then
					shatter(false)
				end
			end)
			c.again(ab.duration - 0.05, "SHATTER", function()
				shatter(true)
			end)
		end
		-- a ball of water: whoever it swallows floats along in it, where you aim
		local function water()
			local at = c.smartAim(ab.range, ab.radius)
			local held: { [any]: any } = {}
			local k = 0
			c.msg.steer = ab.duration + 0.2
			c.say("ball", { at = at, radius = ab.radius, left = ab.duration + 0.3 })
			c.after(0.1, function()
				c.all(H.monstersIn(at, ab.radius), 0.15, at)
			end)
			local function let()
				for m, h in held do
					local mp = H.monsterPos(m)
					if mp then
						S.move(m, V(mp.X, h.y, mp.Z))
					end
				end
				table.clear(held)
			end
			local function burst()
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local list = H.monstersIn(at, ab.radius + 2)
				let()
				c.all(list, 0.5, at)
				throwUp(list, at)
				c.say("burst", { at = at, radius = ab.radius + 2, k = 1 })
			end
			c.run(ab.duration, 0.1, function()
				if over then
					return false
				end
				k += 1
				local off = M.aimNow(c, ab.range) - at
				local far = V(off.X, 0, off.Z).Magnitude
				if far > 0.4 then
					local dir = flat(off)
					at += dir * math.min(far, 1.7, H.clearDistance(at, dir, 1.7))
				end
				local n = 0
				for _, m in H.monstersIn(at, ab.radius) do
					local mp = H.monsterPos(m)
					if not mp then
						continue
					end
					if small(m) and not held[m] and n < 6 then
						local o = V(mp.X - at.X, 0, mp.Z - at.Z)
						held[m] = { y = mp.Y, off = if o.Magnitude > ab.radius * 0.55 then o.Unit * ab.radius * 0.55 else o, up = 0, k = n }
						S.limp(m, V(1, 0, 0), ab.duration)
					elseif not small(m) then
						H.slow(m, 0.5, 0.3)
					end
					n += 1
					if k % 5 == 0 then
						c.hit(m, 0.06, nil, true)
					end
				end
				for m, h in held do
					if m.hum.Health <= 0 then
						held[m] = nil
						continue
					end
					h.up = math.min(2.6, h.up + 0.4)
					H.stun(m, 0.3)
					S.move(m, V(at.X + h.off.X, h.y + h.up + math.sin(os.clock() * 3 + h.k) * 0.4, at.Z + h.off.Z))
				end
				if k % 2 == 0 then
					c.say("go", { to = at })
				end
				return true
			end, function(ok: boolean)
				if ok then
					burst()
				else
					let()
				end
			end)
			c.again(ab.duration - 0.05, "BURST", function()
				burst()
			end)
		end
		if form == "crystal" then
			crystal()
		elseif form == "ice" then
			ice()
		else
			water()
		end
	end

	-- ══ stormeye: calm where you stand ═══════════════════════════════════════
	-- (nothing small stays in the middle with you: it is blown out into the storm)
	local function clear(m: any, at: Vector3, r: number)
		local mp = small(m) and H.monsterPos(m)
		if mp and level(mp, at) < r then
			T.put(m, at + (if level(mp, at) > 0.3 then flat(mp - at) else V(0, 0, -1)) * (r + 1.5))
		end
	end
	function R.stormeye(c, ab, form)
		if form == "calm" then
			-- a ring of light where you stand: mend inside, burn at its edge
			local at = c.root.Position
			local inner = ab.radius * 0.62
			local ticks = math.max(1, math.floor(ab.duration / ab.tick))
			c.say("rise", { at = at, radius = ab.radius, left = ab.duration + 0.2, range = inner })
			local washed: { [any]: boolean } = {}
			c.run(ab.duration + 0.05, ab.tick, function()
				local healed = {}
				for _, f in friends(c, at, inner + 1, true) do
					M.mend(c, f, ab.heal or 0) -- (what it says is what each beat of it mends: Hunter/Abilities, `hot`)
					table.insert(healed, T.v3t(f.root.Position))
					-- (clean of whatever burns or slows them, the first time)
					if not washed[f.key or f.root] then
						washed[f.key or f.root] = true
						M.cover(f, 0.8, 2)
						local w = f.p and H.walking[f.p.player]
						for _, st in w and w.status or {} do
							st.untilT = 0
						end
						if w then
							w.stunUntil = 0
						end
					end
				end
				local burnt = {}
				for _, m in H.monstersIn(at, ab.radius) do
					local mp = H.monsterPos(m)
					c.hit(m, 1 / ticks, at, true)
					if mp then
						if level(mp, at) < inner then
							clear(m, at, math.min(inner, level(mp, at) + 2))
						else
							H.push(m, at, { knock = 26 })
						end
					end
					table.insert(burnt, m)
				end
				if #healed + #burnt > 0 then
					c.say("shine", { at = at, targets = T.spotsOf(burnt), healed = healed, radius = ab.radius })
				end
				return true
			end, function()
				c.say("gone", { at = at })
			end)
			return
		end
		if form == "arrows" then
			-- a storm of arrows that walks with you
			local ticks, k = math.max(1, math.floor(ab.duration / ab.tick)), 0
			c.say("storm", { at = c.root.Position, radius = ab.radius, left = ab.duration + 0.2 })
			c.run(ab.duration + 0.05, ab.tick, function()
				k += 1
				local me = c.root.Position
				local list = H.monstersIn(me, ab.radius)
				local hard = k % 4 == 0 -- (every two seconds all of them at once)
				local got = {}
				for i, m in list do
					clear(m, me, 4.5)
					if i <= 24 then
						c.hit(m, (if hard then 1.9 else 0.7) / ticks, me, not hard)
						H.slow(m, 0.75, 0.6)
						table.insert(got, m)
					end
				end
				if hard then
					throwUp(got, me)
					c.say("volley", { at = me, radius = ab.radius, targets = T.spotsOf(got), k = k / 4 })
				else
					c.say("rain", { at = me, radius = ab.radius, targets = T.spotsOf(got) })
				end
				return true
			end, function()
				c.say("gone", { at = c.root.Position })
			end)
			return
		end
		-- fire all round you, wider and wider, until you blow it out
		local t0, over, k = os.clock(), false, 0
		local full = 3
		local function wide(): (number, number)
			local u = math.clamp((os.clock() - t0) / full, 0, 1)
			return ab.radius * (0.4 + 0.6 * u), u
		end
		c.say("ring", { at = c.root.Position, radius = ab.radius, left = ab.duration + 0.2, time = full })
		c.all(H.monstersIn(c.root.Position, ab.radius * 0.4), 0.15, c.root.Position)
		local function blast(pressed: boolean)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local me = c.root.Position
			local r, u = wide()
			r = math.max(r + 4, ab.radius * 0.7)
			local list = H.monstersIn(me, r)
			c.all(list, if pressed then 0.3 + 0.45 * u else 0.5, me)
			for _, m in list do
				H.push(m, me, { knock = 55 })
			end
			c.say("blast", { at = me, radius = r, k = if pressed then u else 0.6 })
		end
		c.run(ab.duration, 0.25, function()
			if over then
				return false
			end
			k += 1
			local me = c.root.Position
			local r = wide()
			for _, m in H.monstersIn(me, r) do
				clear(m, me, 5)
				if k % 2 == 0 then
					c.hit(m, 0.05, me, true)
				end
			end
			return true
		end, function(ok: boolean)
			if ok then
				blast(false)
			end
		end)
		c.again(ab.duration - 0.05, "BLOW IT OUT", function()
			blast(true)
		end)
	end
end
