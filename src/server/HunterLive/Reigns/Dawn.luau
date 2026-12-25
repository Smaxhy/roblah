--[[
	THE SUN (Hunter/ReignsMore: exorcist). One small sun with a height, 0 to 100. What stands in its
	light burns, harder the higher it is; friends and its owner get Health back. Moved, it starts low.
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local LIGHT, LIFE, CLIMB = 13, 14, 2.2 -- (CLIMB: each quarter second)
	local BURN, BEAM = 0.05, 0.8 -- (of the blow that hung it: each half second; of a heavy string's end)
	local LOW = 12

	function K.new(st: any)
		st.sun, st.tickT = nil, 0
	end
	local function down(st: any)
		if st.sun then
			T.say(st, "set", { ids = { st.sun.id } })
			st.sun = nil
		end
	end
	local function lit(st: any, at: Vector3): boolean
		local s = st.sun
		return s ~= nil and V(at.X - s.pos.X, 0, at.Z - s.pos.Z).Magnitude <= s.r
	end
	-- o: { fuel, keep? (it doesn't lose its height), r?, c? }
	local function hang(st: any, at: Vector3, o: any)
		local _, _, root = T.body(st)
		if not root then
			return
		end
		at = V(at.X, root.Position.Y, at.Z)
		local s = st.sun
		if s and (o.keep or lit(st, at)) then
			-- (still in its light: it stays where it is, and the day goes on)
			if o.keep then
				s.pos = at
			end
		elseif s then
			s.pos = at
			s.h = if st.tier >= 3 then math.max(LOW, s.h * 0.5) else LOW
		else
			s = { id = T.id(), pos = at, h = LOW }
			st.sun = s
		end
		s.fuel, s.r, s.untilT = math.max(o.fuel, (s.fuel or 0) * 0.8), o.r or LIGHT, os.clock() + LIFE
		T.say(st, "sun", { n = s.id, at = T.v3t(s.pos), h = math.floor(s.h), radius = s.r, left = LIFE, floor = T.floorAt(st) })
	end
	local function strong(st: any): number
		return if st.sun then st.sun.h / 100 else 0
	end
	function K.ender(st: any, m: any, amount: number, how: string)
		local mp = H.monsterPos(m)
		if not mp then
			return
		end
		if how ~= "heavy" then
			hang(st, mp, { fuel = amount })
			return
		end
		local s = st.sun
		if s and lit(st, mp) then
			local worth = amount * BEAM * (0.3 + 0.7 * strong(st))
			T.say(st, "beam", { n = s.id, at = T.v3t(mp), h = math.floor(s.h) })
			T.later(st, 0.15, function()
				for _, x in H.monstersIn(mp, 5) do
					T.hurt(st, x, if x == m then worth else worth * 0.5)
				end
			end)
		end
	end
	function K.struck(_st: any, _m: any, amount: number): number
		return amount
	end
	function K.step(st: any, now: number)
		local _, h, root = T.body(st)
		local s = st.sun
		if not s or not root then
			return
		end
		if now >= s.untilT then
			down(st)
			return
		end
		if s.follow and now < s.follow then
			s.pos = root.Position
		end
		s.h = math.min(100, s.h + CLIMB)
		if now < st.tickT then
			return
		end
		st.tickT = now + 0.5
		for _, m in H.monstersIn(s.pos, s.r) do
			T.hurt(st, m, s.fuel * BURN * (0.6 + 0.6 * s.h / 100))
		end
		if st.tier >= 2 then
			local gives = 0.004 + 0.006 * s.h / 100
			for _, p in H.playersIn(s.pos, s.r) do
				if p.player ~= st.player then
					H.healPlayer(p, gives)
				end
			end
			for _, a in H.npcAlliesIn(s.pos, s.r) do
				H.healNpc(a, gives)
			end
			if lit(st, root.Position) then
				h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * gives)
			end
		end
		local noon = s.h >= 100
		if noon ~= s.noon then
			s.noon = noon
			if noon then
				T.say(st, "noon", { n = s.id, at = T.v3t(s.pos), radius = s.r })
			end
		end
	end
	function K.form(st: any, on: boolean)
		if on and st.sun then
			st.sun.h = 100
		end
	end
	function K.hud(st: any): any
		local s = st.sun
		return { n = if s then math.floor(s.h / 5) * 5 else 0, max = 100, hot = s ~= nil and s.h >= 100, word = if not s then nil elseif s.h >= 100 then "NOON" elseif s.h < 40 then "MORNING" else nil }
	end
	function K.clear(st: any)
		down(st)
	end

	function K.moves.ray(c: any, ab: any, st: any)
		local pos = c.root.Position
		local at = T.at(c, ab.range, 5)
		local dir = H.flat(at - pos)
		local len = math.max(4, V(at.X - pos.X, 0, at.Z - pos.Z).Magnitude)
		c.say("ray", { at = pos, to = at, dir = dir, sun = st.sun and T.v3t(st.sun.pos) or nil })
		c.all(H.along(pos, dir, len + 4, ab.width), 0.7, pos)
		if st.sun then
			local more = 0.15 + 0.35 * strong(st)
			c.after(0.12, function()
				c.all(H.monstersIn(at, 7), more, at, true)
				hang(st, at, { fuel = c.dmg * 0.6, keep = lit(st, at) or nil })
			end)
		else
			hang(st, at, { fuel = c.dmg * 0.6 })
		end
	end
	function K.moves.step(c: any, ab: any, st: any)
		local pos = c.root.Position
		local s = st.sun
		local want = if s and (s.pos - pos).Magnitude <= ab.range then s.pos else c.smartAim(30, ab.radius)
		local off = V(want.X - pos.X, 0, want.Z - pos.Z)
		local dir = if off.Magnitude > 0.5 then off.Unit else c.look
		local dest = pos + dir * H.clearDistance(pos, dir, math.min(ab.range, off.Magnitude))
		c.ch:PivotTo(CFrame.lookAt(dest, dest + c.look))
		T.safe(c, 0.35)
		c.say("step", { at = pos, to = dest, radius = ab.radius })
		c.all(H.monstersIn(dest, ab.radius), 0.6 + 0.4 * strong(st), dest)
		c.h.Health = math.min(c.h.MaxHealth, c.h.Health + c.h.MaxHealth * (0.05 + 0.07 * strong(st)))
		if not s then
			hang(st, dest, { fuel = c.dmg * 0.6 })
		end
	end
	function K.moves.beams(c: any, ab: any, st: any)
		if not st.sun then
			hang(st, T.at(c, ab.range, LIGHT), { fuel = c.dmg * 0.6 })
		end
		local each = (0.85 + 0.35 * strong(st)) / ab.count
		for i = 1, ab.count do
			c.after(0.2 + (i - 1) * 0.16, function()
				local s = st.sun
				local list = if s then H.monstersIn(s.pos, s.r + 4) else {}
				local m = list[(i - 1) % math.max(1, #list) + 1]
				local mp = m and H.monsterPos(m)
				if s and mp then
					c.hit(m, each, s.pos, i > 1)
					c.say("beam", { at = s.pos, to = mp, k = i })
				end
			end)
		end
	end
	function K.moves.chains(c: any, ab: any, st: any)
		local at = T.at(c, ab.range, ab.radius)
		local list = H.monstersIn(at, ab.radius)
		c.say("chains", { at = at, radius = ab.radius, left = ab.duration, targets = T.spots(list, 5) })
		c.all(list, 0.72, at)
		hang(st, at, { fuel = c.dmg * 0.6, keep = true })
	end
	function K.moves.halo(c: any, ab: any, st: any)
		hang(st, c.root.Position, { fuel = c.dmg * 0.6, keep = true, r = ab.radius })
		st.sun.follow = os.clock() + ab.duration
		c.say("halo", { at = c.root.Position, radius = ab.radius, left = ab.duration })
		c.all(H.monstersIn(c.root.Position, ab.radius), 0.4, c.root.Position, true)
		c.h.Health = math.min(c.h.MaxHealth, c.h.Health + c.h.MaxHealth * 0.08)
		c.onStruck(ab.duration, function(_m: any, amount: number)
			return amount * 0.85
		end)
	end
	function K.crown.noon(c: any, ab: any, st: any)
		local at = c.root.Position
		local from = strong(st)
		c.say("rise", { at = at, radius = ab.radius, time = ab.delay })
		down(st)
		c.after(ab.delay, function()
			c.say("noon", { at = at, radius = ab.radius, left = ab.duration })
			local n = 0
			c.run(ab.duration, ab.duration / 5 - 0.02, function()
				n += 1
				if n > 5 then
					return false
				end
				c.all(H.monstersIn(at, ab.radius), (0.8 + 0.25 * from) / 5, at, true)
				for _, p in H.playersIn(at, ab.radius) do
					H.healPlayer(p, 0.05)
				end
				return true
			end, function()
				c.say("dusk", { at = at, radius = ab.radius })
			end)
		end)
	end
	-- (only in the form: Hunter/Forms) it is noon over you, and nobody in it falls
	function K.awake(c: any, ab: any, st: any)
		local ticks = math.max(1, math.floor(ab.duration / ab.tick + 0.5))
		local k = 0
		c.say("noonup", { at = c.root.Position, radius = ab.radius, left = ab.duration })
		c.run(ab.duration + 0.1, ab.tick, function()
			k += 1
			local at = c.root.Position
			local last = k > ticks - 2
			c.all(H.monstersIn(at, ab.radius), if last then 0.2 else 0.6 / (ticks - 2), at, not last)
			for _, p in H.playersIn(at, ab.radius) do
				local hum = p.hum
				c.onStruck(ab.tick + 0.15, function(_: any, amount: number): number
					return math.min(amount, math.max(0, hum.Health - hum.MaxHealth * 0.05))
				end, p.player)
				H.healPlayer(p, 0.022)
			end
			for _, a in H.npcAlliesIn(at, ab.radius) do
				H.healNpc(a, 0.022)
			end
			if last then
				c.say("noonburn", { at = at, radius = ab.radius, k = k })
			end
			return k < ticks
		end, function()
			c.say("noonend", { at = c.root.Position, radius = ab.radius })
			if st.sun then
				st.sun.h = 100
			end
		end)
	end
	return K
end
