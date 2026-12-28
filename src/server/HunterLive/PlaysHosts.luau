--[[
	PLAYS OF WHOM THEY CALL, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysHosts says what each is.
	Installed by server/HunterLive/PlaysMagic4, with what that one and the others made for all of them (M).

		squire   knight: he strikes with each of their skills, and leaps three times
		         warden: it steps before three blows, and its roots hold and mend
		         stag:   four charges they steer, then it rears
		         court:  wolf, bear, hawk, and all four together: one press each
		march    riders: foes driven into one heap, them with it
		         column: eight before them, a wall that walks
		         waves:  five ranks out of a gate, each where they aim as it leaves
		         banner: every blow of theirs brings a knight to it, and then all of them charge

	Nobody called is a creature of the place: nothing can strike them, and they are gone with the play.
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, flat, turn, small = T.H, T.flat, T.turn, T.small
	local V = Vector3.new
	local level, friends, mend, cover, self, need = M.level, M.friends, M.mend, M.cover, M.self, M.need
	local quiet, aimNow, rootsOf, shove, aimed = M.quiet, M.aimNow, M.rootsOf, M.shove, M.aimed

	local function alive(m: any): boolean
		return m.hum.Health > 0 and not m.removed
	end
	-- the one they are at: ahead of them, near their aim, or simply the nearest
	local function prey(c: any, range: number): any
		local m = T.nearest(aimNow(c, range), 10)
		return if m and alive(m) then m else (H.nearestAhead(c.root.Position, T.facing(c), range, 0.2) or T.nearest(c.root.Position, range))
	end
	-- the strongest near a place: a boss before an elite, then who has most left
	local function strongest(at: Vector3, r: number): any
		local best, b = nil, -1
		for _, m in H.monstersIn(at, r) do
			local s = (if m.boss then 1e15 elseif m.elite then 1e14 else 0) + m.hum.Health
			if s > b then
				best, b = m, s
			end
		end
		return best
	end
	local function toss(list: { any }, from: Vector3)
		for _, m in list do
			if small(m) and alive(m) then
				H.push(m, from, { launch = true })
			end
		end
	end

	-- ══ squire ═══════════════════════════════════════════════════════════════
	local SQUIRE: { [string]: (any, any) -> () } = {}
	function R.squire(c, ab, form)
		SQUIRE[form](c, ab)
	end
	function SQUIRE.knight(c: any, ab: any)
		local t, busy, casts, blows, leaps, readyAt = 0, 0, 0, 0, 0, 0
		local over = false
		local at = c.root.Position + c.look * 6
		local first = H.monstersIn(at, ab.radius)
		c.all(first, 0.13, at)
		c.say("come", { at = at, dir = c.look, left = ab.duration, radius = ab.radius, targets = T.spotsOf(first) })
		local function strike(m: any?, share: number)
			local mp = m and alive(m) and H.monsterPos(m)
			if over or not mp then
				return
			end
			busy = t + 0.7
			c.say("strike", { at = mp, k = share * 10 })
			c.after(0.16, function()
				quiet(c, c.hit, m, share, mp, true)
			end)
		end
		-- (with each of their other skills, and every third plain blow)
		c.onCast(ab.duration, function(_move: any, slot: string)
			if slot ~= c.slot and casts < 5 then
				casts += 1
				strike(prey(c, 34), 0.062)
			end
			return not over
		end)
		c.onBlow(ab.duration, function(m: any, _amount: number, basic: boolean)
			if basic and not c.mine then
				blows += 1
				if blows % 3 == 0 and t > busy then
					strike(m, 0.034)
				end
			end
			return not over
		end)
		c.run(ab.duration, 0.25, function(_left: number, e: any)
			t += 0.25
			e.k = (e.k or 0) + 1
			if e.k % 10 == 0 and t > busy then
				strike(T.nearest(c.root.Position, 30), 0.062)
			end
			return true
		end, function()
			over = true
			c.stopWaiting()
			c.say("gone", { at = c.root.Position })
		end)
		c.show({ pips = 0, of = ab.count })
		c.again(ab.duration - 0.1, "LEAP", function(aim)
			if t < readyAt then
				return true
			end
			leaps += 1
			readyAt, busy = t + 1.8, t + 1.1
			local to = aimed(c, aim, ab.range)
			local k = leaps
			c.say("leap", { at = to, radius = ab.radius, k = k, time = 0.34 })
			c.after(0.34, function()
				local list = H.monstersIn(to, ab.radius)
				quiet(c, c.all, list, 0.175, to)
				toss(list, to)
				c.say("land", { at = to, radius = ab.radius, k = k, targets = T.spotsOf(list) })
			end)
			c.show({ pips = leaps, of = ab.count })
			return leaps < ab.count
		end)
	end

	function SQUIRE.warden(c: any, ab: any)
		local t, left, roots, readyAt = 0, ab.count, 0, 0
		local over = false
		local pos = c.root.Position
		local first = H.monstersIn(pos, ab.radius)
		c.all(first, 0.15, pos)
		for _, m in first do
			shove(m, pos, 36)
		end
		c.say("come", { at = pos, dir = c.look, left = ab.duration, radius = ab.radius, targets = T.spotsOf(first) })
		local near = friends(c, pos, 26, true)
		-- (a blow for one of them: it is there first)
		local function stand(f: any, m: any, amount: number): number
			if over or left <= 0 or amount <= 0 then
				return amount
			end
			left -= 1
			local mp = m and H.monsterPos(m)
			local at = f.root.Position
			c.say("block", { at = at, to = mp or at + T.facing(c) * 4, k = left })
			if m and mp then
				c.after(0.12, function()
					quiet(c, c.hit, m, 0.12, at)
					shove(m, at, 60)
				end)
			end
			c.show({ pips = left, of = ab.count })
			return amount * 0.15
		end
		for _, f in near do
			if f.p then
				c.onStruck(ab.duration, function(m: any, amount: number): number
					return stand(f, m, amount)
				end, f.p.player)
			end
		end
		c.run(ab.duration, 0.5, function(_left: number, e: any)
			t += 0.5
			e.k = (e.k or 0) + 1
			local at = c.root.Position
			for _, f in near do
				if f.n and left > 0 then
					cover(f, 0.72, 0.7) -- (nobody asks about the blows of those who fight beside them)
				end
			end
			if e.k % 4 == 0 then
				local list = friends(c, at, 16, true)
				for _, f in list do
					mend(c, f, ab.heal * 0.07)
				end
				c.say("tend", { at = at, healed = rootsOf(list) })
			end
			if e.k % 5 == 0 then
				local m = T.nearest(at, 16)
				local mp = m and alive(m) and H.monsterPos(m)
				if mp then
					quiet(c, c.hit, m, 0.09, at, true)
					c.say("swat", { at = mp })
				end
			end
			return true
		end, function()
			over = true
			c.stopWaiting()
			c.say("gone", { at = c.root.Position })
		end)
		c.show({ pips = left, of = ab.count })
		c.again(ab.duration - 0.1, "ROOTS", function(aim)
			if t < readyAt then
				return true
			end
			roots += 1
			readyAt = t + 1
			local to = aimed(c, aim, ab.range)
			local list = H.monstersIn(to, ab.radius)
			quiet(c, c.all, list, 0.24, to)
			for _, m in list do
				if small(m) then
					H.stun(m, 1.6)
				end
				H.slow(m, 0.4, 3)
			end
			local got = friends(c, to, ab.radius + 1, true)
			for _, f in got do
				mend(c, f, ab.heal * 0.3)
			end
			if #got == 0 then
				mend(c, self(c), ab.heal * 0.15)
			end
			c.say("roots", { at = to, radius = ab.radius, k = roots, targets = T.spotsOf(list), healed = rootsOf(got) })
			return roots < 2
		end)
	end

	local PASS = { 0.27, 0.21, 0.17, 0.14 }
	function SQUIRE.stag(c: any, ab: any)
		local pos, dir = c.root.Position, T.toward(c, c.aim)
		local p = pos - dir * 10
		local step, pass, run, wait, over = 0.1, 0, 0, 0.6, false
		local seen: { [any]: boolean } = {}
		c.msg.steer = ab.duration
		c.say("come", { at = p, dir = dir, left = ab.duration, radius = ab.radius, width = ab.width })
		local function start(way: Vector3)
			pass += 1
			run, dir = 0, way
			table.clear(seen)
			c.say("turn", { at = p, dir = dir, k = pass })
			c.show({ pips = pass, of = ab.count })
		end
		local function rear()
			over = true
			c.stopWaiting()
			c.say("rear", { at = p, dir = dir, time = 0.45 })
			c.after(0.45, function()
				local list = H.monstersIn(p, ab.radius)
				c.all(list, 0.34, p)
				for _, m in list do
					if small(m) and alive(m) then
						H.push(m, p, { launch = true })
					else
						H.stun(m, 1)
					end
				end
				c.say("stamp", { at = p, dir = dir, radius = ab.radius, targets = T.spotsOf(list) })
				c.after(1.6, function()
					c.say("gone", { at = p })
				end)
			end)
		end
		c.run(ab.duration, step, function(_left: number, e: any)
			if over then
				return false
			end
			e.k = (e.k or 0) + 1
			wait -= step
			if wait > 0 then
				return true
			elseif pass == 0 then
				local to = aimNow(c, ab.range)
				start(if level(to, p) > 4 then flat(to - p) else dir)
			end
			-- (it bends toward their aim, as far as something that heavy can)
			local want = aimNow(c, ab.range) - p
			local far = math.sqrt(want.X * want.X + want.Z * want.Z)
			if far > 8 then
				local w = flat(want)
				local a = math.atan2(dir.X * w.Z - dir.Z * w.X, dir:Dot(w))
				-- (never so far that it would run back over itself: for that there is the press)
				if math.abs(a) < 1.9 then
					dir = turn(dir, math.clamp(a, -0.14, 0.14))
				end
			end
			local go = H.clearDistance(p, dir, ab.speed * step)
			local was = p
			p += dir * go
			run += ab.speed * step
			local hit = {}
			for _, m in H.along(was, dir, math.max(4, go + 3), ab.width) do
				if not seen[m] then
					seen[m] = true
					table.insert(hit, m)
					c.hit(m, PASS[pass], was)
					if small(m) and alive(m) then
						H.push(m, was, { knock = 60, launch = true })
					end
				end
			end
			if #hit > 0 then
				c.say("toss", { at = p, dir = dir, k = pass, targets = T.spotsOf(hit) })
			end
			if e.k % 2 == 0 then
				c.say("run", { at = p + dir * ab.speed * step, dir = dir, time = step * 2, width = ab.width })
			end
			-- (the last time it stops where they aim)
			if pass >= ab.count and run > 8 and level(p, aimNow(c, ab.range)) < 7 then
				rear()
				return false
			end
			if run >= ab.range or go < ab.speed * step * 0.5 or level(p, c.root.Position) > ab.range * 1.2 then
				if pass >= ab.count then
					rear()
				else
					-- (at the end of its run it wheels by itself: back at whoever is there, or to them)
					local m = T.nearest(p - dir * 12, ab.range)
					local mp = m and H.monsterPos(m) or aimNow(c, ab.range)
					start(if level(mp, p) > 3 then flat(mp - p) else -dir)
				end
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				rear()
			end
		end)
		c.again(ab.duration - 0.2, "TURN", function()
			if pass > 0 and run >= 12 then
				if pass >= ab.count then
					rear()
					return false
				end
				local to = aimNow(c, ab.range)
				start(if level(to, p) > 6 then flat(to - p) else -dir)
			end
			return not over
		end)
	end

	function SQUIRE.court(c: any, ab: any)
		local r = ab.radius
		local n, over, t, readyAt = 0, false, 0, 0
		local WORDS = { "WOLF", "BEAR", "HAWK", "ALL OF THEM" }
		local pos = c.root.Position
		local first = H.monstersIn(pos, r)
		c.all(first, 0.14, pos)
		for _, m in first do
			shove(m, pos, 40)
		end
		c.say("come", { at = pos, dir = c.look, left = ab.duration + 1.5, radius = r, targets = T.spotsOf(first) })
		-- one of them does what it does best; k: how much of it (alone they do less)
		local function send(aim: any?, k: number)
			n += 1
			local to = aimed(c, aim, ab.range)
			if n == 1 then
				local list = H.monstersIn(to, r * 1.25)
				quiet(c, c.all, list, 0.18 * k, to)
				for _, m in list do
					local mp = H.monsterPos(m)
					if small(m) and mp then
						T.put(m, mp + flat(to - mp) * math.max(0, level(mp, to) - 4) * 0.75)
						H.stun(m, 0.6)
					else
						H.slow(m, 0.4, 2)
					end
				end
				c.say("wolf", { at = to, radius = r * 1.25, targets = T.spotsOf(list) })
			elseif n == 2 then
				c.say("bear", { at = to, radius = r, time = 0.4 })
				c.after(0.4, function()
					local list = H.monstersIn(to, r)
					quiet(c, c.all, list, 0.26 * k, to)
					for _, m in list do
						H.stun(m, if small(m) then 1.3 else 0.5)
					end
					c.say("stomp", { at = to, radius = r, targets = T.spotsOf(list) })
				end)
			elseif n == 3 then
				local m = strongest(to, r * 1.6) or prey(c, ab.range)
				local mp = m and alive(m) and H.monsterPos(m) or to
				c.say("hawk", { at = mp, time = 0.3 })
				c.after(0.3, function()
					if m and alive(m) then
						quiet(c, c.hit, m, 0.24 * k, mp)
						M.open(m, 1.18, 4)
					end
					c.say("dive", { at = m and H.monsterPos(m) or mp, targets = T.spotsOf(if m then { m } else {}) })
				end)
			else
				over = true
				local a = c.root.Position
				local dir = if level(to, a) > 2 then flat(to - a) else T.facing(c)
				local len = math.max(14, H.clearDistance(a, dir, ab.range))
				local b = a + dir * len
				local time = len / 62
				c.say("charge", { at = a, to = b, dir = dir, width = ab.width * 1.4, time = time })
				local met = {}
				local s = 0
				c.run(time + 0.05, 0.1, function()
					s += 0.1
					local front = len * math.min(1, s / time)
					for _, m in H.along(a, dir, front, ab.width * 1.4) do
						if not met[m] then
							met[m] = true
							quiet(c, c.hit, m, 0.34 * k, a)
							shove(m, a, 50)
						end
					end
					return true
				end, function()
					local list = H.monstersIn(b, r)
					quiet(c, c.all, list, 0.12 * k, b)
					toss(list, b)
					c.say("meet", { at = b, radius = r, targets = T.spotsOf(list) })
					c.after(1.4, function()
						c.say("gone", { at = b })
					end)
				end)
			end
			c.show({ word = WORDS[math.min(4, n + 1)], pips = n, of = 4 })
		end
		c.run(ab.duration, 0.5, function()
			t += 0.5
			if over then
				return false
			end
			-- (as long as they stand round you)
			for _, f in friends(c, c.root.Position, 12, true) do
				cover(f, 0.82, 0.8)
			end
			-- (nobody says a word: they go by themselves, one after another)
			if t >= ab.duration - 3.6 + 0.9 * n and t > readyAt then
				readyAt = t + 0.7
				send(nil, 0.65)
			end
			return not over
		end)
		c.show({ word = WORDS[1], pips = 0, of = 4 })
		c.again(ab.duration - 0.2, WORDS[1], function(aim)
			if t >= readyAt then
				readyAt = t + 0.5
				send(aim, 1)
			end
			return not over
		end)
	end

	-- ══ march ════════════════════════════════════════════════════════════════
	local MARCH: { [string]: (any, any) -> () } = {}
	function R.march(c, ab, form)
		MARCH[form](c, ab)
	end
	function MARCH.riders(c: any, ab: any)
		local a, dir = c.root.Position, c.look
		local len = math.max(12, H.clearDistance(a, dir, ab.range))
		local b = a + dir * len
		local TIME = len / 46
		local with, over = false, false
		local START = 0.25
		c.say("ride", { at = a, to = b, dir = dir, width = ab.width, time = TIME, left = START })
		local met = {}
		local t = -START
		c.run(TIME + START + 0.05, 0.05, function()
			t += 0.05
			if t <= 0 then
				return true
			end
			local front = len * math.min(1, t / TIME)
			for _, m in H.along(a, dir, front, ab.width) do
				if not met[m] then
					met[m] = true
					c.hit(m, 0.42, a)
				end
			end
			-- (whoever they have is in front of them, and closer together all the time)
			for m in met do
				local mp = alive(m) and small(m) and H.monsterPos(m)
				if mp then
					local way = mp - a
					local off = way - dir * way:Dot(dir)
					T.put(m, a + dir * (front + 1.5) + V(off.X, 0, off.Z) * 0.82)
				end
			end
			if with then
				T.go(c, a + dir * math.max(1, front - 3), dir)
			end
			return true
		end, function()
			over = true
			c.stopWaiting()
			local list = H.monstersIn(b, ab.radius)
			for m in met do
				-- (a big one they rode past takes the last blow where it stands)
				if alive(m) and not table.find(list, m) and not small(m) then
					table.insert(list, m)
				end
			end
			c.all(list, 0.5 + (if with then 0.25 else 0), b)
			toss(list, b)
			c.say("heap", { at = b, radius = ab.radius, k = if with then 2 else 1, targets = T.spotsOf(list) })
		end)
		c.again(TIME + START, "RIDE", function()
			if over then
				return false
			end
			with = true
			c.say("join", { at = c.root.Position, to = a + dir * len * math.clamp(t / TIME, 0, 1), dir = dir })
			return false
		end)
	end

	function MARCH.column(c: any, ab: any)
		local over = false
		c.say("form", { at = c.root.Position, dir = c.look, left = ab.duration + 1.6, width = ab.width })
		local ticks = math.floor(ab.duration / 0.5)
		local function charge(k: number, aim: any?)
			over = true
			c.stopWaiting()
			local a = c.root.Position
			local dir = T.toward(c, aim)
			local len = math.max(14, H.clearDistance(a, dir, ab.range))
			local time = len / 52
			local b = a + dir * len
			c.say("charge", { at = a, to = b, dir = dir, width = ab.width, time = time })
			local met, t = {}, 0
			c.run(time + 0.05, 0.1, function()
				t += 0.1
				for _, m in H.along(a, dir, len * math.min(1, t / time), ab.width) do
					if not met[m] then
						met[m] = true
						c.hit(m, 0.45 * k, a)
						shove(m, a, 70)
					end
				end
				return true
			end, function()
				local list = H.monstersIn(b, ab.radius)
				c.all(list, 0.2 * k, b)
				toss(list, b)
				c.say("heap", { at = b, radius = ab.radius, k = 1, targets = T.spotsOf(list) })
				c.after(1, function()
					c.say("gone", { at = b })
				end)
			end)
		end
		c.run(ab.duration, 0.5, function()
			if over then
				return false
			end
			local at, look = c.root.Position, flat(c.root.CFrame.LookVector)
			local list = H.along(at, look, 17, ab.width)
			c.all(list, 0.5 / ticks, at, true)
			for _, m in list do
				if small(m) then
					H.push(m, at, { knock = 34 })
				else
					H.slow(m, 0.45, 0.7)
				end
			end
			-- (who is behind them)
			local safe = {}
			for _, f in friends(c, at - look * 6, 16, true) do
				if (f.root.Position - at):Dot(look) < 5 then
					cover(f, 0.72, 0.7)
					table.insert(safe, f)
				end
			end
			c.say("push", { at = at, dir = look, targets = T.spotsOf(list), healed = rootsOf(safe) })
			return true
		end, function(ok: boolean)
			if ok and not over then
				charge(0.6, nil)
			end
		end)
		c.again(ab.duration - 0.1, "CHARGE", function(aim)
			charge(1, aim)
			return false
		end)
	end

	local EVERY = 0.95 -- one rank after another
	function MARCH.waves(c: any, ab: any)
		local pos, look = c.root.Position, c.look
		local gate = pos - look * 9
		local sent, fallen, over, t = 0, 0, false, 0
		local lastTo = pos + look * 20
		c.say("gate", { at = gate, dir = look, left = EVERY * ab.count + 0.8, radius = ab.radius, width = ab.width })
		c.onFell(ab.duration, function()
			fallen = math.min(5, fallen + 1)
			return true
		end)
		-- (one rank, or `n` of them side by side; what it meets on its way it runs over)
		local function rank(aim: any?, n: number)
			sent += n
			local k = sent
			local to = aimed(c, aim, ab.range)
			local way = to - gate
			local dir = flat(way)
			local len = math.max(18, math.min(ab.range, level(to, gate) + 10))
			local wide = ab.width * (if n > 1 then 2.1 else 1)
			local time = len / 44
			local b = gate + dir * len
			lastTo = b
			c.say("rank", { at = gate, to = b, dir = dir, width = wide, time = time, k = k, of = n })
			local met, s = {}, 0
			local share = (0.17 + (if n > 1 then 0.12 * (n - 1) else 0)) * (1 + 0.06 * fallen)
			c.run(time + 0.05, 0.1, function()
				s += 0.1
				for _, m in H.along(gate, dir, len * math.min(1, s / time), wide) do
					if not met[m] then
						met[m] = true
						c.hit(m, share, gate, n == 1)
						shove(m, gate, 44)
					end
				end
				return true
			end)
			c.show({ pips = sent, of = ab.count })
			return time
		end
		local function salute(after: number)
			over = true
			c.stopWaiting()
			c.after(after + 0.15, function()
				-- (all of them where the last one stopped: weapons up)
				local list = H.monstersIn(lastTo, ab.radius)
				c.all(list, 0.26, lastTo)
				toss(list, lastTo)
				local got = friends(c, c.root.Position, 60, true)
				for _, f in got do
					if f.p then
						H.addBuff(f.p.player, { dmg = 1.15 }, 6)
					else
						H.buffNpc(f.n, { dmg = 1.15 }, 6)
					end
				end
				c.say("salute", { at = lastTo, dir = look, radius = ab.radius, k = 1 + fallen / 5, targets = T.spotsOf(list), healed = rootsOf(got) })
				c.after(1.8, function()
					c.say("gone", { at = lastTo })
				end)
			end)
		end
		c.run(EVERY * ab.count + 0.6, 0.05, function()
			if over then
				return false
			end
			t += 0.05
			if t >= 0.5 + EVERY * sent then
				local at = aimNow(c, ab.range)
				local time = rank({ at.X, at.Y, at.Z }, 1)
				if sent >= ab.count then
					salute(time)
				end
			end
			return not over
		end)
		c.msg.steer = EVERY * ab.count
		c.again(EVERY * (ab.count - 1), "ALL AT ONCE", function(aim)
			if sent < 1 or sent >= ab.count then
				return true
			end
			salute(rank(aim, ab.count - sent))
			return false
		end)
	end

	-- the banner: a host that gathers while they fight, and is let go once
	function MARCH.banner(c: any, ab: any)
		local look = c.look
		local at = c.root.Position + look * 5
		local n, t, nextAt, over = 0, 0, 0, false
		local first = H.monstersIn(at, ab.radius * 0.6)
		c.all(first, 0.16, at)
		toss(first, at)
		c.say("plant", { at = at, dir = look, left = ab.duration + 2.6, radius = ab.radius, k = ab.count, targets = T.spotsOf(first) })
		local function join()
			if over or n >= ab.count then
				return
			end
			n += 1
			nextAt = t + 1.8
			c.say("arrive", { at = at, dir = look, k = n })
			c.show({ pips = n, of = ab.count })
		end
		join()
		local soon = 0
		c.onBlow(ab.duration, function(_m: any, _amount: number, _basic: boolean)
			if not c.mine and t >= soon then
				soon = t + 0.35
				join()
			end
			return not over
		end)
		-- (half of what a banner that only stands there would give: this one also fights)
		local might = { dmg = 1 + ((ab.buff and ab.buff.dmg or 1.2) - 1) * 0.5 }
		local function charge(aim: any?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local to = aimed(c, aim, ab.range)
			local way = to - at
			local dir = if way.Magnitude > 4 then flat(way) else T.facing(c)
			local len = math.max(20, H.clearDistance(at, dir, math.min(ab.range, level(to, at) + 12)))
			local time = len / 50
			local b = at + dir * len
			c.say("charge", { at = at, to = b, dir = dir, width = ab.width, time = time, k = n })
			local share = 0.3 + 0.07 * n
			local met, s = {}, 0
			c.run(time + 0.05, 0.1, function()
				s += 0.1
				for _, m in H.along(at, dir, len * math.min(1, s / time), ab.width) do
					if not met[m] then
						met[m] = true
						c.hit(m, share, at)
						shove(m, at, 60)
					end
				end
				return true
			end, function()
				local list = H.monstersIn(b, ab.radius)
				c.all(list, 0.03 * n, b)
				toss(list, b)
				c.say("heap", { at = b, radius = ab.radius * (0.5 + 0.0625 * n), k = 2, targets = T.spotsOf(list) })
				c.after(1, function()
					c.say("gone", { at = b })
				end)
			end)
		end
		c.run(ab.duration, 0.25, function(_left: number, e: any)
			if over then
				return false
			end
			t += 0.25
			e.k = (e.k or 0) + 1
			if t >= nextAt then
				join() -- (they come without a blow too, only slower)
			end
			if e.k % 4 == 1 then
				for _, f in friends(c, at, ab.radius, true) do
					if f.p then
						H.addBuff(f.p.player, might, 1.4)
					else
						H.buffNpc(f.n, might, 1.4)
					end
				end
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				charge(nil)
			end
		end)
		c.again(ab.duration - 0.1, "ALL CHARGE", function(aim)
			charge(aim)
			return false
		end)
	end
end
