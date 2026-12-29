--[[
	PLAYS OF SHOT AND SPELL, ON THE SERVER: the great spells of the schools (BitLeveling, ORIGINAL).
	Hunter/PlaysMagic7 says what each is. Installed by server/HunterLive/PlaysMagic with what those before it
	made (M).

		flood      the water rises, they float; it all runs down one hole
		whiteout   snow that blows where you look; whoever is in it long enough freezes
		icepeak    up on a peak of ice, three avalanches down its sides
		runes      a rune on each: one sets off the next, harder every time
		circles    three circles behind you that do what you do
		rink       the floor is ice: you skate, they slide
		liverod    lightning strikes you and leaps on to all who are near
		pools      every drop leaves a pool, and pools join

	All of a play's hits on one foe come to about 1.1 of the move when it is played well: an A-rank's whole
	cast stays under Scaling.RANKED_MOST by that. S is server/HunterLive/PlaysBlades' own set (fly, limp, move).
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, S, flat, small, rng = T.H, T.S, T.flat, T.small, T.rng
	local V = Vector3.new
	local level, quiet = M.level, M.quiet
	local clock = os.clock
	local MOST = 14 -- (foes one of these moves about at once)

	local function round(a: number): Vector3
		return V(math.cos(a), 0, math.sin(a))
	end
	local function alive(list: { any }): { any }
		local out = {}
		for _, m in list do
			if m.hum.Health > 0 and H.monsterPos(m) then
				table.insert(out, m)
			end
		end
		return out
	end
	local function keys(set: { [any]: any }): { any }
		local out = {}
		for m in set do
			table.insert(out, m)
		end
		return alive(out)
	end
	local function flung(list: { any }, from: Vector3)
		for i, m in list do
			if i <= MOST and small(m) and m.hum.Health > 0 then
				H.push(m, from, { launch = true })
				m.airUntil = clock() + 0.9
			end
		end
	end

	-- ══ flood: the water rises ═══════════════════════════════════════════════
	local DEEP, RISE = 0.4, 1.3 -- (how high it stands, and how soon: over your feet, one low sheet and never a wall)
	function R.flood(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local held: { [any]: any } = {}
		local n, age, ticks, over = 0, 0, 0, false
		local wet = 0.42 / (ab.duration / 0.5)
		c.msg.steer = ab.duration
		c.say("rise", { at = at, dir = c.look, radius = ab.radius, left = ab.duration + 1.4, time = RISE, width = DEEP })
		local function drain()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local high = math.min(1, age / (ab.duration * 0.7))
			local goal = M.aimNow(c, ab.range * 1.5)
			local off = V(goal.X - at.X, 0, goal.Z - at.Z)
			local hole = at + (if off.Magnitude > 0.1 then off.Unit * math.min(off.Magnitude, ab.radius * 0.6) else V(0, 0, 0))
			local list, from = H.monstersIn(at, ab.radius), {}
			for i, m in list do
				local mp = H.monsterPos(m)
				if mp and small(m) and i <= MOST then
					local w = V(mp.X - hole.X, 0, mp.Z - hole.Z)
					from[m] = { a = math.atan2(w.Z, w.X), r = w.Magnitude, y = mp.Y, floor = if held[m] then held[m].floor else mp.Y }
					H.stun(m, 1.1)
				end
			end
			c.say("drain", { at = hole, to = at, radius = ab.radius, time = 0.7, k = high })
			local t = 0
			c.run(0.7, 0.05, function()
				t = math.min(0.7, t + 0.05)
				local k = t / 0.7
				for m, o in from do
					if m.hum.Health > 0 and m.model.PrimaryPart then
						-- (round and round, faster and further in)
						S.move(m, V(hole.X, o.y + (o.floor - o.y) * k * k, hole.Z) + round(o.a + k * k * 5) * (o.r * (1 - k * k) + 1.4 * k))
					end
				end
				return t < 0.7
			end, function(ok: boolean)
				if not ok then
					return
				end
				local r = ab.radius * 0.5
				local hit = H.monstersIn(hole, r)
				for m in from do
					if m.hum.Health > 0 and H.monsterPos(m) and not table.find(hit, m) then
						table.insert(hit, m)
					end
				end
				c.all(hit, 0.4 + 0.27 * high, hole)
				flung(hit, hole)
				c.say("gulp", { at = hole, radius = r, k = high, targets = T.spotsOf(hit) })
			end)
		end
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			age += 0.1
			ticks += 1
			local h = (DEEP + 0.6) * math.min(1, age / RISE)
			local list = H.monstersIn(at, ab.radius)
			for _, m in list do
				local mp = H.monsterPos(m)
				if not mp then
					continue
				elseif not small(m) or (not held[m] and n >= MOST) then
					H.slow(m, 0.5, 0.4)
				else
					if not held[m] then
						n += 1
						held[m] = { floor = mp.Y, k = n }
						S.limp(m, V(1, 0, 0), ab.duration)
					end
					local o = held[m]
					S.move(m, V(mp.X, o.floor + h + math.sin(age * 2.6 + o.k * 1.7) * 0.4, mp.Z))
					H.stun(m, 0.3)
					m.airUntil = clock() + 0.3
				end
			end
			if ticks % 5 == 0 then
				c.all(list, wet, at, true)
			end
			if ticks % 3 == 0 and level(c.root.Position, at) < ab.radius then
				H.addBuff(c.player, { speed = 1.35 }, 0.5)
			end
			return true
		end, function(ok: boolean)
			if ok then
				drain()
			elseif not over then
				for m, o in held do
					local mp = H.monsterPos(m)
					if mp then
						S.move(m, V(mp.X, o.floor, mp.Z))
					end
				end
			end
		end)
		c.again(ab.duration - 0.05, "PULL THE PLUG", function()
			drain()
		end)
	end

	-- ══ whiteout: snow that blows where you look ═════════════════════════════
	local FREEZE = 2.1 -- (so long in it, and one is solid)
	function R.whiteout(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local cold: { [any]: number } = {}
		local iced: { [any]: boolean } = {}
		local n, ticks, over = 0, 0, false
		local bite = 0.42 / (ab.duration / 0.5)
		c.msg.steer = ab.duration
		c.say("blow", { at = at, dir = T.facing(c), radius = ab.radius, left = ab.duration + 0.5 })
		local function gust()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local way = T.facing(c)
			c.say("gust", { at = at, dir = way, radius = ab.radius, time = 0.24 })
			c.after(0.24, function()
				local list, broke = H.monstersIn(at, ab.radius), {}
				for m in iced do
					if m.hum.Health > 0 and H.monsterPos(m) and not table.find(list, m) then
						table.insert(list, m)
					end
				end
				for i, m in list do
					local mp = H.monsterPos(m)
					local solid = (cold[m] or 0) >= 1
					c.hit(m, if solid then 0.74 else 0.38, at)
					if solid then
						table.insert(broke, m)
					end
					if mp and small(m) and i <= MOST and m.hum.Health > 0 then
						local free = S.way(mp, way, if solid then 11 else 6, m)
						S.fly(c, m, mp + way * math.max(0, free - 0.5), 2.5, 0.42, nil, nil, 0.5)
					end
				end
				c.say("shatter", { at = at, dir = way, radius = ab.radius, targets = T.spotsOf(broke), k = math.min(1, #broke / 4) })
			end)
		end
		c.run(ab.duration, 0.1, function(left: number)
			if over then
				return false
			end
			ticks += 1
			local wind = T.facing(c)
			local list = H.monstersIn(at, ab.radius)
			local new = {}
			for i, m in list do
				local mp = H.monsterPos(m)
				if not mp then
					continue
				end
				cold[m] = (cold[m] or 0) + 0.1 / FREEZE
				H.slow(m, 0.45, 0.4)
				if not iced[m] and cold[m] >= 1 then
					iced[m] = true
					n += 1
					if small(m) then
						H.stun(m, left + 0.6)
					end
					table.insert(new, m)
				elseif not iced[m] and small(m) and i <= MOST and ticks % 2 == 0 and H.clearDistance(mp, wind, 3) >= 2.9 then
					-- (it leans on them all the time; whoever is ice stands)
					S.move(m, mp + wind * 0.55)
				end
			end
			if #new > 0 then
				c.say("ice", { at = at, targets = T.spotsOf(new), k = n, left = left + 0.5 })
			end
			if ticks % 3 == 0 then
				c.say("wind", { at = at, dir = wind, time = 0.3 })
			end
			if ticks % 5 == 0 then
				c.all(list, bite, at, true)
			end
			return true
		end, function(ok: boolean)
			if ok then
				gust()
			end
		end)
		c.again(ab.duration - 0.05, "BREAK THE ICE", function()
			gust()
		end, 1.2)
	end

	-- ══ icepeak: three avalanches ════════════════════════════════════════════
	function R.icepeak(c, ab, _form)
		local me = c.root.Position
		local r, n, over = ab.radius, ab.count, false
		c.msg.steer = ab.duration
		c.say("peak", { at = me, dir = c.look, radius = r * 0.45, left = ab.duration + 0.7, k = n })
		H.tell(c.player, { fx = "playMove", kind = "sky", time = ab.duration })
		c.after(0.14, function()
			local list = H.monstersIn(me, r * 0.45)
			c.all(list, 0.18, me)
			for _, m in list do
				H.slow(m, 0.4, 3)
			end
			flung(list, me)
		end)
		local function slide(way: Vector3, share: number)
			-- (the first slide carries them off: the next ones have to get there too)
			local len = math.max(8, H.clearDistance(me, way, r * 2))
			local gone, seen = 0, {}
			c.say("slide", { at = me, to = me + way * len, dir = way, width = ab.width, range = len, time = 0.6, k = n })
			c.run(0.62, 0.1, function()
				gone = math.min(len, gone + len / 6)
				for i, m in H.along(me, way, gone, ab.width) do
					if not seen[m] then
						seen[m] = true
						c.hit(m, share, me)
						local mp = H.monsterPos(m)
						if mp and small(m) and i <= MOST and m.hum.Health > 0 then
							-- (carried a little way down, and buried where it stops)
							local free = S.way(mp, way, 9, m)
							S.fly(c, m, mp + way * math.max(0, free - 0.5), 1.6, 0.35, nil, nil, 0.9)
						end
					end
				end
				return gone < len
			end)
		end
		local function breaks()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			H.tell(c.player, { fx = "playMove", kind = "stop" })
			H.tell(c.player, { fx = "playMove", kind = "dive", dir = { 0, 0, 0 } })
			c.say("crack", { at = me, radius = r * 0.55, time = 0.22 })
			c.after(0.22, function()
				local list = H.monstersIn(me, r * 0.55)
				c.all(list, 0.12, me) -- (bodies are hit as wide as they are: the ones it carried off are often still in reach)
				flung(list, me)
				c.say("break", { at = me, radius = r * 0.55, targets = T.spotsOf(list) })
			end)
		end
		c.again(ab.duration - 0.3, "AVALANCHE", function()
			if over or n <= 0 then
				return false
			end
			slide(T.facing(c), 1 / ab.count)
			n -= 1
			c.show({ pips = n, of = ab.count })
			if n <= 0 then
				c.after(0.75, breaks)
			end
			return n > 0
		end)
		c.show({ pips = n, of = ab.count })
		c.after(ab.duration - 0.25, function()
			-- (what you kept back comes down by itself, at whoever is nearest)
			if not over and n > 0 then
				local m = T.nearest(me, r)
				local mp = m and H.monsterPos(m)
				slide(if mp then flat(mp - me) else T.facing(c), 0.5 * n / ab.count)
				n = 0
			end
			c.after(0.3, breaks)
		end)
	end

	-- ══ runes: one sets off the next ═════════════════════════════════════════
	local EACH = 2 -- (runes one foe can have on it in all)
	function R.runes(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local on: { [any]: boolean } = {}
		local due: { [any]: number } = {}
		local count: { [any]: number } = {}
		local over = false
		local function write(list: { any })
			for _, m in list do
				on[m] = true
			end
			if #list > 0 then
				c.say("write", { at = at, targets = T.spotsOf(list), left = ab.duration })
			end
		end
		local first = H.monstersIn(at, ab.radius)
		c.say("open", { at = at, dir = c.look, radius = ab.radius, left = ab.duration + 0.4 })
		c.all(first, 0.12, at)
		while #first > MOST do
			table.remove(first)
		end
		write(first)
		local boom: any
		function boom(m: any, depth: number)
			local mp = on[m] and H.monsterPos(m)
			if not mp then
				return
			end
			on[m] = nil
			count[m] = (count[m] or 0) + 1
			due[m] = clock() + 0.9
			quiet(c, c.hit, m, 0.36 + 0.04 * math.min(3, depth), mp)
			local near = {}
			for _, o in H.monstersIn(mp, ab.jump) do
				if o ~= m and on[o] then
					table.insert(near, o)
					c.after(0.17, function()
						boom(o, depth + 1)
					end)
				end
			end
			c.say("rune", { at = mp, k = depth, radius = 4 + math.min(3, depth), targets = T.spotsOf(near) })
		end
		local function all()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local list = keys(on)
			table.sort(list, function(a, b)
				return level(H.monsterPos(a) or at, at) < level(H.monsterPos(b) or at, at)
			end)
			for i, m in list do
				c.after(math.min(0.5, i * 0.05), function()
					boom(m, 1)
				end)
			end
			c.after(0.6, function()
				local hit = H.monstersIn(at, ab.radius)
				c.all(hit, 0.24, at)
				flung(hit, at)
				c.say("last", { at = at, radius = ab.radius, targets = T.spotsOf(hit) })
			end)
		end
		c.onBlow(ab.duration, function(m: any)
			if over then
				return false
			end
			if not c.mine and on[m] then
				c.after(0.04, function()
					boom(m, 0)
				end)
			end
			return true
		end)
		c.run(ab.duration, 0.3, function()
			if over then
				return false
			end
			-- (a new one is written over whoever comes in, and once more over whoever is left)
			local new = {}
			for _, m in H.monstersIn(at, ab.radius) do
				if not on[m] and (count[m] or 0) < EACH and clock() >= (due[m] or 0) and #new < 8 then
					table.insert(new, m)
				end
			end
			write(new)
			return true
		end, function(ok: boolean)
			if ok then
				all()
			end
		end)
		c.again(ab.duration - 0.05, "ALL OF THEM", function()
			all()
		end)
	end

	-- ══ circles: they do what you do ═════════════════════════════════════════
	function R.circles(c, ab, _form)
		local over, turnOf, nextAt, echoes, copies, again = false, 0, 0, 0, 0, false
		c.msg.steer = ab.duration + 0.5
		c.say("open", { at = c.root.Position, dir = c.look, left = ab.duration + 1 })
		local function beam(m: any, share: number)
			local mp = H.monsterPos(m)
			if not mp or over then
				return
			end
			turnOf = turnOf % 3 + 1
			c.say("echo", { at = c.root.Position, to = mp, dir = T.facing(c), k = turnOf })
			c.after(0.08, function()
				quiet(c, c.hit, m, share, c.root.Position, true)
			end)
		end
		c.onBlow(ab.duration, function(m: any)
			if over then
				return false
			end
			if not c.mine and echoes < 8 and clock() >= nextAt then
				nextAt = clock() + 0.2
				echoes += 1
				beam(m, 0.05)
			end
			return true
		end)
		-- (three skills come out of them again; not a step, and not another great one)
		c.onCast(ab.duration, function(_move: any, slot: string)
			if over or copies >= 3 then
				return false
			elseif again or slot == c.slot or slot == "G" or slot == "E" then
				return true
			end
			copies += 1
			c.say("copy", { at = c.root.Position, dir = T.facing(c), k = copies })
			c.after(0.05, function()
				local l = T.last(c.player)
				if not l or l.slot ~= slot then
					return
				end
				c.after(0.35, function()
					again = true
					local ok, err = pcall(M.replay, c, l.c, 0.35, M.streamed(c) or c.aim)
					again = false
					if not ok then
						error(err, 0)
					end
				end)
			end)
			return copies < 3
		end)
		local function fire()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("aim", { at = c.root.Position, dir = T.facing(c), time = 0.42 })
			c.after(0.42, function()
				local me, way = c.root.Position, T.facing(c)
				local len = H.clearDistance(me, way, ab.range)
				local list = H.along(me, way, len, ab.width * 1.5)
				c.all(list, 0.64, me)
				for _, m in list do
					H.push(m, me, { knock = 34 })
				end
				c.say("fire", { at = me, dir = way, range = len, width = ab.width * 1.5, targets = T.spotsOf(list) })
			end)
		end
		local t = 0
		c.run(ab.duration, 0.2, function()
			if over then
				return false
			end
			-- (they aren't idle while you are: one beam a second by themselves)
			t += 0.2
			if t >= 1 then
				t = 0
				local m = H.nearestAhead(c.root.Position, T.facing(c), ab.range, 0.3)
				if m then
					beam(m, 0.03)
				end
			end
			return true
		end, function(ok: boolean)
			if ok then
				fire()
			end
		end)
		c.again(ab.duration - 0.05, "FIRE ALL", function()
			fire()
		end)
	end

	-- ══ rink: on thin ice ════════════════════════════════════════════════════
	function R.rink(c, ab, _form)
		local at = c.root.Position
		local last, over, ticks = at, false, 0
		local cool: { [any]: number } = {}
		local knocks: { [any]: number } = {}
		local bite = 0.16 / (ab.duration / 0.5)
		c.say("freeze", { at = at, dir = c.look, radius = ab.radius, left = ab.duration + 0.6 })
		local function breaks(share: number)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("crack", { at = at, radius = ab.radius, time = 0.3 })
			c.after(0.3, function()
				local list = H.monstersIn(at, ab.radius)
				c.all(list, share, at)
				flung(list, at)
				c.say("break", { at = at, radius = ab.radius, targets = T.spotsOf(list) })
			end)
		end
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			ticks += 1
			local me = c.root.Position
			local v = V(me.X - last.X, 0, me.Z - last.Z) / 0.1
			last = me
			if ticks % 2 == 0 and level(me, at) < ab.radius + 3 then
				H.addBuff(c.player, { speed = 1.7 }, 0.35)
			end
			local list = H.monstersIn(at, ab.radius)
			for i, m in list do
				local mp = H.monsterPos(m)
				if not mp then
					continue
				end
				H.slow(m, 0.5, 0.4)
				if v.Magnitude > 9 and level(mp, me) < 6 and (cool[m] or 0) < clock() and (knocks[m] or 0) < 4 then
					cool[m] = clock() + 0.8
					knocks[m] = (knocks[m] or 0) + 1
					c.hit(m, 0.15, me)
					local way = flat(v.Unit + flat(mp - me) * 0.8)
					local to = mp
					if small(m) and i <= MOST and m.hum.Health > 0 then
						to = mp + way * math.max(0, S.way(mp, way, 17, m) - 0.5)
						S.fly(c, m, to, 0.2, 0.6, function(o: any, where: Vector3)
							c.hit(o, 0.07, where, true)
							H.stun(o, 0.5)
							c.say("bump", { at = where })
						end, nil, 0.4)
					end
					c.say("knock", { at = mp, to = to, dir = way, time = 0.6 })
				end
			end
			if ticks % 5 == 0 then
				c.all(list, bite, at, true)
			end
			return true
		end, function(ok: boolean)
			if ok then
				breaks(0.4)
			end
		end)
		c.again(ab.duration - 0.05, "BREAK THE ICE", function()
			breaks(0.46)
		end)
	end

	-- ══ liverod: it strikes you, and leaps on ════════════════════════════════
	function R.liverod(c, ab, _form)
		local last, over, nextAt, run = c.root.Position, false, 0.25, 0
		local charged: { [any]: number } = {}
		local n = math.max(1, math.floor((ab.duration - 0.2) / 0.65))
		local t, k = 0, 0
		local near = ab.radius * 0.55
		c.say("storm", { at = last, dir = c.look, radius = near, left = ab.duration + 0.6, range = ab.radius })
		local function great()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("call", { at = c.root.Position, radius = ab.radius, time = 0.36 })
			c.after(0.36, function()
				local me = c.root.Position
				local list = H.monstersIn(me, ab.radius)
				for _, m in list do
					c.hit(m, 0.34 + 0.12 * math.min(1, (charged[m] or 0) / 4), me + V(0, 20, 0))
					if small(m) then
						H.stun(m, 0.9)
					end
				end
				c.say("great", { at = me, radius = ab.radius, targets = T.spotsOf(list) })
			end)
		end
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			t += 0.1
			local me = c.root.Position
			run += level(me, last)
			last = me
			if t >= nextAt and k < n then
				nextAt = t + 0.65
				k += 1
				-- (the further you ran since the last, the harder it leaps)
				local far = math.min(1, run / 8)
				run = 0
				local list = H.monstersIn(me, near)
				c.all(list, (0.5 + 0.34 * far) / n, me + V(0, 20, 0), k > 1)
				for _, m in list do
					charged[m] = (charged[m] or 0) + 1
				end
				c.say("strike", { at = me, radius = near, k = far, targets = T.spotsOf(list) })
			end
			return true
		end, function(ok: boolean)
			if ok then
				great()
			end
		end)
		c.again(ab.duration - 0.05, "THE GREAT BOLT", function()
			great()
		end)
	end

	-- ══ pools: what falls stays, and joins ═══════════════════════════════════
	function R.pools(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local list: { any } = {}
		local id, ticks, over = 0, 0, false
		local widest = ab.radius * 0.62
		local bite = 0.5 / (ab.duration / 0.4)
		c.say("clouds", { at = at, dir = c.look, radius = ab.radius, left = ab.duration + 0.5 })
		-- (the biggest pool a foe stands in, and how big it is, 0 to 1)
		local function under(m: any): number?
			local mp = H.monsterPos(m)
			local best: number? = nil
			for _, p in list do
				if mp and level(mp, p.at) < p.r + 1 then
					best = math.max(best or 0, p.r / widest)
				end
			end
			return best
		end
		local function drop(p: Vector3)
			c.say("drop", { at = p, time = 0.32 })
			c.after(0.32, function()
				if over then
					return
				end
				c.all(H.monstersIn(p, 3.4), 0.01, p, true)
				local new, gone = { at = p, r = 2.9 }, {}
				local again = true
				while again do
					again = false
					for i, o in list do
						if level(o.at, new.at) < (o.r + new.r) * 0.86 then
							local a, b = o.r * o.r, new.r * new.r
							new.at = (o.at * a + new.at * b) / (a + b)
							new.r = math.min(widest, math.sqrt(a + b) * 1.05)
							table.insert(gone, o.k)
							table.remove(list, i)
							again = true
							break
						end
					end
				end
				id += 1
				new.k = id
				table.insert(list, new)
				c.say("pool", { at = new.at, radius = new.r, k = id, gone = gone, of = new.r / widest })
			end)
		end
		local function boil()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local spots, sizes = {}, {}
			for i, p in list do
				if i <= 10 then
					table.insert(spots, { p.at.X, p.at.Y, p.at.Z })
					table.insert(sizes, math.floor(p.r * 10) / 10)
				end
			end
			c.say("boil", { at = at, radius = ab.radius, time = 0.36, pools = spots, sizes = sizes })
			c.after(0.36, function()
				local hit = {}
				for _, m in H.monstersIn(at, ab.radius * 1.3) do
					local big = under(m)
					if big then
						c.hit(m, 0.38 + 0.26 * math.min(1, big), at)
						table.insert(hit, m)
					elseif level(H.monsterPos(m) or at, at) < ab.radius then
						c.hit(m, 0.2, at) -- (in between the pools: only the steam)
					end
				end
				flung(hit, at)
				c.say("burst", { at = at, radius = ab.radius, pools = spots, sizes = sizes, targets = T.spotsOf(hit) })
			end)
		end
		c.run(ab.duration, 0.1, function(left: number)
			if over then
				return false
			end
			ticks += 1
			if ticks % 3 == 1 and left > 0.35 then
				-- (two drops in three look for somebody)
				local near = H.monstersIn(at, ab.radius)
				local m = near[rng:NextInteger(1, math.max(1, #near))]
				local mp = m and H.monsterPos(m)
				local o = round(rng:NextNumber() * 6.3)
				if mp and ticks % 9 ~= 1 then
					local p = mp + o * 1.6
					drop(V(p.X, at.Y, p.Z))
				else
					drop(at + o * ab.radius * 0.92 * math.sqrt(rng:NextNumber()))
				end
			end
			if ticks % 4 == 0 then
				for _, m in H.monstersIn(at, ab.radius * 1.3) do
					local big = under(m)
					if big then
						c.hit(m, bite * (0.6 + 0.4 * math.min(1, big)), at, true)
						H.slow(m, 0.6, 0.6)
					end
				end
			end
			return true
		end, function(ok: boolean)
			if ok then
				boil()
			end
		end)
		c.again(ab.duration - 0.05, "BOIL OVER", function()
			boil()
		end, 1.4)
	end
end
