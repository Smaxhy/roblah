--[[
	PLAYS OF SHOT AND SPELL, ON THE SERVER: the third part (BitLeveling, ORIGINAL). Hunter/PlaysMagic3 says
	what each is. Installed by server/HunterLive/PlaysMagic with what that one made for all of them (M).

		current    a stream along the floor: it takes them along, and you run in it
		upturn     up they go; what matters is the moment they come down
		phase      keep moving: nothing touches you, what you go through is struck
		burnin     the longer your aim stays on one, the hotter
		weather    a cloud: it strikes where you strike; or it sticks to one, and spreads
		scissor    two blades of light that close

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
end
