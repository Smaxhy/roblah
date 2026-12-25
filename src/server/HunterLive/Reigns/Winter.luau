--[[
	HELD WINTER (Hunter/ReignsMore: rimeblade). A frozen foe keeps part of each blow in its ice, up to
	`cap`; breaking it lets all of that go, half of it on whoever stands near. Thawed, it is lost.
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local KEPT = 0.35 -- (of a blow on a frozen foe)
	local LEFT = 5

	function K.new(st: any)
		st.held, st.order = {}, {}
	end
	local function off(st: any, m: any)
		local h = st.held[m]
		if h then
			st.held[m] = nil
			table.remove(st.order, table.find(st.order, m) :: number)
		end
		return h
	end
	-- o: { cap, start, left, c?, last? (it doesn't jump on) }
	local function freeze(st: any, m: any, o: any)
		local mp = H.monsterPos(m)
		if not mp or m.hum.Health <= 0 then
			return
		end
		local now = os.clock()
		local h = st.held[m]
		if h then
			h.untilT = math.max(h.untilT, now + o.left)
			h.cap = math.max(h.cap, o.cap)
			h.pool = math.min(h.cap, h.pool + (o.start or 0))
		else
			if #st.order >= st.rule.max[st.tier] then
				local old = st.order[1]
				local gone = off(st, old)
				T.say(st, "thaw", { ids = { gone.id } })
			end
			h = { id = T.id(), untilT = now + o.left, cap = o.cap, pool = o.start or 0, c = o.c, last = o.last }
			st.held[m] = h
			table.insert(st.order, m)
			T.say(st, "ice", { n = h.id, at = T.v3t(mp), left = o.left, size = m.def.size or 1, floor = T.floorAt(st) })
		end
		if T.small(m) then
			H.stun(m, math.min(o.left, 3))
		else
			H.slow(m, 0.65, o.left)
		end
	end
	local function burst(st: any, m: any, c: any, amount: number, mp: Vector3?)
		if amount <= 0 or m.hum.Health <= 0 then
			return
		end
		if c then
			if c.fine() then
				c.hit(m, amount / math.max(1, c.dmg), mp, true)
			end
		else
			T.hurt(st, m, amount)
		end
	end
	local function shatter(st: any, m: any, quiet: boolean?)
		local h = off(st, m)
		if not h then
			return
		end
		local mp = H.monsterPos(m)
		T.say(st, "break", { ids = { h.id }, at = mp and T.v3t(mp) or nil, full = math.floor(h.pool / math.max(1, h.cap) * 10) / 10 })
		if not mp then
			return
		end
		burst(st, m, h.c, h.pool, mp)
		local nextOne, nd = nil, 14
		for _, x in H.monstersIn(mp, 14) do
			local xp = x ~= m and H.monsterPos(x)
			if xp then
				local d = (xp - mp).Magnitude
				if d <= 8 then
					burst(st, x, h.c, h.pool * 0.5, mp)
				end
				if d < nd and not st.held[x] and x.hum.Health > 0 then
					nextOne, nd = x, d
				end
			end
		end
		if st.tier >= 2 and nextOne and not h.last and not quiet then
			freeze(st, nextOne, { cap = h.cap * 0.5, left = 3, c = h.c, last = true })
		end
	end
	local function all(st: any, quiet: boolean?)
		for _, m in table.clone(st.order) do
			shatter(st, m, quiet)
		end
	end

	function K.ender(st: any, m: any, amount: number, how: string)
		if how == "heavy" then
			all(st)
		else
			freeze(st, m, { cap = amount * 1.5, start = amount * 0.15, left = LEFT })
		end
	end
	function K.blow(st: any, m: any, amount: number)
		local h = st.held[m]
		if h then
			h.pool = math.min(h.cap, h.pool + amount * KEPT)
		end
	end
	function K.struck(_st: any, _m: any, amount: number): number
		return amount
	end
	function K.step(st: any, now: number)
		local gone = {}
		for i = #st.order, 1, -1 do
			local m = st.order[i]
			local h = st.held[m]
			if m.hum.Health <= 0 or not m.model.Parent then
				-- (what dies in the ice breaks in it)
				shatter(st, m)
			elseif now >= h.untilT then
				off(st, m)
				table.insert(gone, h.id)
			end
		end
		if #gone > 0 then
			T.say(st, "thaw", { ids = gone })
		end
	end
	function K.form(st: any, on: boolean)
		local _, _, root = T.body(st)
		if on and root then
			-- (the air round you: whoever is near freezes as it comes on)
			for i, m in H.monstersIn(root.Position, 14) do
				if i <= st.rule.max[st.tier] then
					freeze(st, m, { cap = 0, left = 2.5, last = true })
				end
			end
		end
	end
	function K.hud(st: any): any
		local now, pool, cap, soon = os.clock(), 0, 0, false
		for _, h in st.held do
			pool += h.pool
			cap += h.cap
			soon = soon or h.untilT - now < 1.2
		end
		local pct = if cap > 0 then math.floor(pool / cap * 20 + 0.5) * 5 else 0
		return { n = pct, max = 100, count = #st.order, hot = pct >= 60, word = if soon then "THAWING" elseif pct >= 60 then "BREAK IT" else nil }
	end
	function K.clear(st: any)
		local ids = {}
		for _, h in st.held do
			table.insert(ids, h.id)
		end
		st.held, st.order = {}, {}
		if #ids > 0 then
			T.say(st, "thaw", { ids = ids })
		end
	end

	-- ══ the moves ══
	function K.moves.reaper(c: any, ab: any, st: any)
		local pos, look = c.root.Position, c.look
		c.say("cut", { at = pos, dir = look, radius = ab.range })
		for _, m in T.ahead(pos, look, ab.range, ab.arc) do
			c.hit(m, 0.6, pos)
			freeze(st, m, { cap = c.dmg * 0.4, start = c.dmg * 0.2, left = 4.5, c = c })
		end
	end
	function K.moves.road(c: any, ab: any, st: any)
		local pos, dest, dir = T.dash(c, ab.range, 0.3)
		c.say("road", { at = pos, to = dest, dir = dir, left = ab.duration })
		local len = (dest - pos).Magnitude
		local done: { [any]: boolean } = {}
		local n = 0
		local function touch(first: boolean?)
			for _, m in H.along(pos, dir, len, ab.width) do
				if not done[m] and (first or n < 4) then
					done[m] = true
					n += 1
					c.hit(m, 0.55, pos, true)
					freeze(st, m, { cap = c.dmg * 0.45, start = c.dmg * 0.15, left = 3.5, c = c })
				end
			end
		end
		touch(true)
		c.run(ab.duration, 0.5, function()
			touch()
			return true
		end)
	end
	function K.moves.whiteout(c: any, ab: any, st: any)
		local at = c.smartAim(ab.range, ab.radius)
		c.say("snow", { at = at, radius = ab.radius, left = ab.duration })
		local ticks = ab.duration / 0.5
		local k = 0
		c.run(ab.duration, 0.5, function()
			k += 1
			for _, m in H.monstersIn(at, ab.radius) do
				c.hit(m, 0.6 / ticks, at, true)
				local h = st.held[m]
				if h then
					h.untilT = math.max(h.untilT, os.clock() + 1.5)
				elseif k % 4 == 2 then
					freeze(st, m, { cap = c.dmg * 0.4, start = c.dmg * 0.15, left = 3, c = c })
				end
			end
			return true
		end, function()
			for _, m in H.monstersIn(at, ab.radius) do
				shatter(st, m, true)
			end
			c.say("clear", { at = at, radius = ab.radius })
		end)
	end
	function K.moves.coffin(c: any, ab: any, st: any)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		c.say("coffin", { at = at, radius = ab.radius })
		if not m then
			return
		end
		c.hit(m, 0.25, at)
		freeze(st, m, { cap = c.dmg * 0.75, start = c.dmg * 0.3, left = ab.duration, c = c })
		c.again(ab.duration - 0.2, "BREAK", function()
			shatter(st, m)
			return false
		end)
	end
	function K.moves.mantle(c: any, ab: any, st: any)
		c.say("mantle", { at = c.root.Position, left = ab.duration })
		local nextT = 0
		c.onStruck(ab.duration, function(m: any, amount: number)
			local now = os.clock()
			if m and m.hum and now >= nextT then
				nextT = now + 0.8
				c.hit(m, 0.25, c.root.Position, true)
				freeze(st, m, { cap = c.dmg * 0.4, start = c.dmg * 0.15, left = 3.5, c = c })
			end
			return amount * 0.6
		end)
		c.all(H.monstersIn(c.root.Position, ab.radius), 0.3, c.root.Position, true)
	end
	function K.crown.winter(c: any, ab: any, st: any)
		local at = c.root.Position
		c.say("coming", { at = at, radius = ab.radius, time = ab.delay })
		c.after(ab.delay, function()
			c.say("winter", { at = at, radius = ab.radius, left = ab.duration })
			local list = H.monstersIn(at, ab.radius)
			-- (the whole district: past the six you hold by hand, for these seconds only)
			local pool: { [any]: number } = {}
			for _, m in list do
				c.hit(m, 0.3, at)
				pool[m] = c.dmg * 0.3
				if T.small(m) then
					H.stun(m, ab.duration)
				else
					H.slow(m, 0.4, ab.duration)
				end
			end
			c.onBlow(ab.duration, function(m: any, amount: number)
				if pool[m] then
					pool[m] = math.min(c.dmg * 0.7, pool[m] + amount * KEPT)
				end
				return true
			end)
			c.after(ab.duration, function()
				c.say("shatter", { at = at, radius = ab.radius })
				for m, held in pool do
					if m.hum.Health > 0 then
						c.hit(m, held / math.max(1, c.dmg), at)
					end
				end
				all(st, true)
			end)
		end)
	end
	-- (only in the form: Hunter/Forms) everything stops but you
	function K.awake(c: any, ab: any, st: any)
		local at = c.root.Position
		local over = false
		c.say("hush", { at = at, radius = ab.radius, time = ab.duration })
		for _, m in H.monstersIn(at, ab.radius) do
			if m.hum.Health > 0 then
				freeze(st, m, { cap = c.dmg * 0.35, left = ab.duration + 0.4, c = c, last = true })
				H.stun(m, if T.small(m) then ab.duration else ab.duration * 0.45)
			end
		end
		local function crack()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("crack", { at = at, radius = ab.radius })
			all(st, true)
			c.all(H.monstersIn(at, ab.radius), 0.85, at)
		end
		c.again(ab.duration, "BREAK IT", crack)
		c.after(ab.duration, crack)
	end
	return K
end
