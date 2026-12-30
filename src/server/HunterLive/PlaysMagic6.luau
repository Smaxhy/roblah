--[[
	PLAYS OF SHOT AND SPELL, ON THE SERVER: the last part (BitLeveling, ORIGINAL), the great ones.
	Hunter/PlaysMagic6 says what each is. Installed by server/HunterLive/PlaysMagic with what those before it
	made (M).

		encore     a great book: your last three skills again, then it slams shut
		prism      seven beams that close on one point while you hold
		cyclone    a storm you steer; it takes them up, and hurls them
		swallow    a point of nothing that keeps the blows you feed it
		toll       a bell: in time with it, it tolls louder
		orbits     three stars round you that fire when they stand in one line
		arcway     eight leaps, a pillar at each, and a roof that comes down
		sunrise    the sun comes up, sets all alight, and at noon they burst
		flights    as many flights of arrows as you can press
		overcast   a black sky your blows load
		windwall   a wall of wind from behind you to the far end

	S is server/HunterLive/PlaysBlades' own set (fly, limp, move ...).
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, P, S, flat, turn, small = T.H, T.P, T.S, T.flat, T.turn, T.small
	local V = Vector3.new
	local level, quiet, open, spots, nearest = M.level, M.quiet, M.open, M.spots, M.nearestOf
	local clock = os.clock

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
	-- a place `far` that way from here, on this side of any wall
	local function upTo(from: Vector3, dir: Vector3, far: number): Vector3
		return from + dir * math.max(0, H.clearDistance(from, dir, far))
	end

	-- ══ encore: the great book ═══════════════════════════════════════════════
	-- the last three skills of each Hunter, the newest last (never an ultimate, never one that came by itself)
	local shelf: { [any]: { any } } = setmetatable({}, { __mode = "k" }) :: any
	do
		local run = P.run
		function P.run(c: any): boolean
			local went = run(c)
			if went and not c.encore and c.slot ~= "G" then
				local s = shelf[c.player] or {}
				shelf[c.player] = s
				for i = #s, 1, -1 do
					if s[i].c.ab.id == c.ab.id then
						table.remove(s, i)
					end
				end
				table.insert(s, { c = c, t = clock() })
				if #s > 3 then
					table.remove(s, 1)
				end
			end
			return went
		end
	end
	function R.encore(c, ab, _form)
		local pages: { any } = {}
		for _, s in shelf[c.player] or {} do
			if clock() - s.t < 60 then
				table.insert(pages, s)
			end
		end
		local n, since, over = 0, 0.25, false
		c.msg.steer = ab.duration + 0.4
		c.say("open", { at = c.root.Position, to = M.aimNow(c, ab.range), dir = c.look, left = ab.duration + 0.6, radius = ab.radius, k = #pages })
		local function shut()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = M.aimNow(c, ab.range)
			c.say("shut", { at = at, dir = T.facing(c), time = 0.34, radius = ab.radius })
			c.after(0.34, function()
				local list = H.monstersIn(at, ab.radius)
				c.all(list, 0.6, at)
				for _, m in list do
					H.push(m, at, { knock = 30 })
				end
				c.say("slam", { at = at, dir = T.facing(c), radius = ab.radius, targets = T.spotsOf(list) })
			end)
		end
		local function page()
			n += 1
			since = 0
			local me, at = c.root.Position, M.aimNow(c, ab.range)
			local s = pages[n]
			-- (a page with nothing on it is three beams; one with a skill on it, that skill, and a beam)
			local struck, seen = {}, {}
			for _ = 1, if s then 1 else 3 do
				local m = nearest(H.monstersIn(at, ab.radius + 4), at, function(o)
					return not seen[o]
				end)
				if m then
					seen[m] = true
					table.insert(struck, m)
				end
			end
			c.all(struck, if s then 0.12 else 0.2, me)
			c.say("page", { at = me, to = at, dir = T.facing(c), k = n, of = if s then 1 else 0, targets = T.spotsOf(struck) })
			if s then
				M.replay(c, s.c, 0.5, M.streamed(c) or c.aim)
			end
		end
		c.run(ab.duration + 0.3, 0.1, function()
			if over then
				return false
			end
			since += 0.1
			if since >= 0.85 then
				if n >= 3 then
					shut()
					return false
				end
				page()
			end
			return true
		end, function(ok: boolean)
			if ok then
				shut()
			end
		end)
		c.again(ab.duration, "NEXT PAGE", function()
			if over then
				return false
			elseif n >= 3 then
				shut()
				return false
			end
			page()
			return true
		end)
	end

	-- ══ prism: seven beams close on one point ════════════════════════════════
	function R.prism(c, ab, _form)
		local t, narrow, over = 0, 0, false
		c.msg.hold, c.msg.steer = ab.hold, ab.hold + 0.5
		c.say("rise", { at = c.root.Position, dir = c.look, range = ab.range, left = ab.hold + 0.6, time = ab.hold })
		local function flash()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local me, way = c.root.Position, T.facing(c)
			local len = H.clearDistance(me, way, ab.range)
			local list = H.along(me, way, len, ab.radius * (1.1 - 0.5 * narrow))
			c.all(list, 0.45 + 0.15 * narrow, me)
			for _, m in list do
				if small(m) then
					H.stun(m, 0.4 + 0.6 * narrow)
				end
			end
			c.say("white", { at = me, dir = way, range = len, width = ab.radius, k = narrow, targets = T.spotsOf(list) })
		end
		c.run(ab.hold, 0.2, function()
			if over then
				return false
			end
			t += 0.2
			narrow = math.clamp((t - 0.3) / (ab.hold * 0.65), 0, 1)
			local me, way = c.root.Position, T.facing(c)
			local lit: { [any]: number } = {}
			for i = -3, 3 do
				local dir = turn(way, i / 3 * 0.85 * (1 - narrow))
				for _, m in H.along(me, dir, H.clearDistance(me, dir, ab.range), ab.width * 0.5) do
					lit[m] = (lit[m] or 0) + 1
				end
			end
			local list = {}
			for m, n in lit do
				c.hit(m, 0.02 + 0.008 * math.min(7, n), me, true)
				table.insert(list, m)
			end
			c.say("beams", { at = me, dir = way, k = narrow, targets = T.spotsOf(list) })
			return true
		end, function(ok: boolean)
			if ok then
				flash()
			end
		end)
		P.hold(c, ab.hold, function()
			flash()
		end)
	end

	-- ══ cyclone: a storm you steer ═══════════════════════════════════════════
	function R.cyclone(c, ab, _form)
		local me = c.root.Position
		local at = upTo(me, c.look, 9)
		local held: { [any]: any } = {}
		local n, over, ticks = 0, false, 0
		c.msg.steer = ab.duration
		c.say("rise", { at = at, dir = c.look, radius = ab.radius, left = ab.duration + 0.3 })
		local function letGo(hurl: boolean)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local list = {}
			for m in held do
				if m.hum.Health > 0 and H.monsterPos(m) then
					table.insert(list, m)
				end
			end
			-- (hurled where you aim; let be, they fall where it stands)
			local to = if hurl then M.aimNow(c, ab.range * 1.2) else at
			for i, m in list do
				local mp = H.monsterPos(m)
				local o = round(i * 2.4) * (if i == 1 then 0 else 1.6 + i * 0.35)
				S.fly(c, m, V(to.X + o.X, (held[m].floor), to.Z + o.Z), if hurl then 7 else 1, 0.5, nil, nil, 0.8)
				local _ = mp
			end
			c.say("hurl", { at = at, to = to, dir = flat(to - at), time = 0.5, radius = ab.radius, k = if hurl then 1 else 0, targets = T.spotsOf(list) })
			c.after(0.52, function()
				local hit = H.monstersIn(to, ab.radius * 0.6)
				for _, m in alive(list) do
					if not table.find(hit, m) then
						table.insert(hit, m)
					end
				end
				c.all(hit, if hurl then 0.5 else 0.34, to)
				c.say("crash", { at = to, radius = ab.radius * (if hurl then 0.8 else 0.65), targets = T.spotsOf(hit), k = if hurl then 1 else 0 })
			end)
		end
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			ticks += 1
			-- it goes where you look, about as fast as you run
			local goal = M.aimNow(c, ab.range)
			local off = V(goal.X - at.X, 0, goal.Z - at.Z)
			if off.Magnitude > 0.5 then
				local step = math.min(off.Magnitude, 1.7)
				at += off.Unit * math.min(step, math.max(0, H.clearDistance(at, off.Unit, step + 2) - 2))
			end
			local list = H.monstersIn(at, ab.radius)
			for _, m in list do
				local mp = H.monsterPos(m)
				if not mp or held[m] then
					continue
				elseif not small(m) or n >= 14 then
					H.slow(m, 0.5, 0.4)
				elseif level(mp, at) < 5 then
					n += 1
					held[m] = { a = math.atan2(mp.Z - at.Z, mp.X - at.X), h = 0, r = level(mp, at), floor = mp.Y, top = 5 + (n % 4) * 2.2 }
					c.hit(m, 0.16, at)
					c.say("catch", { at = mp, to = at, k = n })
				else
					-- (dragged in along the floor)
					S.move(m, mp + flat(at - mp) * math.min(1.5, level(mp, at) - 3))
					H.stun(m, 0.2)
				end
			end
			for m, o in held do
				if m.hum.Health <= 0 or not H.monsterPos(m) then
					held[m] = nil
				else
					o.a += 0.62
					o.h = math.min(o.top, o.h + 0.9)
					o.r += (2.2 + o.h * 0.35 - o.r) * 0.3
					S.move(m, V(at.X, o.floor + o.h, at.Z) + round(o.a) * o.r)
					H.stun(m, 0.35)
					m.airUntil = clock() + 0.35
				end
			end
			if ticks % 5 == 0 then
				for _, m in list do
					c.hit(m, if held[m] then 0.055 else 0.07, at, true)
				end
			end
			if ticks % 2 == 0 then
				c.say("at", { at = at, time = 0.2, k = n })
			end
			return true
		end, function(ok: boolean)
			if ok then
				letGo(false)
			elseif not over then
				for m, o in held do
					S.move(m, V(at.X, o.floor, at.Z))
				end
			end
		end)
		c.again(ab.duration - 0.05, "HURL THEM", function()
			letGo(true)
		end)
	end

	-- ══ swallow: it keeps what you feed it ═══════════════════════════════════
	function R.swallow(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local kept, over, ticks, age = 0, false, 0, 0
		local held: { [any]: any } = {}
		local n = 0
		c.say("point", { at = at, dir = c.look, radius = ab.radius, left = ab.duration + 0.3 })
		local function letGo()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("close", { at = at, k = kept, time = 0.22 })
			c.after(0.22, function()
				local list = H.monstersIn(at, ab.radius)
				c.all(list, 0.42 + 0.14 * math.min(1, age / ab.duration) + 0.5 * kept, at)
				for i, m in list do
					local mp = H.monsterPos(m)
					local o = held[m]
					if mp and small(m) and i <= 14 then
						local way = if o then round(o.a) else flat(mp - at)
						local free = H.clearDistance(V(at.X, at.Y, at.Z), way, 15)
						local to = at + way * math.max(2, free - 1.5)
						S.fly(c, m, V(to.X, if o then o.floor else mp.Y, to.Z), 6 + 4 * kept, 0.6, nil, nil, 0.8)
					end
				end
				c.say("burst", { at = at, radius = ab.radius, k = kept, targets = T.spotsOf(list) })
			end)
		end
		c.onBlow(ab.duration, function(m: any)
			if over then
				return false
			end
			if held[m] and not c.mine and kept < 1 then
				kept = math.min(1, kept + 0.1)
				c.show({ fill = kept })
				c.say("feed", { at = H.monsterPos(m) or at, to = at, k = kept })
			end
			return true
		end)
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			ticks += 1
			age += 0.1
			local list = H.monstersIn(at, ab.radius)
			for _, m in list do
				local mp = H.monsterPos(m)
				if not mp then
					continue
				end
				if not small(m) then
					held[m] = held[m] or { a = 0, floor = mp.Y }
					H.slow(m, 0.4, 0.3)
				elseif not held[m] then
					if n < 14 then
						n += 1
						held[m] = { a = math.atan2(mp.Z - at.Z, mp.X - at.X), r = level(mp, at), h = 0, floor = mp.Y, slot = n }
					else
						S.move(m, mp + flat(at - mp) * math.min(1.2, level(mp, at)))
					end
				end
			end
			for m, o in held do
				if m.hum.Health <= 0 or not H.monsterPos(m) then
					held[m] = nil
				elseif o.slot then
					-- (in, and up, and round it: low enough that you can reach them)
					o.a += 0.1 + 0.25 / math.max(1, o.r)
					o.r += (2.4 + (o.slot % 3) * 0.7 - o.r) * 0.16
					o.h += (1 + (o.slot % 4) * 1.1 - o.h) * 0.12
					S.move(m, V(at.X, o.floor + o.h, at.Z) + round(o.a) * o.r)
					H.stun(m, 0.3)
				end
			end
			if ticks % 5 == 0 then
				quiet(c, function()
					c.all(list, 0.03, at, true)
				end)
			end
			return true
		end, function(ok: boolean)
			if ok then
				letGo()
			elseif not over then
				for m, o in held do
					if o.slot then
						S.move(m, V(at.X, o.floor, at.Z) + round(o.a) * 3)
					end
				end
			end
		end)
		c.again(ab.duration - 0.05, "LET GO", function()
			letGo()
		end)
	end

	-- ══ toll: in time with it ════════════════════════════════════════════════
	function R.toll(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local beat, first, all = 0.95, 0.85, 4
		local t0 = clock()
		local n, good = 0, 0
		local early: { [number]: boolean }, late: { [number]: boolean } = {}, {}
		c.say("hang", { at = at, dir = c.look, radius = ab.radius, left = first + beat * (all - 1) + 0.5, time = beat, k = first })
		local function add(i: number)
			-- (louder: what a toll in time does more than one left alone)
			good += 1
			local list = H.monstersIn(at, ab.radius)
			c.all(list, if i == all then 0.2 else 0.15, at)
			for _, m in list do
				if small(m) then
					H.stun(m, 0.55)
				end
			end
			c.show({ pips = good, of = all })
			c.say("loud", { at = at, radius = ab.radius, k = i, targets = T.spotsOf(list) })
		end
		for i = 1, all do
			c.after(first + (i - 1) * beat, function()
				n = i
				local list = H.monstersIn(at, ab.radius)
				c.all(list, if i == all then 0.3 else 0.13, at)
				for _, m in list do
					H.slow(m, 0.55, 0.9)
				end
				c.say("toll", { at = at, radius = ab.radius, k = i, of = all, targets = T.spotsOf(list) })
				if early[i] then
					add(i)
				end
			end)
		end
		local lasts = first + beat * (all - 1) + 0.25
		c.again(lasts, "NOW", function()
			local t = clock() - t0
			local i = math.clamp(math.floor((t - first) / beat + 0.5) + 1, 1, all)
			local off = t - (first + (i - 1) * beat)
			-- (one press for each swing, right or wrong)
			if not early[i] and not late[i] then
				late[i] = true
				if math.abs(off) <= 0.24 then
					if n >= i then
						add(i)
					else
						early[i] = true
					end
				end
			end
			return i < all
		end)
	end

	-- ══ orbits: three stars in one line ══════════════════════════════════════
	function R.orbits(c, ab, _form)
		local span = 2 -- (seconds from one line to the next)
		local TURNS = { 2, -1, 1 }
		local t, since, shots, over = 0, 0, 0, false
		local last_: { [any]: number }, took: { [any]: number } = {}, {}
		c.msg.steer = ab.duration + 0.3
		c.say("stars", { at = c.root.Position, dir = c.look, radius = ab.radius, left = ab.duration + 0.4, time = span })
		local function far(i: number): number
			return ab.radius * (0.32 * i)
		end
		local function fire()
			shots += 1
			local me, way = c.root.Position, T.facing(c)
			local full = math.min(1, since / span)
			since = 0
			local len = H.clearDistance(me, way, ab.range)
			local list = H.along(me, way, len, ab.width)
			-- (a line's share is also its share of the move's ceiling: Scaling.hitWeight. Fired early it still pays: three stars,
			-- not one perfect moment)
			c.all(list, 0.27 + 0.09 * full, me)
			c.say("line", { at = me, dir = way, range = len, width = ab.width, k = shots, of = full, targets = T.spotsOf(list) })
			if shots >= 3 then
				over = true
				c.stopWaiting()
				c.after(0.35, function()
					c.say("gone", { at = c.root.Position })
				end)
			end
		end
		c.run(ab.duration + 0.5, 0.1, function()
			if over then
				return false
			end
			t += 0.1
			since += 0.1
			local me, way = c.root.Position, T.facing(c)
			local a0 = math.atan2(way.Z, way.X)
			for i, turns in TURNS do
				local p = me + round(a0 + since / span * turns * 2 * math.pi) * far(i)
				for _, m in H.monstersIn(p, 1.6) do
					if clock() - (last_[m] or 0) > 0.6 and (took[m] or 0) < 6 then
						last_[m] = clock()
						took[m] = (took[m] or 0) + 1
						c.hit(m, 0.04, p, true)
						c.say("brush", { at = H.monsterPos(m) or p, k = i })
					end
				end
			end
			if since >= span - 0.001 then
				fire()
			end
			return not over
		end, function(ok: boolean)
			if ok and not over then
				over = true
				c.stopWaiting()
				c.say("gone", { at = c.root.Position })
			end
		end)
		c.again(ab.duration, "LINE UP", function()
			if over then
				return false
			end
			if since >= 0.5 then
				fire()
			end
			return shots < 3
		end)
	end

	-- ══ arcway: eight leaps, and a roof ══════════════════════════════════════
	function R.arcway(c, ab, _form)
		local pos = c.root.Position
		local first = T.picked(c, c.aim, ab.range)
		local at = first and H.monsterPos(first) or M.aimed(c, c.aim, ab.range)
		local feet: { Vector3 }, times: { [any]: number } = {}, {}
		local all: { any } = {}
		local n, over, roofed = 0, false, false
		local was, on = pos, first
		c.say("spark", { at = pos, to = at, dir = flat(at - pos), left = ab.duration + 1.6 })
		local function middle(): (Vector3, number)
			local mid = Vector3.zero
			for _, p in feet do
				mid += p
			end
			mid = if #feet > 0 then mid / #feet else at
			local wide = ab.radius
			for _, p in feet do
				wide = math.max(wide, level(p, mid) + 4)
			end
			return mid, math.min(wide, ab.radius * 1.9)
		end
		local function falls()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local mid, wide = middle()
			c.say("fall", { at = mid, radius = wide, time = 0.2, k = #feet })
			c.after(0.2, function()
				local list = H.monstersIn(mid, wide)
				c.all(list, 0.62, mid)
				for _, m in list do
					if small(m) then
						H.stun(m, 0.9)
					end
				end
				c.say("roof", { at = mid, radius = wide, targets = T.spotsOf(list) })
			end)
		end
		local function leap()
			if over or roofed then
				return
			end
			n += 1
			local mp = on and on.hum.Health > 0 and H.monsterPos(on)
			local to = mp or at
			if on and mp then
				times[on] = (times[on] or 0) + 1
				-- (harder each leap; one that is struck again and again takes less of it)
				c.hit(on, (0.07 + 0.014 * n) / times[on], was)
				H.stun(on, 0.25)
				if times[on] == 1 then
					table.insert(all, on)
				end
			end
			local new = true
			for _, p in feet do
				if level(p, to) < 3 then
					new = false
				end
			end
			if new then
				table.insert(feet, to)
			end
			c.say("leap", { at = was, to = to, k = n, of = if new then 1 else 0, left = ab.duration + 1.6 - n * 0.14, targets = T.spotsOf(if mp then { on } else {}) })
			was = to
			-- the next: whoever is near and was struck least
			local best, score = nil, math.huge
			for _, m in H.monstersIn(to, ab.jump) do
				local p = H.monsterPos(m)
				if p and m ~= on then
					local s = (times[m] or 0) * 100 + level(p, to)
					if s < score then
						best, score = m, s
					end
				end
			end
			on = best or (if on and on.hum.Health > 0 and (times[on] or 0) < 4 then on else nil)
			if not on and n >= 1 then
				n = 8
			end
			if n >= 8 then
				roofed = true
				local mid, wide = middle()
				c.say("arch", { at = mid, radius = wide, left = ab.duration - 1, k = #feet, targets = spots(feet) })
				c.again(ab.duration - 1.1, "ROOF DOWN", function()
					falls()
				end)
				c.after(ab.duration - 1, falls)
			else
				c.after(0.14, leap)
			end
		end
		c.after(0.16, leap)
		-- (pressed before the last leap: it waits for that one, and falls)
		c.again(1.5, "ROOF DOWN", function()
			if roofed then
				falls()
				return false
			end
			c.after(math.max(0.05, (8 - n) * 0.14 + 0.1), falls)
			return false
		end)
	end

	-- ══ sunrise: wait for noon ═══════════════════════════════════════════════
	function R.sunrise(c, ab, _form)
		local pos, look = c.root.Position, c.look
		local side = turn(look, 1.5708)
		local far = ab.range
		local cross = 1.9
		local t, front, over = 0, far, false
		local lit: { any }, seen: { [any]: boolean } = {}, {}
		c.say("rise", { at = pos, to = pos + look * far, dir = look, range = far, width = ab.width, left = ab.duration + 0.4, time = cross, k = ab.duration })
		local function noon()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local k = math.min(1, t / ab.duration)
			-- (noon: no place is dark any more. Whom the light hadn't come to yet, it comes to now)
			local late = {}
			for _, m in H.along(pos - look * 6, look, far + 6, ab.width) do
				if not seen[m] then
					seen[m] = true
					table.insert(lit, m)
					table.insert(late, m)
				end
			end
			c.all(late, 0.3, pos + look * far)
			local list = alive(lit)
			c.say("noon", { at = pos, to = pos + look * far, dir = look, k = k, range = far, time = 0.25 })
			c.after(0.25, function()
				local hit, near = {}, {}
				for _, m in alive(list) do
					table.insert(hit, m)
				end
				c.all(hit, 0.34 + 0.46 * k, pos)
				-- (whoever stands close by one that bursts feels it too)
				for _, m in hit do
					for _, o in H.monstersIn(H.monsterPos(m) or pos, 5) do
						if not table.find(hit, o) and not near[o] then
							near[o] = true
							c.hit(o, 0.3, H.monsterPos(m), true)
						end
					end
				end
				c.say("burst", { at = pos + look * far * 0.5, dir = look, k = k, radius = ab.width, range = far, targets = T.spotsOf(hit) })
			end)
		end
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			t += 0.1
			-- its light comes over the ground, from there to here
			local nxt = math.max(-6, far - (far + 6) * math.min(1, t / cross))
			if front > -6 then
				local caught = {}
				for _, m in H.along(pos + look * nxt, look, front - nxt, ab.width) do
					if not seen[m] then
						seen[m] = true
						table.insert(lit, m)
						table.insert(caught, m)
						c.hit(m, 0.3, pos + look * far)
						H.burn(m, c.dmg * 0.02, c.player, c.life, "fire")
					end
				end
				if #caught > 0 then
					c.say("alight", { at = pos, targets = T.spotsOf(caught), left = ab.duration - t + 0.3 })
				end
				front = nxt
			end
			c.show({ fill = math.min(1, t / ab.duration) })
			return true
		end, function(ok: boolean)
			if ok then
				noon()
			end
		end)
		c.again(ab.duration - 0.05, "NOON", function()
			if t < 0.8 then
				return true
			end
			noon()
			return false
		end)
		local _ = side
	end

	-- ══ flights: as fast as you can ══════════════════════════════════════════
	function R.flights(c, ab, _form)
		local most = 8
		local n, over, since = 0, false, 0
		c.msg.steer = ab.duration
		local function up()
			n += 1
			since = 0
			c.say("flight", { at = c.root.Position, dir = T.facing(c), k = n })
			c.show({ pips = n, of = most })
		end
		local function down()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = M.aimNow(c, ab.range)
			c.say("turn", { at = c.root.Position, to = at, radius = ab.radius, k = n, left = 0.55 + n * 0.16, time = 0.5 })
			local share = (0.42 + 0.1 * n) / n
			for i = 1, n do
				c.after(0.5 + (i - 1) * 0.16, function()
					local list = H.monstersIn(at, ab.radius)
					c.all(list, share, at + V(0, 20, 0), i > 1)
					for _, m in list do
						H.slow(m, 0.5, 0.5)
					end
					c.say("fall", { at = at, radius = ab.radius, k = i, of = n, targets = if i % 2 == 1 then T.spotsOf(list) else nil })
				end)
			end
		end
		c.say("draw", { at = c.root.Position, to = M.aimNow(c, ab.range), dir = c.look, radius = ab.radius, left = ab.duration + 0.4 })
		up()
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			since += 0.1
			-- (one by itself now and then, for whoever doesn't press)
			if since >= 0.85 and n < most then
				up()
			end
			if n >= most and since > 0.25 then
				down()
				return false
			end
			return true
		end, function(ok: boolean)
			if ok then
				down()
			end
		end)
		c.again(ab.duration - 0.05, "SHOOT", function()
			if over then
				return false
			end
			if since >= 0.05 or n < 1 then
				up()
			end
			return n < most
		end)
	end

	-- ══ overcast: a sky your blows load ══════════════════════════════════════
	function R.overcast(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local load_, over, bolts, nextAt = 0, false, 0, 0
		c.say("dark", { at = at, dir = c.look, radius = ab.radius, left = ab.duration + 0.6 })
		local function drop()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("hush", { at = at, radius = ab.radius, k = load_, time = 0.3 })
			c.after(0.3, function()
				local list = H.monstersIn(at, ab.radius)
				c.all(list, 0.5 + 0.5 * load_, at + V(0, 24, 0))
				for _, m in list do
					if small(m) then
						H.stun(m, 0.6 + 0.6 * load_)
					end
				end
				c.say("drop", { at = at, radius = ab.radius, k = load_, targets = T.spotsOf(list) })
			end)
		end
		c.onBlow(ab.duration, function(m: any)
			if over then
				return false
			end
			local mp = not c.mine and H.monsterPos(m)
			if mp and clock() >= nextAt and level(mp, at) < ab.radius + 3 then
				nextAt = clock() + 0.22
				load_ = math.min(1, load_ + 0.11)
				c.show({ fill = load_ })
				if bolts < 6 then
					bolts += 1
					c.after(0.08, function()
						local p = H.monsterPos(m)
						if p and not over then
							quiet(c, c.hit, m, 0.05, p, true)
							c.say("bolt", { at = p, k = load_ })
						end
					end)
				end
			end
			return true
		end)
		c.run(ab.duration, 0.2, function()
			if over then
				return false
			end
			-- (it loads by itself too, slowly)
			load_ = math.min(1, load_ + 0.012)
			return true
		end, function(ok: boolean)
			if ok then
				drop()
			end
		end)
		c.again(ab.duration - 0.05, "DROP IT", function()
			drop()
		end)
	end

	-- ══ windwall: a wall from behind you ═════════════════════════════════════════
	function R.windwall(c, ab, _form)
		local pos, look = c.root.Position, c.look
		local side = turn(look, 1.5708)
		local start = pos - look * 9
		local len = 9 + H.clearDistance(pos, look, ab.range)
		local speed = 27
		local time = len / speed
		local gone, over, ticks = 0, false, 0
		local swept: { [any]: any } = {}
		local n = 0
		c.say("wall", { at = start, to = start + look * len, dir = look, width = ab.width, range = len, time = time, left = time + 0.3 })
		local function breaks()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = start + look * gone
			local list = {}
			for m in swept do
				if m.hum.Health > 0 and H.monsterPos(m) then
					table.insert(list, m)
				end
			end
			for _, m in H.along(at - look * 4, look, 8, ab.width) do
				if not swept[m] then
					table.insert(list, m)
				end
			end
			c.all(list, 0.5, at)
			for i, m in list do
				local mp = H.monsterPos(m)
				if mp and small(m) and i <= 14 then
					local way = turn(look, ((i % 5) - 2) * 0.35)
					local free = H.clearDistance(mp, way, 9)
					S.fly(c, m, mp + way * math.max(0, free - 1.5), 9, 0.75, nil, nil, 0.7)
				end
			end
			c.say("break", { at = at, dir = look, width = ab.width, radius = math.max(ab.radius, ab.width * 0.55), targets = T.spotsOf(list) })
		end
		c.run(time, 0.1, function()
			if over then
				return false
			end
			ticks += 1
			local to = math.min(len, gone + speed * 0.1)
			local new = {}
			for _, m in H.along(start + look * gone, look, to - gone + 1, ab.width) do
				if not swept[m] then
					n += 1
					swept[m] = { k = n }
					c.hit(m, 0.38, start)
					table.insert(new, m)
				end
			end
			gone = to
			for m, o in swept do
				local mp = m.hum.Health > 0 and H.monsterPos(m)
				if not mp then
					swept[m] = nil
				elseif small(m) and o.k <= 16 then
					-- (before the wall, off balance, all the way)
					local x = (mp - start):Dot(side)
					local want = start + look * (gone + 1.5 + (o.k % 3)) + side * x
					local free = H.clearDistance(mp, look, 4)
					if free > 2.9 then
						S.move(m, V(want.X, mp.Y, want.Z))
					end
					H.stun(m, 0.3)
					if ticks % 5 == 0 then
						S.limp(m, look, 0.5)
					end
				else
					H.slow(m, 0.5, 0.4)
				end
				if mp and ticks % 4 == 0 and (o.took or 0) < 5 then
					o.took = (o.took or 0) + 1
					c.hit(m, 0.04, start, true)
				end
			end
			-- (you, in it: nothing slows you, and you are as fast as it is)
			local me = c.root.Position
			local mine = (me - start):Dot(look)
			if mine > gone - 14 and mine < gone + 10 and math.abs((me - start):Dot(side)) < ab.width then
				H.addBuff(c.player, { speed = 1.7 }, 0.4)
			end
			if #new > 0 then
				c.say("sweep", { at = start + look * gone, dir = look, targets = T.spotsOf(new) })
			end
			return gone < len
		end, function(ok: boolean)
			if ok or gone >= len then
				breaks()
			end
		end)
		c.again(math.max(0.3, time - 0.05), "BREAK IT", function()
			if gone < 10 then
				return true
			end
			breaks()
			return false
		end)
	end
end
