--[[
	PLAYS OF SHOT AND SPELL, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysMagic says what each
	is. Installed by server/HunterLive/Plays, as server/HunterLive/PlaysBlades is: R[play] =
	(c, ab, form) -> (), c the cast, T the tools (the header of Plays lists what each can do).

	What this pack adds to them, for all its plays:
		aimNow(c, range)      the point they aim at NOW, while a move steers (c.msg.steer): what their client
		                      streams, else where the cast aimed, else the foe ahead, else ahead
		friends(c, at, r, me) who is with them: Hunters and the ones who fight beside them; me: them too
		mend, cover           Health or a guard for one of those
		quiet(c, fn)          what a move lands by itself (a play that listens for blows must not hear it)

	Healing is spent, never given twice: a play here says `mercy` (Plays.run gives nothing by itself) and
	shares out ab.heal, the whole of what its key and rank may mend: about 0.6 of it left alone, about
	1.3 played well.
]]
return function(R: { [string]: (any, any, string) -> () }, T: any)
	local H, P, flat, turn = T.H, T.P, T.flat, T.turn
	local V = Vector3.new

	-- ══ what these plays share ════════════════════════════════════════════════
	local function level(a: Vector3, b: Vector3): number
		return V(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- (the point they aim at, not only the way: Plays keeps the way for its own)
	local aims: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
	do
		local steer = P.steer
		function P.steer(player: any, aim: any)
			aims[player] = { aim = aim, t = os.clock() }
			steer(player, aim)
		end
	end
	local function streamed(c: any): any
		local s = aims[c.player]
		return if s and os.clock() - s.t < 0.6 then s.aim else nil
	end
	local function aimNow(c: any, range: number): Vector3
		local pos, look = c.root.Position, flat(c.root.CFrame.LookVector)
		local aim = streamed(c) or c.aim
		if aim == nil then
			local m = H.nearestAhead(pos, look, range, 0.1)
			local mp = m and H.monsterPos(m)
			if mp then
				return mp
			end
		end
		return H.aimPoint(aim, pos, look, range)
	end
	local function friends(c: any, at: Vector3, r: number, me: boolean?): { any }
		local out = {}
		for _, p in H.playersIn(at, r) do
			if me or p.player ~= c.player then
				table.insert(out, { key = p.player, p = p, hum = p.hum, root = p.root, me = p.player == c.player })
			end
		end
		for _, n in H.npcAlliesIn(at, r) do
			if n.model and n.model.PrimaryPart then
				table.insert(out, { key = n, n = n, hum = n.hum, root = n.model.PrimaryPart })
			end
		end
		return out
	end
	local function well(f: any): boolean
		return f ~= nil and f.hum.Health > 0 and f.root.Parent ~= nil
	end
	local function need(f: any): number
		return 1 - f.hum.Health / math.max(1, f.hum.MaxHealth)
	end
	local function mend(c: any, f: any, share: number)
		if share <= 0 or not well(f) then
			return
		elseif f.p then
			c.as(H.healPlayer, f.p, share)
		else
			H.healNpc(f.n, share)
		end
	end
	local function cover(f: any, guard: number, seconds: number)
		if f.p then
			H.addGuard(f.p.player, guard, seconds)
		else
			H.guardNpc(f.n, guard, seconds)
		end
	end
	local function self(c: any): any
		return { key = c.player, p = { player = c.player, hum = c.h, root = c.root }, hum = c.h, root = c.root, me = true }
	end
	-- the friend they mean: the nearest to the aim, the worse hurt first where two stand close; or nil
	local function chosen(c: any, range: number, near: number?): any
		local pos = c.root.Position
		local at = if c.aim then H.aimPoint(c.aim, pos, c.look, range) else nil
		local best, bd = nil, math.huge
		for _, f in friends(c, pos, range) do
			local d = (if at then level(f.root.Position, at) else level(f.root.Position, pos) * 0.5) - need(f) * 12
			if d < bd and (not at or not near or level(f.root.Position, at) < near) then
				best, bd = f, d
			end
		end
		return best
	end
	-- (a play that listens for blows hears its own ticks too, unless they are landed in here)
	local function quiet(c: any, fn: any, ...)
		local was = c.mine
		c.mine = true
		local ok, out = pcall(fn, ...)
		c.mine = was
		if not ok then
			error(out, 0)
		end
		return out
	end
	-- a big one that can't be moved: it staggers instead, and is open for a while
	local function open(m: any, mult: number, seconds: number)
		m.exposeMult = math.max(if (m.exposedUntil or 0) > os.clock() then m.exposeMult or 1 else 1, mult)
		m.exposedUntil = os.clock() + seconds
	end
	local function spots(list: { Vector3 }): { any }
		local out = {}
		for i = 1, math.min(#list, 16) do
			out[i] = T.v3t(list[i])
		end
		return out
	end
	-- a way turned toward another, `most` radians at a time (what flies has weight: it can't turn on the spot)
	local function bend(dir: Vector3, to: Vector3, most: number): Vector3
		local a = math.atan2(dir.X * to.Z - dir.Z * to.X, dir:Dot(to))
		return flat(turn(dir, math.clamp(a, -most, most)))
	end

	-- ══ guided: it goes where you look ═══════════════════════════════════════
	-- (each pass of the bird on the same foe is worth less; four in all)
	local PASS = { 0.6, 0.35, 0.2, 0.15 }
	local function walker(c: any, ab: any, form: string)
		-- a swarm, a pillar: it stands where you aim, as fast as it can get there
		local at = c.root.Position + c.look * 5
		local ticks = math.max(1, math.floor(ab.duration / 0.3))
		local r, k = ab.radius, 0
		c.msg.steer = ab.duration
		c.say("fly", { at = at, dir = c.look, left = ab.duration, radius = r })
		c.run(ab.duration + 0.05, 0.15, function()
			k += 1
			local off = aimNow(c, ab.range) - at
			local far = V(off.X, 0, off.Z).Magnitude
			if far > 0.3 then
				local dir = flat(off)
				at += dir * math.min(far, H.clearDistance(at, dir, math.min(far, ab.speed * 0.15)))
			end
			c.say("go", { to = at, radius = r })
			if k % 2 == 1 then
				return true
			end
			local list = H.monstersIn(at, r)
			for _, m in list do
				local alive = m.hum.Health > 0
				c.hit(m, 1.2 / ticks, at, k > 2)
				if form == "swarm" and alive and m.hum.Health <= 0 and r < ab.radius * 1.6 then
					r += ab.radius * 0.2 -- (it has eaten)
				end
			end
			local healed = {}
			if form == "pillar" then
				for _, f in friends(c, at, r + 1.5, true) do
					mend(c, f, ab.heal * 0.3 / ab.tick)
					table.insert(healed, T.v3t(f.root.Position))
				end
			end
			if #list > 0 or #healed > 0 then
				c.say("eat", { at = at, targets = T.spotsOf(list), healed = healed })
			end
			return true
		end, function()
			c.say("gone", { at = at })
		end)
	end
	function R.guided(c, ab, form)
		if form == "swarm" or form == "pillar" then
			walker(c, ab, form)
			return
		end
		local comet = form == "comet"
		local at, dir = c.root.Position + c.look * 3, c.look
		local t0 = os.clock()
		local over = false
		c.msg.steer = ab.duration
		c.say("fly", { at = at, dir = dir, left = ab.duration, radius = ab.radius or ab.width })
		local function burst()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local age = math.clamp((os.clock() - t0) / ab.duration, 0, 1)
			local r = ab.radius * (0.75 + age * 0.75)
			c.all(H.monstersIn(at, r), 0.6 + 0.65 * age, at)
			c.say("burst", { at = at, radius = r, k = age })
		end
		local passes, lastAt = {}, {}
		local run
		run = c.run(ab.duration, ab.tick, function()
			if over then
				return false
			end
			local off = aimNow(c, ab.range) - at
			local far = V(off.X, 0, off.Z).Magnitude
			if far > 1 then
				dir = bend(dir, flat(off), if comet then 0.7 else 0.46)
			end
			local go = ab.speed * ab.tick
			local clear = H.clearDistance(at, dir, go)
			local from = at
			at += dir * math.min(go, clear)
			if comet then
				-- (it bursts on the first thing it touches: a foe, or a wall)
				if T.nearest(at, 1.6) or clear < go * 0.6 then
					burst()
					return false
				end
			else
				local now = os.clock()
				for _, m in H.along(from, dir, go, ab.width) do
					local n = (passes[m] or 0) + 1
					if n <= #PASS and now - (lastAt[m] or 0) > 0.5 then
						passes[m], lastAt[m] = n, now
						c.hit(m, PASS[n], from, n > 1)
						c.say("pass", { at = H.monsterPos(m) or at, dir = dir, k = n })
					end
				end
				if clear < go * 0.6 then
					dir = -dir -- (a wall: it wheels about)
				end
			end
			c.say("go", { to = at, dir = dir })
			return true
		end, function(ok: boolean)
			if comet and ok then
				burst()
			end
			c.say("gone", { at = at })
		end)
		if comet then
			c.again(ab.duration, "BURST", function()
				burst()
				run.stop()
			end)
		end
	end

	-- ══ locks: one for each you mark ═════════════════════════════════════════
	-- what a foe takes for its first mark, and for each more
	local FIRST, MORE = 0.62, 0.125
	function R.locks(c, ab, form)
		local marks: { any } = {} -- { foe = m | friend = f }, in the order they were laid
		local count: { [any]: number } = {}
		local lastAt: { [any]: number } = {}
		local over = false
		local stitch = form == "stitch"
		c.msg.hold, c.msg.steer = ab.hold, ab.hold + 0.4
		local function whereOf(k: any): Vector3?
			if k.friend then
				return if well(k.friend) then k.friend.root.Position else nil
			end
			return H.monsterPos(k.foe)
		end
		local function lay(k: any)
			local key = if k.friend then k.friend.key else k.foe
			table.insert(marks, k)
			count[key] = (count[key] or 0) + 1
			lastAt[key] = os.clock()
		end
		-- what is under the aim now. A new one is marked at once, the same one again after a moment
		local function under(at: Vector3?, reach: number): any
			local pos = c.root.Position
			local best, bd = nil, math.huge
			local now = os.clock()
			local function try(k: any, key: any, p: Vector3?, size: number, more: number)
				if not p or now - (lastAt[key] or 0) < 0.26 then
					return
				end
				local d = if at then level(p, at) - size else level(p, pos) * 0.4 + (count[key] or 0) * 9
				d += more
				if d < reach and d < bd then
					best, bd = k, d
				end
			end
			for _, m in H.monstersIn(at or pos, if at then reach + 2 else ab.range) do
				local mp = H.monsterPos(m)
				if mp and level(mp, pos) < ab.range + m.def.size * 2 and (at or level(mp, pos) < 5 or c.look:Dot(flat(mp - pos)) > 0.2) then
					try({ foe = m }, m, mp, m.def.size * 1.5, 0)
				end
			end
			if stitch then
				for _, f in friends(c, pos, ab.range, true) do
					-- (nobody aims at anything: the one who needs it most comes first)
					try({ friend = f }, f.key, f.root.Position, 1, if at then (if f.me then 1.5 else 0) else 4 - need(f) * 40)
				end
			end
			return best
		end
		local function tell()
			local list, mine = {}, {}
			for _, k in marks do
				local p = whereOf(k)
				if p then
					table.insert(list, p)
					table.insert(mine, if k.friend then 1 else 0)
				end
			end
			c.say("marks", { at = c.root.Position, targets = spots(list), k = #marks, mine = if stitch then mine else nil })
		end
		local seen = 0
		local run = c.run(ab.hold + 0.3, 0.1, function()
			if over then
				return false
			end
			if #marks < ab.count then
				local aim = streamed(c) or c.aim
				local k = under(if aim then H.aimPoint(aim, c.root.Position, c.look, ab.range) else nil, if aim then 5 else 200)
				if k then
					lay(k)
				end
			end
			seen += 1
			if seen % 2 == 1 then
				tell()
			end
			return true
		end)
		local function loose(aim: any)
			if over then
				return
			end
			over = true
			run.stop()
			c.stopWaiting()
			local pos, look = c.root.Position, T.toward(c, aim)
			if #marks == 0 then
				local m = T.picked(c, aim, ab.range)
				if m then
					lay({ foe = m })
				end
			end
			if stitch then
				local own = false
				for _, k in marks do
					own = own or k.friend ~= nil
				end
				if not own then
					-- (nobody chosen: whoever needs it most)
					local f, me = chosen(c, ab.range), self(c)
					lay({ friend = if f and need(f) >= need(me) then f else me })
				end
			end
			-- (all of them go to one place: where the most of them stand, or to you if you aim at yourself)
			local mid = pos + look * math.min(14, ab.range * 0.4)
			if form == "hands" then
				local sum, n = Vector3.zero, 0
				for _, k in marks do
					local p = whereOf(k)
					if p then
						sum, n = sum + p, n + 1
					end
				end
				mid = if aim then H.aimPoint(aim, pos, look, ab.range) elseif n > 0 then sum / n else mid
			end
			local list, mine, done = {}, {}, {}
			for i, k in marks do
				local p = whereOf(k)
				local key = if k.friend then k.friend.key else k.foe
				done[key] = (done[key] or 0) + 1
				local n = done[key]
				if p then
					table.insert(list, p)
					table.insert(mine, if k.friend then 1 else 0)
				end
				c.after(0.14 + i * 0.05, function()
					local at = whereOf(k)
					if not at then
						return
					end
					if k.friend then
						mend(c, k.friend, ab.heal * (if n == 1 then 0.55 else 0.15))
					elseif form == "stars" then
						-- (its light falls on whoever stands by it too)
						for _, m in H.monstersIn(at, ab.splash) do
							c.hit(m, if m == k.foe then (if n == 1 then FIRST else MORE) else 0.2, at, n > 1)
						end
					else
						c.hit(k.foe, if n == 1 then FIRST else MORE, pos, n > 1)
						if form == "hands" and n == 1 then
							if T.small(k.foe) then
								T.put(k.foe, mid + flat(at - mid) * (2 + k.foe.def.size))
								H.slow(k.foe, 0.5, 1.5)
							else
								open(k.foe, 1.15, 4) -- (what can't be dragged is torn open)
							end
						end
					end
				end)
			end
			c.say("loose", { at = pos, to = mid, dir = look, targets = spots(list), k = #marks, radius = ab.splash, mine = if stitch then mine else nil })
		end
		c.say("aim", { at = c.root.Position, dir = c.look, left = ab.hold + 0.3, of = ab.count })
		P.hold(c, ab.hold, loose)
		c.after(ab.hold + 0.25, function()
			loose(nil)
		end)
	end

	-- ══ longshot: the farther, the harder ════════════════════════════════════
	local function distant(d: number, range: number): number
		return math.clamp((d - 9) / math.max(1, range * 0.6 - 9), 0, 1)
	end
	function R.longshot(c, ab, form)
		local pos, look = c.root.Position, c.look
		local function one(at: Vector3, way: Vector3): (any, Vector3?)
			-- (the first in the line of it, not the nearest to you: it is aimed)
			local best, bd = nil, math.huge
			for _, m in H.along(at, way, ab.range, ab.width) do
				local mp = H.monsterPos(m)
				local d = mp and level(mp, at) or math.huge
				if d < bd then
					best, bd = m, d
				end
			end
			best = best or H.nearestAhead(at, way, ab.range, 0.9)
			return best, best and H.monsterPos(best)
		end
		if form == "lane" then
			local list = {}
			local far = 0
			for _, m in H.along(pos, look, ab.range, ab.width) do
				local mp = H.monsterPos(m)
				if mp then
					local f = distant(level(mp, pos) - m.def.size, ab.range)
					far = math.max(far, f)
					table.insert(list, m)
					c.after(0.05 + level(mp, pos) / 210, function()
						c.hit(m, 0.62 + 0.63 * f, pos)
						c.say("through", { at = H.monsterPos(m) or mp, dir = look, k = f })
					end)
				end
			end
			c.say("loose", { at = pos, to = pos + look * ab.range, dir = look, k = far })
		elseif form == "far" then
			c.msg.steer = 0.5
			c.say("draw", { at = pos, dir = look, left = 0.45, range = ab.range })
			c.after(0.45, function()
				local here, way = c.root.Position, T.facing(c)
				local m, mp = one(here, way)
				local f = if mp then distant(level(mp, here) - m.def.size, ab.range) else 0
				if m then
					c.hit(m, 0.85 + 0.4 * f, here) -- (an ultimate from near too: it isn't always yours to stand far off)
					if f > 0.6 then
						H.push(m, here, { knock = 40 })
						open(m, 1.1, 3)
					end
				end
				c.say("loose", { at = here, to = mp or here + way * ab.range, dir = way, k = f })
			end)
		else
			local steady, last = 0, pos
			local over = false
			c.msg.steer = ab.duration
			c.say("steady", { at = pos, dir = look, left = ab.duration, range = ab.range })
			local run
			local function shoot(_aim: any)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local here, way = c.root.Position, if _aim then T.toward(c, _aim) else T.facing(c)
				local m, mp = one(here, way)
				if m then
					c.hit(m, 0.55 + 0.7 * steady, here)
				end
				c.say("loose", { at = here, to = mp or here + way * ab.range, dir = way, k = steady })
			end
			c.again(ab.duration, "SHOOT", function(aim)
				shoot(aim)
				run.stop()
			end)
			c.show({ fill = 0 })
			run = c.run(ab.duration, 0.1, function()
				if over then
					return false
				end
				local here = c.root.Position
				steady = math.clamp(steady + (if level(here, last) > 0.35 then -0.2 else 0.1 / 1.3), 0, 1)
				last = here
				c.show({ fill = steady })
				return true
			end, function(ok: boolean)
				if ok then
					shoot(nil)
				end
				c.say("gone", { at = pos })
			end)
		end
	end

	-- ══ paint: your aim draws it ═════════════════════════════════════════════
	-- how much of a line lies by a point, and where the nearest of it is
	local function lies(dots: { Vector3 }, at: Vector3, r: number): (number, number)
		local n, first = 0, 0
		for i, p in dots do
			if level(p, at) < r then
				n += 1
				if first == 0 then
					first = i
				end
			end
		end
		return n, first
	end
	function R.paint(c, ab, form)
		local dots: { Vector3 } = {}
		local GAP = 2.6
		c.msg.steer = ab.draw + 0.1
		local start = aimNow(c, ab.range)
		dots[1] = start
		c.say("line", { at = c.root.Position, targets = spots(dots), left = ab.draw + (ab.stays or 0) + 1.2, radius = ab.radius })
		local function done()
			local all: { [any]: boolean } = {}
			local function foes(from: number, to: number): { any }
				local out = {}
				for i = from, math.min(to, #dots) do
					for _, m in H.monstersIn(dots[i], ab.radius) do
						if not all[m] then
							all[m] = true
							table.insert(out, m)
						end
					end
				end
				return out
			end
			local function share(m: any): number
				local mp = H.monsterPos(m)
				local n = if mp then (lies(dots, mp, ab.radius + 1 + m.def.size)) else 1
				return math.min(1.25, 0.52 + 0.09 * math.max(1, n))
			end
			if form == "burst" or form == "rain" then
				c.say("off", { at = dots[1], targets = spots(dots), radius = ab.radius })
				local lag = if form == "rain" then 0.32 else 0.12
				for i = 1, #dots, 3 do
					c.after(lag + (i - 1) * 0.04, function()
						for _, m in foes(i, i + 2) do
							c.hit(m, share(m), H.monsterPos(m))
						end
					end)
				end
				return
			end
			c.say("lie", { at = dots[1], targets = spots(dots), radius = ab.radius, left = ab.stays })
			if form == "river" then
				local ticks = ab.stays / ab.tick
				c.run(ab.stays, ab.tick, function()
					all = {}
					local list = foes(1, #dots)
					for _, m in list do
						c.hit(m, share(m) / ticks, nil, true)
						H.slow(m, 0.7, ab.tick + 0.1)
					end
					if #list > 0 then
						c.say("bite", { at = dots[1], targets = T.spotsOf(list) })
					end
					return true
				end, function()
					c.say("gone", { at = dots[1] })
				end)
				return
			end
			-- (a wall: whoever comes to it is thrown back, once a second each; it falls on them at the end)
			local lastHit, got = {}, {}
			c.run(ab.stays, ab.tick, function()
				all = {}
				local now = os.clock()
				for _, m in foes(1, #dots) do
					local mp = H.monsterPos(m)
					if mp and now - (lastHit[m] or 0) > 1 and (got[m] or 0) < 3 then
						local _, i = lies(dots, mp, ab.radius + 2 + m.def.size)
						local from = dots[math.max(1, i)]
						c.hit(m, if got[m] then 0.15 else 0.55, from)
						lastHit[m], got[m] = now, (got[m] or 0) + 1
						H.push(m, if level(from, mp) > 0.5 then from else mp + flat(c.root.Position - mp) * -2, { knock = 46 })
						c.say("bite", { at = mp, targets = { T.v3t(mp) } })
					end
				end
				return true
			end, function(ok: boolean)
				if ok then
					all = {}
					c.all(foes(1, #dots), 0.3)
				end
				c.say("fall", { at = dots[1], targets = spots(dots), radius = ab.radius })
			end)
		end
		c.run(ab.draw, 0.1, function()
			local p = aimNow(c, ab.range)
			local new = {}
			local last = dots[#dots]
			local off = V(p.X - last.X, 0, p.Z - last.Z)
			local far = off.Magnitude
			-- (a quick hand skips: what lies between is drawn too)
			while far >= GAP and #dots < ab.count do
				last += off.Unit * GAP
				far -= GAP
				table.insert(dots, last)
				table.insert(new, last)
			end
			if #new > 0 then
				c.say("dots", { at = last, targets = spots(new) })
			end
			return #dots < ab.count
		end, function(ok: boolean)
			if ok then
				done()
			else
				c.say("gone", { at = dots[1] })
			end
		end)
	end

	-- ══ bond: tied to a friend, or to a small light ══════════════════════════
	function R.bond(c, ab, form)
		local pos = c.root.Position
		local me = self(c)
		-- (a step, or a pull, is for the one you aim at. A tie finds a friend wherever they are)
		local f = chosen(c, ab.range, if form == "step" then 11 elseif form == "fetch" then 16 else nil)
		if form == "step" then
			local light: Vector3? = nil
			local function arrive(share: number, heal: number)
				local here = c.root.Position
				mend(c, me, ab.heal * heal)
				if f and well(f) and level(f.root.Position, here) < 14 then
					mend(c, f, ab.heal * heal)
				end
				c.all(H.monstersIn(here, ab.radius), share, here)
				c.say("arrive", { at = here, radius = ab.radius, healed = if f then { T.v3t(f.root.Position) } else nil })
			end
			if f then
				local fp = f.root.Position
				local dest = T.go(c, fp - flat(fp - pos) * 3.5, c.look)
				c.say("step", { at = pos, to = dest, k = 1 })
				arrive(1.05, 1.15)
				return
			end
			light = pos
			-- (to where you aim, no farther than a step goes)
			local aimed = c.smartAim(math.min(ab.range, 26), 6)
			local off = aimed - pos
			local d = V(off.X, 0, off.Z).Magnitude
			local dest = T.go(c, if d > 7 then aimed - flat(off) * 2.5 else pos + (if d > 1 then flat(off) else c.look) * 7, c.look)
			c.say("step", { at = pos, to = dest, k = 0, left = ab.duration })
			arrive(0.62, 0.45)
			c.again(ab.duration, "RETURN", function()
				local at = light
				if not at or (c.root.Position - at).Magnitude > 90 then
					return
				end
				light = nil
				local from = c.root.Position
				c.ch:PivotTo(CFrame.lookAt(at, at + T.facing(c)))
				c.say("step", { at = from, to = at, k = 2 })
				arrive(0.62, 0.85)
				c.say("gone", { at = at })
			end)
			c.after(ab.duration, function()
				if light then
					light = nil
					c.stopWaiting()
					c.say("gone", { at = pos })
				end
			end)
			return
		elseif form == "fetch" then
			if f then
				local from = f.root.Position
				local to = pos + flat(from - pos) * 4
				if f.p then
					local off = to - from
					local d = H.clearDistance(from, flat(off), V(off.X, 0, off.Z).Magnitude, f.p.player.Character)
					local dest = from + flat(off) * d
					f.p.player.Character:PivotTo(CFrame.lookAt(dest, dest + flat(f.root.CFrame.LookVector)))
				else
					f.n.model:PivotTo(CFrame.lookAt(to, to - flat(from - pos)))
				end
				cover(f, ab.guard, 5)
				H.addGuard(c.player, ab.guard, 3)
				c.all(H.along(pos, flat(from - pos), level(from, pos), 4), 1, pos)
				c.say("pull", { at = from, to = to, k = 1 })
			else
				local m = T.picked(c, c.aim, ab.range)
				local mp = m and H.monsterPos(m)
				H.addGuard(c.player, ab.guard, 4)
				if m and mp then
					T.put(m, pos + flat(mp - pos) * (4 + m.def.size))
					if not T.small(m) then
						open(m, 1.2, 4)
					end
					c.hit(m, 1, pos)
				end
				c.say("pull", { at = mp or pos + c.look * 12, to = pos + c.look * 4, k = 0 })
			end
			return
		end
		-- give, share: the tie holds for a while
		local function other(): Vector3
			if f and not well(f) then
				f = nil -- (they fell: the light comes back to you)
			end
			if f then
				return f.root.Position
			end
			local m = T.nearest(c.root.Position, 26)
			local mp = m and H.monsterPos(m)
			local here = c.root.Position
			if not mp then
				return here + turn(c.look, 1) * 3.5
			end
			-- (alone: `give` keeps the light between you, `share` sends it behind them: the line runs through)
			return here + flat(mp - here) * (if form == "share" then level(mp, here) + 2.5 else math.min(7, level(mp, here) * 0.6))
		end
		local function both(x: number)
			mend(c, me, ab.heal * x)
			if f then
				mend(c, f, ab.heal * x)
			end
		end
		c.say("tie", { at = pos, to = other(), left = ab.duration, k = if f then 1 else 0, radius = 5 })
		local n, gave, nextAt = 0, 0, 0
		if form == "give" then
			c.run(ab.duration, 0.25, function()
				n += 1
				local at = other()
				if n % 2 == 0 then
					c.say("at", { to = at, k = if f then 1 else 0 })
				end
				if n % 6 == 0 then
					-- (by itself it does a little, every second and a half)
					local m = T.nearest(at, 16)
					local mp = m and H.monsterPos(m)
					if m then
						quiet(c, c.hit, m, 0.16, at, true)
					end
					both(0.1)
					c.say("feed", { at = mp or at, to = at, k = 0 })
				end
				return true
			end, function()
				c.say("gone", { at = pos })
			end)
			c.onBlow(ab.duration, function(m: any, _amount: number, _basic: boolean)
				if c.mine or gave >= 10 or os.clock() < nextAt then
					return true
				end
				gave += 1
				nextAt = os.clock() + 0.3
				local at = other()
				both(0.12)
				quiet(c, c.hit, m, 0.06, at, true)
				c.say("feed", { at = H.monsterPos(m) or at, to = at, k = 1 })
				return true
			end)
			return
		end
		-- share: what strikes either is split. (alone: the small light takes its half of three blows)
		local took = 0
		local function shared(who: any)
			return function(_m: any, amount: number): number
				local at = other()
				took += 1
				c.say("split", { at = who.root.Position, to = at, k = if f then 1 else 0 })
				if f then
					local o = if who.me then f else me
					if well(o) and o.hum.Health > amount * 0.25 then
						o.hum.Health -= amount * 0.25
					end
					return amount * 0.25
				end
				return if took <= 3 then amount * 0.5 else amount
			end
		end
		c.onStruck(ab.duration, shared(me))
		if f and f.p then
			c.onStruck(ab.duration, shared(f), f.p.player)
		elseif f then
			H.guardNpc(f.n, 0.5, ab.duration)
		end
		c.run(ab.duration, 0.5, function()
			local at = other()
			c.say("at", { to = at, k = if f then 1 else 0 })
			-- (whoever stands on the line between you is burnt by it)
			local here = c.root.Position
			local off = at - here
			quiet(c, c.all, H.along(here, flat(off), V(off.X, 0, off.Z).Magnitude, 2.6), 1.1 / (ab.duration / 0.5), here, true)
			return true
		end, function()
			c.say("gone", { at = pos })
		end)
	end

	-- ══ garden: what you strike in it makes it grow ══════════════════════════
	local SIZE = { 0.72, 1, 1.35 }
	local RATE = { 0.7, 0.95, 1.2 } -- (what a whole stay in it is worth at each size)
	local FEED = { 4, 9 } -- (blows to the second size, and to the third)
	function R.garden(c, ab, form)
		local at = if form == "light" then c.root.Position else c.smartAim(ab.range, ab.radius)
		local size, fed = 1, 0
		local spent = false
		local ticks = ab.duration / ab.tick
		local function reach(): number
			return ab.radius * SIZE[size]
		end
		local function grow()
			size += 1
			local r = reach()
			c.say("grow", { at = at, k = size, radius = r })
			quiet(c, function()
				local list = H.monstersIn(at, r)
				if form == "coals" and size == 3 then
					c.all(list, 0.9, at) -- (all that was left in them, at once)
					spent = true
				elseif form ~= "light" then
					c.all(list, 0.08, at, true)
				end
				for _, m in list do
					if form == "vines" then
						H.stun(m, ab.stun)
					elseif form == "frost" and size == 3 then
						if T.small(m) then
							H.stun(m, 1.6)
						else
							open(m, 1.15, 5)
						end
					end
				end
			end)
		end
		local function feed(n: number)
			fed += n
			if size < 3 and fed >= FEED[size] then
				grow()
			end
		end
		c.say("sow", { at = at, left = ab.duration, radius = reach(), k = 1, range = ab.radius * SIZE[3] })
		local nextAt = 0
		c.onBlow(ab.duration, function(m: any)
			if c.mine or os.clock() < nextAt or spent then
				return not spent
			end
			local mp = H.monsterPos(m) or (m.model and m.model.PrimaryPart and m.model.PrimaryPart.Position)
			if mp and level(mp, at) < reach() + 2 + m.def.size * 2 then
				nextAt = os.clock() + 0.12
				if m.hum.Health <= 0 then
					feed(3) -- (whatever falls in it feeds it best)
				else
					feed(1)
				end
			end
			return true
		end)
		c.run(ab.duration, ab.tick, function()
			if spent then
				return false
			end
			local r = reach()
			quiet(c, c.all, H.monstersIn(at, r), RATE[size] / ticks, at, true)
			if ab.slow then
				for _, m in H.monstersIn(at, r) do
					H.slow(m, ab.slow - (size - 1) * 0.12, ab.tick + 0.2)
				end
			end
			if form == "light" then
				local healed = {}
				for _, f in friends(c, at, r + 1, true) do
					mend(c, f, ab.heal * SIZE[size])
					table.insert(healed, T.v3t(f.root.Position))
				end
				if #healed > 0 then
					c.say("mend", { at = at, healed = healed, k = size })
				end
			end
			return true
		end, function()
			c.say("gone", { at = at })
		end)
	end

	-- ══ and the others, with the same tools ══════════════════════════════════
	local M: any = {
		level = level, streamed = streamed, aimNow = aimNow, friends = friends, well = well, need = need, mend = mend, cover = cover, self = self,
		chosen = chosen, quiet = quiet, open = open, spots = spots, bend = bend,
	}
	;(require(script.Parent:WaitForChild("PlaysMagic2")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysMagic3")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysMagic4")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysMagic5")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysMagic6")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysMagic7")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysMagic8")) :: any)(R, T, M)
end
