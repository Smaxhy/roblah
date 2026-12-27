--[[
	PLAYS OF BLADE AND BODY, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysBlades says what each
	is. Installed by server/HunterLive/Plays: R[play] = (c, ab, form) -> (), with c the cast (its
	header lists what a cast can do: after, run, again, onBlow, onStruck, onDodge, onSwing, onFell,
	onCast, hit, all, mend, say, show) and T the tools (put, go, toward, facing, nearest, picked...).

	HOW A FOE IS SENT SOMEWHERE (S, below; every play here uses it): only a small one, never through a
	wall, over the end of the floor or out of its room, and it does nothing while it flies. A boss, an
	elite or another Hunter keeps its feet: what would have moved it goes into it instead, and its guard
	opens (S.open), so a move that throws foes about is worth as much on what can't be thrown.

	A blow lands CONTACT seconds after the server says it, when the weapon that is drawn gets there.
]]
return function(R: { [string]: (any, any, string) -> () }, T: any)
	local H, flat, turn, small, go, facing, rng = T.H, T.flat, T.turn, T.small, T.go, T.facing, T.rng
	local V = Vector3.new
	local S: any = { CONTACT = 0.15 }
	T.S = S -- (the packs after this one use it too: server/HunterLive/PlaysMagic3)
	local CONTACT = S.CONTACT

	-- ══ what the plays here share ════════════════════════════════════════════
	-- what can't be thrown takes it another way: everybody's blows bite deeper for a while
	function S.open(m: any, more: number, seconds: number)
		local now = os.clock()
		local was = if (m.exposedUntil or 0) > now then m.exposeMult or 1 else 1
		m.exposeMult, m.exposedUntil = math.max(was, 1 + more), math.max(m.exposedUntil or 0, now + seconds)
	end
	-- off its feet, as it looks (client/MonsterAnim reads "Flung")
	local serial = 0
	function S.limp(m: any, dir: Vector3, seconds: number)
		serial = (serial + 1) % 1000
		pcall(function()
			m.model:SetAttribute("Flung", string.format("%d|%.2f|%.2f|%.2f|fly", 4000 + serial, dir.X, dir.Z, seconds))
		end)
	end
	function S.alive(m: any): boolean
		return m ~= nil and H.monsterPos(m) ~= nil
	end
	-- how far that way is free: walls, the end of the floor, its room's edge. -> studs, was it a wall
	local function floorUnder(p: Vector3): number?
		local ok, d = pcall(H.under, p)
		return if ok then d else nil
	end
	S.floorUnder = floorUnder
	function S.way(from: Vector3, dir: Vector3, want: number, m: any?): (number, boolean)
		local free = H.clearDistance(from, dir, want + 1, m and m.model)
		local wall = free < want
		local far = math.min(want, free)
		local here = floorUnder(from)
		local room = m and m.leash
		local at, good = 2, 0
		while at < far + 2 do
			local d = math.min(at, far)
			local p = from + dir * d
			if room then
				local off = p - room.center
				if math.abs(off.X) > room.size.X / 2 - 2 or math.abs(off.Z) > room.size.Y / 2 - 2 then
					return good, false
				end
			end
			-- (no floor seen even under where it stands: then none is looked for)
			if here then
				local down = floorUnder(p + V(0, 2, 0))
				if down == nil or down > here + 9 then
					return good, false
				end
			end
			good = d
			at += 2
		end
		return far, wall
	end
	-- a small foe set down there, as it stands
	function S.move(m: any, at: Vector3)
		local mr = m.model and m.model.PrimaryPart
		if not mr or m.hum.Health <= 0 or not small(m) then
			return
		end
		pcall(function()
			m.model:PivotTo(m.model:GetPivot() + (at - mr.Position))
			mr.AssemblyLinearVelocity = Vector3.zero
		end)
	end
	-- it flies from where it is to `to`, `high` studs up on the way, and is there after `time`.
	-- met(o, at): whoever it runs into, once each. done(at): it came down. -> { cancel() }
	function S.fly(c: any, m: any, to: Vector3, high: number, time: number, met: any?, done: any?, limp: number?): any
		local mr = m.model.PrimaryPart
		local from = mr.Position
		local f: any = { m = m, gone = false }
		H.stun(m, time + (limp or 0.4))
		S.limp(m, flat(to - from), time + (limp or 0.4))
		local t, seen = 0, { [m] = true }
		local e = c.run(time + 0.2, 0.05, function()
			if f.gone or m.hum.Health <= 0 then
				return false
			end
			t += 0.05
			local k = math.min(1, t / time)
			local at = from:Lerp(to, k) + V(0, math.sin(k * math.pi) * high, 0)
			S.move(m, at)
			if met and (high < 5 or k > 0.75) then
				for _, o in H.monstersIn(at, 4.6) do
					if not seen[o] then
						seen[o] = true
						met(o, at)
					end
				end
			end
			return k < 1
		end, function(ok: boolean)
			if ok and not f.gone then
				f.gone = true
				if done then
					done(H.monsterPos(m) or to)
				end
			end
		end)
		function f.cancel()
			f.gone = true
			e.stop()
		end
		return f
	end
	-- the first ahead, or the nearest right beside them
	function S.ahead(c: any, range: number, dot: number?, skip: any?): any
		local pos = c.root.Position
		return H.nearestAhead(pos, c.look, range, dot or 0.2, skip) or T.nearest(pos, 7, skip)
	end
	-- nothing was there: the blow is seen, and that is all
	function S.miss(c: any, far: number)
		local pos = c.root.Position
		c.say("miss", { at = pos, to = pos + c.look * far, dir = c.look })
	end
	-- a small foe held somewhere near you: never on the far side of a wall
	function S.hold(c: any, m: any, at: Vector3)
		local from = V(c.root.Position.X, at.Y, c.root.Position.Z)
		local off = at - from
		local far = V(off.X, 0, off.Z).Magnitude
		if far > 0.5 then
			local free = H.clearDistance(from, V(off.X, 0, off.Z).Unit, far, m.model)
			if free < far then
				at = from + V(off.X, 0, off.Z).Unit * math.max(1.5, free)
			end
		end
		S.move(m, at)
	end
	function S.untouchable(c: any, seconds: number)
		local w = H.walking[c.player]
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + seconds)
		end
	end
	-- its key is ready again in `left` seconds
	function S.ready(c: any, left: number)
		local cool = H.cools and H.cools[c.player]
		if cool then
			cool[c.slot] = os.clock() + left
			H.tell(c.player, { cooldown = { slot = c.slot, left = left, id = c.ab.id } })
		end
	end

	-- ══ the first: a wire ════════════════════════════════════════════════════
	-- one end where you stood, the other where you stand when you press
	function R.thread(c, ab, _form)
		local from = c.root.Position
		local over = false
		c.say("fix", { at = from, left = ab.duration, range = ab.range })
		local function pull()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local here = c.root.Position
			local off = V(here.X - from.X, 0, here.Z - from.Z)
			local len = math.min(off.Magnitude, ab.range)
			local dir = if off.Magnitude > 0.5 then off.Unit else flat(c.root.CFrame.LookVector)
			len = math.max(len, 8)
			c.all(H.along(from - dir * 2, dir, len + 4, ab.width), 1, from)
			c.say("pull", { at = from, to = from + dir * len, dir = dir })
		end
		c.again(ab.duration, "PULL", function()
			pull()
		end)
		c.after(ab.duration, pull)
	end

	-- ══ the weapon, the size of a house ══════════════════════════════════════
	-- blade: it strikes as it grows, then with each of your next three blows; the last comes down from
	-- over your head. Its key again: whatever is left, at once, straight down
	-- shield: it stands before you and takes what comes from there, growing. Press once it is full: it falls
	-- the furthest and the hardest. By itself it only tips over
	function R.grown(c, ab, form)
		if form == "shield" then
			local t0, over, full = os.clock(), false, 1.3
			c.msg.steer = ab.duration
			c.say("door", { at = c.root.Position, dir = c.look, left = ab.duration, width = ab.width, radius = ab.range, time = full })
			local rung = 0
			c.onStruck(ab.duration, function(m: any, amount: number): number
				local mp = m and H.monsterPos(m)
				if over or not mp then
					return amount
				end
				if facing(c):Dot(flat(mp - c.root.Position)) < 0.1 then
					return amount -- (from behind it)
				end
				if os.clock() - rung > 0.2 then
					rung = os.clock()
					c.say("rang", { at = c.root.Position, to = mp, dir = facing(c) })
				end
				return amount * 0.2
			end)
			local function fall(byItself: boolean?)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local g = math.clamp((os.clock() - t0) / full, 0, 1)
				local pos, look = c.root.Position, facing(c)
				local len = ab.range * (0.5 + 0.5 * g)
				c.say("fall", { at = pos, dir = look, radius = len, width = ab.width, k = g })
				c.after(CONTACT + 0.07, function()
					for _, m in H.along(pos, look, len, ab.width / 2) do
						c.hit(m, if byItself then 0.62 else 0.6 + 0.4 * g, pos)
						if small(m) then
							-- (flat under it)
							H.stun(m, 0.5 + g * 0.7)
							S.limp(m, look, 0.5 + g * 0.7)
						else
							S.open(m, 0.1, 1.5 + g * 1.5)
						end
					end
				end)
			end
			c.again(ab.duration, "DROP IT", function()
				fall()
			end)
			c.run(full + 0.1, 0.2, function()
				if over then
					return false
				end
				c.show({ fill = math.min(1, (os.clock() - t0) / full) })
				return true
			end)
			c.after(ab.duration, function()
				fall(true)
			end)
			return
		end
		local WORTH = { 0.24, 0.17, 0.17 } -- (the last, the one before it, the first)
		local left, over = 3, false
		c.say("grow", { at = c.root.Position, dir = c.look, left = ab.duration, radius = ab.range, k = left })
		local side = 1
		local function strike(look: Vector3, share: number, down: boolean, big: number?)
			local pos = c.root.Position
			local range = ab.range * (big or 1)
			side = -side
			c.say(if down then "smash" else "swing", { at = pos, to = pos + look * range, dir = look, radius = range, k = side, time = CONTACT })
			c.after(CONTACT, function()
				local here = c.root.Position
				local list = if down then H.along(here, look, range, 4.5) else T.cone(here, look, range, -0.1)
				c.all(list, share, here, not down)
				for _, m in list do
					if down then
						if small(m) then
							H.stun(m, 0.8)
						else
							S.open(m, 0.1, 2.5)
						end
					elseif small(m) then
						H.push(m, here, { knock = 26 })
					end
				end
			end)
		end
		strike(c.look, 0.42, false)
		local function over_()
			if not over then
				over = true
				c.stopWaiting()
				c.say("shrink", { at = c.root.Position })
			end
		end
		c.onSwing(ab.duration, function(look: any)
			if over or left <= 0 then
				return false
			end
			local share, last = WORTH[left], left == 1
			left -= 1
			c.show({ pips = left, of = 3 })
			strike(if typeof(look) == "Vector3" and look.Magnitude > 0.1 then flat(look) else c.look, share, last)
			if last then
				c.after(0.5, over_)
				return false
			end
			return true
		end)
		c.after(0.35, function()
			if over then
				return
			end
			c.again(ab.duration - 0.35, "ALL OF IT", function(aim)
				if over or left <= 0 then
					return
				end
				local sum = 0
				for i = 1, left do
					sum += WORTH[i]
				end
				left = 0
				strike(T.toward(c, aim), sum * 0.92, true, 1.25)
				c.after(0.5, over_)
			end)
			c.show({ pips = left, of = 3 })
		end)
		c.after(ab.duration, over_)
	end

	-- ══ foes sent somewhere ══════════════════════════════════════════════════
	-- one: the nearest ahead flies the way you look. row: it falls on the next one near it, and that one on
	-- the next, each a little harder
	function R.bowl(c, ab, form)
		local pos, look = c.root.Position, c.look
		local m = S.ahead(c, ab.range)
		if not m then
			S.miss(c, ab.range)
			return
		end
		local mp = H.monsterPos(m)
		c.say("knock", { at = pos, to = mp, dir = look, radius = ab.range, time = CONTACT })
		if form == "row" then
			local seen, n = {}, 0
			local function topple(o: any, dir: Vector3)
				local at = H.monsterPos(o)
				if not at then
					return
				end
				seen[o] = true
				n += 1
				local big = not small(o)
				-- (what it lands on: the nearest one the way it falls, else the nearest at all)
				local next_ = H.nearestAhead(at, dir, ab.jump, 0.2, seen) or T.nearest(at, ab.jump, seen)
				local np = next_ and H.monsterPos(next_)
				local way = if np then flat(np - at) else dir
				c.hit(o, math.min(1.05, 0.68 + (n - 1) * 0.09), at - dir * 2, true)
				if big then
					S.open(o, 0.08 + math.min(0.1, n * 0.02), 2.5)
				else
					H.stun(o, 1)
					S.limp(o, way, 1)
				end
				c.say("topple", { at = at, to = np or at + dir * 5, dir = way, k = n, radius = o.def.size })
				if big and n > 1 then
					-- (all of them lie against it: it takes the weight)
					c.hit(o, math.min(0.35, (n - 1) * 0.12), at, true)
				elseif next_ and n < 8 then
					c.after(0.15, function()
						if S.alive(next_) then
							topple(next_, way)
						end
					end)
				elseif n == 1 then
					c.hit(o, 0.15, at, true) -- (alone, it only has the floor to fall on)
				end
			end
			c.after(CONTACT, function()
				if S.alive(m) then
					topple(m, look)
				end
			end)
			return
		end
		c.after(CONTACT, function()
			mp = H.monsterPos(m)
			if not mp then
				return
			end
			if not small(m) then
				-- (it doesn't fly: the blow goes in at the front and out at the back)
				c.hit(m, 0.9, pos)
				S.open(m, 0.1, 2.5)
				for _, o in H.along(mp, look, ab.jump * 0.7, 4) do
					if o ~= m then
						c.hit(o, 0.45, mp, true)
					end
				end
				c.say("through", { at = mp, to = mp + look * ab.jump * 0.7, dir = look })
				return
			end
			c.hit(m, 0.5, pos, true)
			local far, wall = S.way(mp, look, ab.jump, m)
			local n = 0
			local time = math.clamp(far / 64, 0.1, 0.5)
			c.say("fly", { at = mp, to = mp + look * far, dir = look, time = time })
			if m.hum.Health <= 0 then
				-- (it is done for: what is left of the blow still goes on)
				for _, o in H.along(mp, look, math.max(6, far * 0.6), 3.5) do
					if o ~= m then
						c.hit(o, 0.45, mp)
					end
				end
				return
			end
			S.fly(c, m, mp + look * far, 1.6, time, function(o: any, at: Vector3)
				n += 1
				c.hit(o, 0.5, at - look * 2, true)
				if small(o) then
					H.push(o, at - look * 3, { knock = 34 })
				else
					S.open(o, 0.08, 2)
				end
				c.say("pin", { at = H.monsterPos(o) or at, dir = look, k = n })
			end, function(at: Vector3)
				if wall then
					c.hit(m, 0.5, at, true)
					H.stun(m, 1.3)
					c.say("wall", { at = at, dir = look })
				else
					c.hit(m, 0.12 + math.min(0.38, n * 0.2), at, true)
					c.say("stop", { at = at, dir = look })
				end
			end, 0.55)
		end)
	end

	-- up, up, and down. A press as it falls (a ring under it closes) is worth all of it, one too soon a good
	-- part less; nobody there, and it lands by itself. blade: straight up, the third spikes it where you
	-- aim. kick: on toward your aim each time, you after it. rise: you go up with it
	function R.juggle(c, ab, form)
		local SHARE = { 0.4, 0.25, 0.35 }
		local AIR = { 0.95, 1.05 }
		local k, over = 0, false
		local m: any, flight: any, ground: number, t0 = nil, nil, 0, 0
		local function fallen(at: Vector3)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.hit(m, 0.18, at, true)
			c.say("drop", { at = V(at.X, c.floorY, at.Z) })
		end
		local function good(): boolean
			local f = (os.clock() - t0) / AIR[math.max(1, k)]
			return f > 0.42
		end
		local function up(aim: any)
			local late = k == 0 or good()
			k += 1
			local pos, look = c.root.Position, T.toward(c, aim)
			if k == 1 then
				m = S.ahead(c, ab.range)
				if not m then
					over = true
					S.miss(c, ab.range)
					return
				end
				ground = (H.monsterPos(m) or pos).Y
			elseif not S.alive(m) then
				-- (that one is done for: whoever is nearest goes up in its place)
				m = S.ahead(c, ab.range)
				if not m then
					over = true
					c.stopWaiting()
					return
				end
				ground = (H.monsterPos(m) or pos).Y
			end
			local mp = H.monsterPos(m) or pos
			local light = small(m)
			local share = SHARE[k] * (if late then 1 else 0.6)
			if flight then
				flight.cancel()
				flight = nil
			end
			if k < 3 then
				local to = V(mp.X, ground, mp.Z)
				if form == "kick" and light and k > 1 then
					local far = S.way(to, look, 9, m)
					to += look * far
				end
				local high = if light then (if k == 1 then 9 else 13) else 0
				c.say("up", { at = pos, to = mp, dir = look, k = k, good = late, time = AIR[k], radius = high, of = if light then "light" else "big" })
				c.hit(m, share, pos, true)
				if form == "rise" then
					H.tell(c.player, { fx = "playMove", kind = "spring", up = if k == 1 then 58 else 64 })
					S.untouchable(c, 0.45)
				elseif form == "kick" and k > 1 then
					-- (you after it, close enough for the next one)
					local d = (to - pos).Magnitude - 4.5
					if d > 1 then
						go(c, pos + flat(to - pos) * d, look)
					end
				end
				if m.hum.Health <= 0 then
					over = true
					c.stopWaiting()
					return
				end
				t0 = os.clock()
				if light then
					m.airUntil = os.clock() + AIR[k]
					flight = S.fly(c, m, to, high, AIR[k], nil, fallen, 0.3)
				else
					H.slow(m, 0.5, AIR[k])
					local mine = k
					c.after(AIR[k], function()
						if k == mine then
							fallen(H.monsterPos(m) or mp)
						end
					end)
				end
				c.again(AIR[k] + 0.05, if k == 1 then "AGAIN" else (if form == "kick" then "AWAY" else "DOWN"), up)
				return
			end
			-- the third
			over = true
			c.stopWaiting()
			if not light then
				c.say("spike", { at = pos, to = mp, dir = look, radius = ab.splash, k = 0, good = late })
				c.after(CONTACT, function()
					c.hit(m, share, pos)
					S.open(m, 0.12, 3)
				end)
				return
			end
			if form == "kick" then
				local far, wall = S.way(V(mp.X, ground, mp.Z), look, 24, m)
				local to = V(mp.X, ground, mp.Z) + look * far
				local time = math.clamp(far / 62, 0.12, 0.45)
				c.say("shoot", { at = mp, to = to, dir = look, time = time, good = late })
				c.hit(m, share * 0.6, pos, true)
				S.fly(c, m, to, 0, time, function(o: any, at: Vector3)
					c.hit(o, 0.5, at - look * 2, true)
					if small(o) then
						H.push(o, at - look * 3, { knock = 34 })
					end
					c.say("pin", { at = at, dir = look })
				end, function(at: Vector3)
					c.hit(m, share * (if wall then 0.7 else 0.4), at, true)
					c.say("land", { at = V(at.X, c.floorY, at.Z), radius = ab.splash * 0.6 })
				end, 0.6)
				return
			end
			-- (down among the others: where you aim, not far)
			local aimAt = H.aimPoint(aim, pos, look, 18)
			local off = V(aimAt.X - mp.X, 0, aimAt.Z - mp.Z)
			local far = if off.Magnitude > 1 then S.way(V(mp.X, ground, mp.Z), off.Unit, math.min(off.Magnitude, 18), m) else 0
			local to = V(mp.X, ground, mp.Z) + (if far > 0 then off.Unit * far else Vector3.zero)
			c.say("spike", { at = pos, to = to, dir = look, radius = ab.splash, k = 1, good = late, time = 0.13 })
			if form == "rise" then
				H.tell(c.player, { fx = "playMove", kind = "dive", dir = { look.X, 0, look.Z } })
				S.untouchable(c, 0.3)
			end
			S.fly(c, m, to, 0, 0.13, nil, function(at: Vector3)
				c.hit(m, share, at)
				H.stun(m, 1)
				for _, o in H.monstersIn(at, ab.splash) do
					if o ~= m then
						c.hit(o, if late then 0.55 else 0.35, at)
						if small(o) then
							H.push(o, at, { knock = 30 })
						end
					end
				end
				if form == "rise" then
					local gap = flat(c.root.Position - at)
					go(c, V(at.X, c.root.Position.Y, at.Z) + gap * 3.5, -gap)
				end
				c.say("land", { at = V(at.X, c.floorY, at.Z), radius = ab.splash })
			end, 0.7)
		end
		up(c.aim)
	end

	-- ram: they are pushed along before you. gather: they come along behind. Either way a wall ends it, or
	-- something too big to move, or you. drop: one only, up into the air with you
	function R.carry(c, ab, form)
		local pos0 = c.root.Position
		local over = false
		if form == "drop" then
			local m = S.ahead(c, 12)
			local mp = m and H.monsterPos(m)
			local light = m ~= nil and small(m)
			c.msg.steer = ab.duration
			local t0 = os.clock()
			local AT = 0.62 -- (the top)
			local want = math.clamp((H.aimPoint(c.aim, pos0, c.look, ab.range) - pos0).Magnitude, 8, ab.range)
			c.say("leap", { at = pos0, to = mp, dir = c.look, time = ab.duration, radius = ab.radius, far = want, k = if m then 1 else 0 })
			H.tell(c.player, { fx = "playMove", kind = "sky", time = ab.duration })
			S.untouchable(c, ab.duration + 0.15)
			if m then
				c.hit(m, 0.25, pos0, true)
			end
			local at = pos0
			local function aimAt(): Vector3
				return pos0 + facing(c) * want
			end
			local function down(byItself: boolean?)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local t = os.clock() - t0
				-- (at the top it has the longest way to come: a little before and a little after are nearly as good)
				local k = if byItself then 0.62 else math.clamp(1.15 - math.abs(t - AT) * 1.5, 0.55, 1)
				at = aimAt()
				H.tell(c.player, { fx = "playMove", kind = "stop" })
				local low = V(c.root.Position.X, pos0.Y, c.root.Position.Z)
				local off = V(at.X - low.X, 0, at.Z - low.Z)
				local far = if off.Magnitude > 1 then S.way(low, off.Unit, off.Magnitude) else 0
				local dest = low + (if far > 0 then off.Unit * far else Vector3.zero)
				c.say("fall", { at = c.root.Position, to = V(dest.X, c.floorY, dest.Z), time = 0.16, k = k })
				c.after(0.16, function()
					local dir = facing(c)
					c.ch:PivotTo(CFrame.lookAt(dest, dest + dir))
					if m and light and S.alive(m) then
						S.move(m, dest + dir * 3)
						H.stun(m, 1.2)
					end
					for _, o in H.monstersIn(dest, ab.radius * (0.7 + 0.3 * k)) do
						c.hit(o, (if o == m then 0.75 else 0.6) * k, dest)
						if not small(o) then
							S.open(o, 0.1, 2.5)
						elseif o ~= m then
							H.push(o, dest, { knock = 36 })
						end
					end
					c.say("crash", { at = V(dest.X, c.floorY, dest.Z), radius = ab.radius * (0.7 + 0.3 * k), k = k })
				end)
			end
			if m and light then
				H.stun(m, ab.duration + 0.4)
				S.limp(m, c.look, ab.duration + 0.4)
				c.run(ab.duration, 0.05, function()
					if over or not S.alive(m) then
						return false
					end
					-- (held under your arm)
					S.move(m, c.root.Position + facing(c) * 2.6 - V(0, 0.6, 0))
					return true
				end)
			end
			c.again(ab.duration, "DOWN", function()
				down()
			end)
			c.after(ab.duration, function()
				down(true)
			end)
			return
		end
		H.addBuff(c.player, { speed = ab.speed / 16 }, ab.duration)
		H.tell(c.player, { fx = "playMove", kind = "ride", time = ab.duration, hold = true })
		c.msg.steer = ab.duration
		c.say("run", { at = pos0, dir = c.look, left = ab.duration, width = ab.width })
		local got: { any }, seen: { [any]: boolean }, lift: { [any]: number } = {}, {}, {}
		local trail = { pos0 }
		local function crash(how: string, big: any?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			H.tell(c.player, { fx = "playMove", kind = "stop" })
			H.addBuff(c.player, { speed = 1 }, 0.1)
			local pos, dir = c.root.Position, facing(c)
			local at = pos + dir * 5
			local more = math.min(0.2, math.max(0, #got - 1) * 0.06)
			c.say(if how == "press" and form == "gather" then "whip" else "crash", { at = pos, to = at, dir = dir, k = #got, radius = 8, of = how, targets = T.spotsOf(got) })
			if big then
				c.hit(big, 0.55 + math.min(0.25, #got * 0.1), pos)
				S.open(big, 0.1 + math.min(0.08, #got * 0.02), 3)
			end
			for i, m in got do
				if S.alive(m) then
					if how == "wall" or how == "big" then
						c.hit(m, 0.7 + more, pos, true)
						H.stun(m, 1.4)
						S.limp(m, dir, 1.4)
					elseif how == "press" then
						-- (thrown on ahead, side by side; dragged ones over your head and into one heap)
						local a = if form == "gather" then 0 else (i - (#got + 1) / 2) * 0.16
						local way = turn(dir, a)
						local from = H.monsterPos(m) or at
						local flatFrom = V(pos.X, from.Y, pos.Z)
						local far, wall = S.way(flatFrom, way, if form == "gather" then 13 + (i % 3) else 15, m)
						c.hit(m, 0.3, pos, true)
						S.fly(c, m, flatFrom + way * far, if form == "gather" then 9 else 2, if form == "gather" then 0.42 else 0.3, function(o: any, there: Vector3)
							if not table.find(got, o) then
								c.hit(o, 0.45, there, true)
							end
						end, function(there: Vector3)
							c.hit(m, 0.3 + more + (if wall then 0.12 else 0), there, true)
							c.say("land", { at = V(there.X, c.floorY, there.Z), radius = 5 })
						end, 0.7)
					else
						c.hit(m, 0.35, pos)
					end
				end
			end
		end
		c.run(ab.duration, 0.05, function()
			if over then
				return false
			end
			local pos, dir = c.root.Position, facing(c)
			if (pos - trail[1]).Magnitude > 1.6 then
				table.insert(trail, 1, pos)
				trail[24] = nil
			end
			local rows = math.ceil(#got / 3)
			if #got > 0 and form == "ram" and H.clearDistance(pos, dir, 14) < 4.4 + rows * 1.4 then
				crash("wall")
				return false
			end
			for _, m in H.monstersIn(pos + dir * (if form == "ram" then 3.6 else 1.5), ab.width) do
				if not seen[m] then
					seen[m] = true
					local mp = H.monsterPos(m) or pos
					if small(m) then
						c.hit(m, 0.3, pos, true)
						if #got < 7 and S.alive(m) then
							table.insert(got, m)
							lift[m] = math.clamp(mp.Y - pos.Y, -2.5, 4)
							H.stun(m, ab.duration)
							S.limp(m, -dir, ab.duration)
							c.say("grab", { at = mp, dir = dir, k = #got })
						end
					elseif form == "ram" then
						c.hit(m, 0.2, pos, true)
						crash("big", m)
						return false
					else
						c.hit(m, 0.5, pos, true) -- (cut in passing: it stays where it is)
						S.open(m, 0.1, 3)
					end
				end
			end
			for i, m in got do
				if S.alive(m) then
					local y = pos.Y + (lift[m] or 0)
					if form == "gather" then
						-- (along the way you ran, one behind the other)
						local at = trail[math.min(#trail, 1 + i * 2)] :: Vector3
						if (V(at.X, 0, at.Z) - V(pos.X, 0, pos.Z)).Magnitude < 3 then
							at = pos - dir * (2.6 + i * 1.6)
						end
						S.hold(c, m, V(at.X, y, at.Z))
					else
						-- (three abreast, on the far side of the plough)
						local row, col = math.floor((i - 1) / 3), (i - 1) % 3
						local wide = ({ 0, -1, 1 })[col + 1] * 2.3
						-- (they lie on their backs before it, low: you see where you're going)
						S.hold(c, m, V(pos.X, y - 1.3, pos.Z) + dir * (5.2 + row * 2.2) + V(-dir.Z, 0, dir.X) * wide)
					end
				end
			end
			return true
		end, function(ok: boolean)
			if ok then
				crash("end")
			end
			c.say("gone", { at = c.root.Position })
		end)
		c.again(ab.duration, if form == "gather" then "WHIP" else "CRASH", function()
			crash("press")
		end)
	end

	-- ══ where you stand to strike ════════════════════════════════════════════
	-- sides: the mark stands on one side of it, and stays on that side of the world while it turns to you.
	-- back: it looks where you were a moment longer than you are there
	function R.opening(c, ab, form)
		local pos = c.root.Position
		local m = T.picked(c, c.aim, ab.range) or S.ahead(c, ab.range)
		local mp = m and H.monsterPos(m)
		if not mp then
			S.miss(c, ab.range)
			return
		end
		local struck, over = 0, false
		local way = c.look
		c.say("nick", { at = pos, to = mp, dir = flat(mp - pos), time = CONTACT })
		c.after(CONTACT, function()
			c.hit(m, 0.4, pos)
		end)
		local t0 = os.clock()
		local function place()
			local at = H.monsterPos(m)
			if not at then
				return
			end
			local off = flat(c.root.Position - at)
			if form == "back" then
				way = flat(at - pos) -- (the far side from where you struck)
			else
				way = turn(off, (1.45 + rng:NextNumber() * 0.6) * (if rng:NextNumber() < 0.5 then 1 else -1))
			end
			c.say("mark", { at = at, dir = way, k = struck, of = ab.uses, left = math.max(0.5, ab.duration - (os.clock() - t0)), radius = 3 + m.def.size })
		end
		local function done()
			if not over then
				over = true
				c.say("gone", { at = H.monsterPos(m) or pos })
			end
		end
		c.after(0.2, function()
			if form == "back" then
				H.lure(m, pos, 1.8)
				H.slow(m, 0.25, 1.8)
			end
			place()
		end)
		local lastAt = 0
		c.onBlow(ab.duration, function(o: any)
			if over then
				return false
			end
			local now = os.clock()
			if o ~= m or now - lastAt < 0.12 or now - t0 < 0.22 then
				return true
			end
			local at = H.monsterPos(m)
			local here = c.root.Position
			if not at or flat(here - at):Dot(way) < 0.45 then
				return true
			end
			lastAt = now
			struck += 1
			local last = struck >= ab.uses
			c.hit(m, if form == "back" then 0.75 else (if last then 0.28 else 0.2), here, not last)
			if last or form == "back" then
				if small(m) then
					H.stun(m, 0.9)
				else
					S.open(m, 0.12, 3)
				end
			end
			c.say("struck", { at = at, to = here, dir = way, k = struck, of = ab.uses })
			if last then
				over = true
				c.say("gone", { at = at })
				return false
			end
			place()
			return true
		end)
		-- (it falls before all of it is used: the next one near has an opening too)
		c.run(ab.duration, 0.25, function(left: number)
			if over then
				return false
			end
			if not S.alive(m) then
				local n = T.nearest(c.root.Position, 18)
				if not n or left < 0.8 then
					done()
					return false
				end
				m = n
				place()
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				if struck == 0 and S.alive(m) then
					c.hit(m, 0.16, pos, true)
				end
				done()
			end
		end)
	end

	-- you are where it is, and nothing finds you there. You come out on the side you aim at: at its back, if
	-- you don't. smoke: whoever is near it can't breathe
	function R.stowaway(c, ab, form)
		local pos = c.root.Position
		local m = T.picked(c, c.aim, ab.range) or S.ahead(c, ab.range, 0)
		if not m then
			-- (nobody's shadow: a step through your own)
			local dest = go(c, pos + c.look * ab.range * 0.55, c.look)
			c.say("step", { at = pos, to = dest, dir = c.look })
			S.untouchable(c, 0.3)
			return
		end
		local mp = H.monsterPos(m)
		local t0, over = os.clock(), false
		local ticks = 0
		S.untouchable(c, 0.5)
		-- (they look for you where you were)
		for _, o in H.monstersIn(pos, 34) do
			if o ~= m then
				H.lure(o, pos, 1.2)
			end
		end
		local ahead = mp + flat(mp - pos) * 12
		H.lure(m, ahead, ab.duration)
		c.say("into", { at = pos, to = mp, left = ab.duration, radius = ab.radius, dir = flat(mp - pos) })
		go(c, V(mp.X, pos.Y, mp.Z), c.look)
		local function out(aim: any, byItself: boolean?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = H.monsterPos(m) or c.root.Position
			local rode = math.clamp((os.clock() - t0) / 1.6, 0, 1)
			local mr = m.model and m.model.PrimaryPart
			local behind = if mr then -flat(mr.CFrame.LookVector) else c.look
			local way = behind
			if type(aim) == "table" and type(aim[1]) == "number" and type(aim[3]) == "number" then
				local off = V(aim[1] - at.X, 0, aim[3] - at.Z)
				if off.Magnitude > 2.5 and off.Magnitude < 1e4 then
					way = off.Unit
				end
			end
			local gap = 2.6 + m.def.size * 1.7
			local low = V(at.X, pos.Y, at.Z)
			local far = S.way(low, way, gap)
			if far < gap * 0.6 then
				way = -way
				far = S.way(low, way, gap)
			end
			local dest = low + way * far
			c.ch:PivotTo(CFrame.lookAt(dest, dest - way))
			S.untouchable(c, 0.3)
			c.say("out", { at = dest, to = at, dir = -way, k = rode, radius = ab.radius })
			local share = if byItself then 0.62 else 0.6 + 0.4 * rode
			if form == "smoke" then
				share = math.max(0.3, share - ticks * 0.1)
			end
			if S.alive(m) then
				c.hit(m, share, dest)
				if small(m) then
					H.stun(m, 0.7)
				else
					S.open(m, 0.12, 3)
				end
			end
			for _, o in H.monstersIn(at, ab.radius) do
				if o ~= m then
					c.hit(o, share * 0.6, at)
				end
			end
		end
		local n = 0
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			if not S.alive(m) then
				out(nil, true)
				return false
			end
			S.untouchable(c, 0.3)
			n += 1
			-- (your own client walks you along with it: client/PlayFxBlades. This is for one that doesn't)
			local at = H.monsterPos(m)
			if (V(at.X, 0, at.Z) - V(c.root.Position.X, 0, c.root.Position.Z)).Magnitude > 7 then
				c.ch:PivotTo(CFrame.lookAt(V(at.X, pos.Y, at.Z), V(at.X, pos.Y, at.Z) + c.look))
			end
			if form == "smoke" and n % 6 == 0 then
				ticks += 1
				for _, o in H.monstersIn(at, ab.radius) do
					c.hit(o, 0.1, at, true)
					H.slow(o, 0.5, 1)
				end
			end
			return true
		end, function(ok: boolean)
			if ok then
				out(nil, true)
			end
		end)
		c.again(ab.duration, "STEP OUT", function(aim)
			out(aim)
		end)
	end

	for _, name in { "PlaysBlades2", "PlaysBlades3", "PlaysBlades4", "PlaysBlades5" } do
		(require(script.Parent:WaitForChild(name)) :: any)(R, T, S)
	end
end
