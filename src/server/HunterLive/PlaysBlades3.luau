--[[
	PLAYS OF BLADE AND BODY, ON THE SERVER, the third part (BitLeveling, ORIGINAL): what your own feet,
	blows and dodges feed. Installed by server/HunterLive/PlaysBlades with its own tools (S).
	slide, sheathe, spring, dodger, dance, finish.
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, S: any)
	local H, flat, turn, small, go, facing = T.H, T.flat, T.turn, T.small, T.go, T.facing
	local V = Vector3.new
	local CONTACT = S.CONTACT
	local function flatFar(a: Vector3, b: Vector3): number
		return V(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- how much Health it has left, 0 to 1
	local function left(m: any): number
		return if m.hum then math.clamp(m.hum.Health / math.max(1, m.hum.MaxHealth), 0, 1) else 1
	end
	-- a small one goes down flat: it can't do anything until it's up, and each blow bites deeper
	local function trip(m: any, dir: Vector3, seconds: number)
		H.stun(m, seconds)
		S.limp(m, dir, seconds)
		S.open(m, 0.12, seconds)
	end

	-- ══ low, under everything ════════════════════════════════════════════════
	-- you slide wherever you look, and nothing reaches you; the small ones trip. trip: press to stop dead and
	-- sweep every leg near. rise: press to come up with a cut that takes them off the floor
	function R.slide(c, ab, form)
		local pos0 = c.root.Position
		local over = false
		local seen: { [any]: boolean }, down = {}, 0
		S.untouchable(c, ab.duration + 0.1)
		H.addBuff(c.player, { speed = ab.speed / 16 }, ab.duration)
		H.tell(c.player, { fx = "playMove", kind = "ride", time = ab.duration, hold = true })
		c.msg.steer = ab.duration
		c.say("go", { at = pos0, dir = c.look, left = ab.duration, width = ab.width })
		local function up(byItself: boolean?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			H.tell(c.player, { fx = "playMove", kind = "stop" })
			H.addBuff(c.player, { speed = 1 }, 0.1)
			local pos, dir = c.root.Position, facing(c)
			if byItself and down == 0 and #H.monstersIn(pos, ab.radius) == 0 then
				c.say("stop", { at = pos, dir = dir })
				return
			end
			local share = (if byItself then 0.3 else 0.62) + math.min(0.2, down * 0.05)
			local rise = form == "rise"
			c.say(if rise then "rise" else "sweep", { at = pos, dir = dir, radius = ab.radius, k = if byItself then 0 else 1, time = CONTACT })
			c.after(CONTACT, function()
				for _, m in H.monstersIn(pos, ab.radius) do
					local mp = H.monsterPos(m)
					if not mp then
						continue
					end
					c.hit(m, share, pos)
					if not small(m) then
						S.open(m, if byItself then 0.08 else 0.12, 3)
					elseif rise and not byItself then
						H.push(m, pos, { launch = true, knock = 6 })
						m.airUntil = os.clock() + 1.2
					else
						trip(m, flat(mp - pos), 1.6)
					end
				end
			end)
		end
		c.run(ab.duration, 0.05, function()
			if over then
				return false
			end
			local pos, dir = c.root.Position, facing(c)
			for _, m in H.monstersIn(pos + dir * 1.5, ab.width) do
				if not seen[m] then
					seen[m] = true
					local mp = H.monsterPos(m) or pos
					c.hit(m, 0.35, pos, true)
					if small(m) then
						down += 1
						trip(m, dir, 1.5)
						c.say("trip", { at = mp, dir = dir, k = down })
					else
						-- (right between its legs)
						down += 1
						S.open(m, 0.1, 3)
						c.say("under", { at = mp, dir = dir, radius = 3 + m.def.size * 2 })
					end
				end
			end
			return true
		end, function(ok: boolean)
			if ok then
				up(true)
			end
			c.say("gone", { at = c.root.Position })
		end)
		c.again(ab.duration, if form == "rise" then "RISE" else "SWEEP", function()
			up()
		end)
	end

	-- ══ cuts nobody has seen yet ═════════════════════════════════════════════
	-- path: you went through them in one step. Stand still while the blade goes home and they open deep; walk
	-- off and they only scratch. around: the air stays cut where you stood; whoever walks in hangs in lines,
	-- the longer the more; press: all open. one: each of your blows hangs one more line on it; press: all open
	function R.sheathe(c, ab, form)
		local pos, look = c.root.Position, c.look
		local over = false
		if form == "path" then
			local dest = go(c, pos + look * T.P.through(pos, look, ab.range, ab.width), look)
			local list = H.along(pos, look, (dest - pos).Magnitude + 3, ab.width)
			S.untouchable(c, 0.25)
			c.say("draw", { at = pos, to = dest, dir = look, targets = T.spotsOf(list), left = 1.3, k = #list })
			c.all(list, 0.12, pos, true)
			local still, moved = 0, false
			local spot = c.root.Position
			local function open()
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local k = math.clamp(still / 0.9, 0, 1)
				local share = if moved then 0.32 else 0.36 + 0.6 * k
				local there = {}
				for _, m in list do
					if S.alive(m) then
						table.insert(there, m)
					end
				end
				c.say("open", { at = c.root.Position, dir = look, targets = T.spotsOf(there), k = if moved then 0 else k, radius = 5 })
				c.after(0.06, function()
					for _, m in there do
						c.hit(m, share, spot)
						if not small(m) then
							S.open(m, 0.08 * (1 + k), 3)
						end
					end
				end)
			end
			c.run(1.25, 0.05, function()
				if over then
					return false
				end
				if flatFar(c.root.Position, spot) > 1.6 then
					moved = true
					open()
					return false
				end
				still += 0.05
				c.show({ fill = math.min(1, still / 0.9) })
				return true
			end, function(ok: boolean)
				if ok then
					open()
				end
				c.say("gone", { at = spot })
			end)
			c.again(1.25, "OPEN", function()
				open()
			end)
			return
		end
		if form == "around" then
			local center = pos
			local lines: { [any]: number }, order = {}, {}
			c.say("net", { at = center, dir = look, radius = ab.radius, left = ab.duration })
			local n = 0
			local function open(byItself: boolean?)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local there = {}
				for _, m in order do
					if S.alive(m) then
						table.insert(there, m)
					end
				end
				c.say("open", { at = center, dir = look, targets = T.spotsOf(there), k = if byItself then 0.4 else 1, radius = ab.radius })
				c.after(0.06, function()
					for _, m in there do
						c.hit(m, (0.34 + 0.17 * lines[m]) * (if byItself then 0.62 else 1), center)
						if small(m) then
							H.stun(m, 0.5)
						else
							S.open(m, 0.1, 3)
						end
					end
				end)
			end
			c.run(ab.duration, 0.1, function()
				if over then
					return false
				end
				n += 1
				for _, m in H.monstersIn(center, ab.radius) do
					local was = lines[m]
					if not was then
						lines[m] = 1
						table.insert(order, m)
						c.hit(m, 0.08, center, true)
						H.slow(m, 0.6, 0.8)
						c.say("line", { at = H.monsterPos(m) or center, k = 1 })
					elseif n % 6 == 0 and was < 4 then
						lines[m] = was + 1
						c.say("line", { at = H.monsterPos(m) or center, k = was + 1 })
					end
				end
				if n % 3 == 0 then
					local most = 0
					for _, v in lines do
						most = math.max(most, v)
					end
					c.show({ pips = most, of = 4 })
				end
				return true
			end, function(ok: boolean)
				if ok then
					open(true)
				end
				c.say("gone", { at = center })
			end)
			c.after(0.3, function()
				c.again(ab.duration - 0.3, "OPEN", function()
					open()
				end)
			end)
			return
		end
		-- (one)
		local m = T.picked(c, c.aim, ab.range) or S.ahead(c, ab.range)
		local mp = m and H.monsterPos(m)
		if not mp then
			S.miss(c, 8)
			return
		end
		local n = 1
		c.say("hang", { at = mp, dir = flat(mp - pos), left = ab.duration, k = 1, of = 6 })
		c.hit(m, 0.12, pos, true)
		local last = mp
		local function open(byItself: boolean?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = H.monsterPos(m) or last
			local share = (0.32 + 0.12 * n) * (if byItself then 0.7 else 1)
			c.say("open", { at = at, dir = flat(at - c.root.Position), targets = { T.v3t(at) }, k = if byItself then 0.4 else 1, radius = 6, of = n })
			c.after(0.06, function()
				if S.alive(m) then
					c.hit(m, share, c.root.Position)
					S.open(m, 0.08, 2.5)
				end
				-- (if it is dead already, its lines spring over to whoever stands near)
				for _, o in H.monstersIn(at, 9) do
					if o ~= m then
						c.hit(o, share * (if S.alive(m) then 0.35 else 0.8), at, true)
					end
				end
			end)
		end
		c.onBlow(ab.duration, function(o: any)
			if over then
				return false
			end
			if o == m and n < 6 then
				n += 1
				last = H.monsterPos(m) or last
				c.show({ pips = n, of = 6 })
				c.say("line", { at = last, k = n })
			end
			return true
		end)
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			if not S.alive(m) then
				open()
				return false
			end
			last = H.monsterPos(m) or last
			return true
		end, function(ok: boolean)
			if ok then
				open(true)
			end
			c.say("gone", { at = last })
		end)
		c.again(ab.duration, "OPEN", function()
			open()
		end)
	end

	-- ══ wound up by what you do ══════════════════════════════════════════════
	-- a coil of steel round your arm: blows you land wind it (blows), or blows you take (hurt: and each of
	-- them does a quarter less). Press: it flies open, as far as it was wound
	function R.spring(c, ab, form)
		local n, over = 0, false
		local MOST = 6
		c.say("coil", { at = c.root.Position, dir = c.look, left = ab.duration, of = MOST })
		if form == "hurt" then
			H.addGuard(c.player, 0.85, ab.duration)
		end
		local function wind(by: number)
			local was = math.floor(n)
			n = math.min(MOST, n + by)
			c.show({ fill = n / MOST })
			if math.floor(n) > was then
				c.say("wind", { at = c.root.Position, k = math.floor(n), of = MOST })
			end
		end
		local function let(aim: any, byItself: boolean?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local pos, dir = c.root.Position, T.toward(c, aim)
			local k = n / MOST
			local share = (0.5 + 0.62 * k) * (if byItself then 0.85 else 1)
			local reach = ab.range * (0.6 + 0.4 * k)
			c.say("let", { at = pos, to = pos + dir * reach, dir = dir, radius = reach, k = math.floor(n + 0.5), of = MOST, time = CONTACT })
			c.after(CONTACT, function()
				local list = if form == "hurt" then H.monstersIn(pos, reach) else H.along(pos, dir, reach, ab.width)
				for _, m in list do
					c.hit(m, share, pos)
					if small(m) then
						H.push(m, if form == "hurt" then pos else pos - dir * 4, { knock = 24 + 26 * k })
					else
						S.open(m, 0.06 + 0.1 * k, 3)
					end
				end
			end)
		end
		if form == "hurt" then
			c.onStruck(ab.duration, function(m: any, amount: number): number
				if over then
					return amount
				end
				if m then
					-- (a twelfth of your Health is one turn; the lightest blow is half of one)
					wind(math.clamp(amount / math.max(1, c.h.MaxHealth) * 12, 0.5, 2.5))
				end
				return amount * 0.8
			end)
		else
			c.onBlow(ab.duration, function()
				if over then
					return false
				end
				wind(1)
				return true
			end)
		end
		c.again(ab.duration, "LET GO", function(aim)
			let(aim)
		end)
		c.after(ab.duration, function()
			let(nil, true)
		end)
	end

	-- ══ from where you dodged ════════════════════════════════════════════════
	-- cut: the place cuts all round it. double: you still stand there; they strike at it, and it strikes back.
	-- spark: something lies there that goes off under the first who steps on it. The cast leaves the first one
	function R.dodger(c, ab, form)
		local n = 0
		local MOST = 4
		c.say("ready", { at = c.root.Position, dir = c.look, left = ab.duration, of = MOST })
		local function leave(at: Vector3, dir: Vector3)
			n += 1
			local k = n
			local share = if k == 1 then 0.5 else 0.2
			if form == "cut" then
				c.say("cut", { at = at, dir = dir, radius = ab.radius, k = k, of = MOST, time = 0.2 })
				c.after(0.2, function()
					for _, m in H.monstersIn(at, ab.radius) do
						c.hit(m, share, at, k > 1)
						if small(m) then
							H.stun(m, 0.3)
						end
					end
				end)
			elseif form == "double" then
				c.say("double", { at = at, dir = dir, radius = ab.radius, k = k, of = MOST, left = 1.5 })
				for _, m in H.monstersIn(at, 18) do
					if small(m) then
						H.lure(m, at, 1.5)
					end
				end
				c.after(1.3, function()
					c.say("strikes", { at = at, dir = dir, radius = ab.radius, k = k })
					for _, m in H.monstersIn(at, ab.radius) do
						c.hit(m, share, at, k > 1)
						if not small(m) then
							S.open(m, 0.06, 2)
						end
					end
				end)
			else
				c.say("spark", { at = at, dir = dir, radius = ab.radius * 0.6, k = k, of = MOST, left = ab.duration })
				local t = 0
				c.run(ab.duration, 0.1, function()
					t += 0.1
					local list = H.monstersIn(at, ab.radius * 0.42)
					if t > 0.35 and #list > 0 then
						c.say("burst", { at = at, radius = ab.radius * 0.7, k = k })
						for _, m in H.monstersIn(at, ab.radius * 0.7) do
							c.hit(m, share, at, k > 1)
							if small(m) then
								H.push(m, at, { knock = 14, launch = true })
							end
						end
						return false
					end
					return true
				end, function(ok: boolean)
					if ok then
						-- (nobody trod on it: it breaks by itself, and throws its splinters wider)
						c.say("burst", { at = at, radius = ab.radius, k = k })
						for _, m in H.monstersIn(at, ab.radius) do
							c.hit(m, share * 0.7, at, k > 1)
						end
					end
				end)
			end
		end
		leave(c.root.Position, c.look)
		c.onDodge(ab.duration, function()
			if n >= MOST then
				return false
			end
			leave(c.root.Position, flat(c.root.CFrame.LookVector))
			return n < MOST
		end)
	end

	-- ══ to the beat ══════════════════════════════════════════════════════════
	-- a ring closes on your feet every so often. blows: a blow right then rings out all round you. steps: a
	-- dodge right then does. One after the other they grow; off the beat you start over
	function R.dance(c, ab, form)
		local BEAT = if form == "steps" then 1.1 else 0.8
		local beats = math.floor(ab.duration / BEAT)
		local t0 = os.clock()
		local row, done = 0, {}
		c.say("begin", { at = c.root.Position, left = beats * BEAT + 0.3, time = BEAT, k = beats, radius = ab.radius })
		local function on(): ()
			local t = os.clock() - t0
			local i = math.floor(t / BEAT + 0.5)
			-- (it was heard and answered over the wire: late is forgiven more than early)
			local off = t - i * BEAT
			if i < 1 or i > beats or done[i] then
				return
			end
			if off > -0.16 and off < 0.28 then
				done[i] = true
				row += 1
				local at = c.root.Position
				local reach = ab.radius * (0.7 + 0.06 * math.min(5, row))
				local share = if form == "steps" then 0.15 + 0.02 * math.min(4, row) else 0.1 + 0.012 * math.min(7, row)
				c.say("on", { at = at, dir = facing(c), radius = reach, k = row, of = beats })
				for _, m in H.monstersIn(at, reach) do
					c.hit(m, share, at, row > 1)
				end
			else
				if row > 0 then
					c.say("off", { at = c.root.Position })
				end
				row = 0
			end
		end
		if form == "steps" then
			c.onDodge(beats * BEAT + 0.3, function()
				on()
				return true
			end)
		else
			c.onSwing(beats * BEAT + 0.3, function()
				on()
				return true
			end)
		end
		local i = 0
		c.run(beats * BEAT + 0.1, BEAT, function()
			i += 1
			-- (the beat itself: hardly more than a tap)
			for _, m in H.monstersIn(c.root.Position, ab.radius * 0.7) do
				c.hit(m, if form == "steps" then 0.1 else 0.07, c.root.Position, true)
			end
			return i < beats
		end, function()
			c.say("end", { at = c.root.Position, k = row })
		end)
	end

	-- ══ the weakest first ════════════════════════════════════════════════════
	-- fall: onto the weakest one near, and the weaker it is the harder; if it dies of it, your key is ready
	-- again at once. reap: one stroke all round; who has less than a quarter left is cut down
	function R.finish(c, ab, form)
		local pos = c.root.Position
		if form == "reap" then
			c.say("wind", { at = pos, dir = c.look, radius = ab.radius, time = 0.32 })
			c.after(0.32, function()
				local at = c.root.Position
				local fell, weak = 0, {}
				for _, m in H.monstersIn(at, ab.radius) do
					local k = left(m)
					local low = k < 0.25
					c.hit(m, if low then 1.14 else 0.58 + 0.3 * (1 - k), at)
					if low then
						table.insert(weak, m)
					end
					if m.hum.Health <= 0 then
						fell += 1
					elseif not small(m) then
						S.open(m, 0.08, 3)
					end
				end
				c.say("reap", { at = at, dir = c.look, radius = ab.radius, k = fell, targets = T.spotsOf(weak) })
				if fell > 0 then
					S.ready(c, 1.2)
				end
			end)
			return
		end
		local best, least = nil, 2
		for _, m in H.monstersIn(pos, ab.range) do
			local mp = H.monsterPos(m)
			if mp and S.alive(m) then
				-- (the weakest; of two as weak, the nearer)
				local k = left(m) + flatFar(mp, pos) * 0.002
				if k < least and H.clearDistance(pos, flat(mp - pos), flatFar(mp, pos), m.model) > flatFar(mp, pos) - 5 then
					best, least = m, k
				end
			end
		end
		local mp = best and H.monsterPos(best)
		if not mp then
			S.miss(c, 8)
			return
		end
		local k = left(best)
		local dir = flat(mp - pos)
		c.say("mark", { at = mp, to = mp, dir = dir, time = 0.3, k = 1 - k })
		S.untouchable(c, 0.55)
		c.after(0.14, function()
			local now = H.monsterPos(best) or mp
			c.say("leap", { at = c.root.Position, to = now, dir = dir, time = 0.18 })
			go(c, now - dir * (2.6 + best.def.size * 1.6), dir)
		end)
		c.after(0.32, function()
			local at = H.monsterPos(best) or mp
			local was = S.alive(best)
			if was then
				c.hit(best, 0.62 + 0.5 * (1 - k), pos)
			end
			local fell = was and best.hum.Health <= 0
			for _, o in H.monstersIn(at, 6) do
				if o ~= best then
					c.hit(o, 0.35, at, true)
				end
			end
			if not fell and was and not small(best) then
				S.open(best, 0.08, 3)
			end
			c.say("fall", { at = at, dir = dir, radius = 6, k = if fell then 1 else 0 })
			if fell then
				S.ready(c, 0.35)
				c.mend(0.04)
			end
		end)
	end
end
