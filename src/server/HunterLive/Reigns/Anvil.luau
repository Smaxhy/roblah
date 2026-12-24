--[[
	THE HEAT (Hunter/ReignsMore: iron_breaker). 0 to 100: blows given and taken raise it, a moment
	without either lets it fall. Between GLOW and SOFT a string's end brings the hammer; above, they
	are soft and blows hurt more. A dodge vents it.
]]
return function(T: any): any
	local H = T.H
	local K: any = { moves = {}, crown = {} }
	local GIVES, TAKES, COOLS = 5, 9, 2.5
	local GLOW, SOFT, SOFTER = 40, 90, 1.25

	function K.new(st: any)
		st.heat, st.lastT, st.holdUntil, st.steadyUntil = 0, 0, 0, 0
	end
	local function warm(st: any, n: number)
		st.lastT = os.clock()
		if st.lastT >= st.steadyUntil then
			st.heat = math.clamp(st.heat + n, 0, 100)
		end
	end
	local function glows(st: any): boolean
		return st.heat >= GLOW
	end
	local function spend(st: any, n: number): number
		if os.clock() < math.max(st.steadyUntil, st.holdUntil) then
			return n
		end
		local out = math.min(n, st.heat)
		st.heat -= out
		return out
	end
	function K.ender(st: any, m: any, amount: number, _how: string)
		local mp = H.monsterPos(m)
		if not mp or not glows(st) then
			return
		end
		for k = 1, if st.tier >= 3 then 2 else 1 do
			T.later(st, 0.1 + (k - 1) * 0.28, function()
				local at = H.monsterPos(m) or mp
				T.say(st, "hammer", { at = T.v3t(at), full = st.heat, k = k })
				for _, x in H.monstersIn(at, 7) do
					T.hurt(st, x, amount * (0.3 + 0.35 * math.min(st.heat, SOFT) / 100) / (if st.tier >= 3 then 1.5 else 1))
				end
			end)
		end
	end
	function K.blow(st: any, _m: any, _amount: number, basic: boolean)
		if basic then
			warm(st, GIVES)
		end
	end
	function K.dodge(st: any)
		if st.tier < 2 or not glows(st) then
			return
		end
		local _, _, root = T.body(st)
		if not root then
			return
		end
		local had = spend(st, st.heat - 15)
		T.say(st, "steam", { at = T.v3t(root.Position), full = had })
		local worth = (st.unit or 0) * 0.5 * had / 100
		for _, x in H.monstersIn(root.Position, 11) do
			T.hurt(st, x, worth)
			H.slow(x, 0.7, 2)
		end
	end
	function K.struck(st: any, _m: any, amount: number): number
		local soft = st.heat > SOFT
		warm(st, TAKES)
		return if soft then amount * SOFTER else amount
	end
	function K.step(st: any, now: number)
		if now < st.steadyUntil then
			st.heat = 85
		elseif now - st.lastT > 2 and now >= st.holdUntil then
			st.heat = math.max(0, st.heat - COOLS)
		elseif st.heat > SOFT and now >= st.holdUntil then
			st.heat -= 0.8
		end
		local how = if st.heat > SOFT then 2 elseif glows(st) then 1 else 0
		if how ~= st.how then
			st.how = how
			T.say(st, "glow", { how = how })
		end
	end
	function K.form(st: any, on: boolean)
		if on then
			st.heat = 85
			st.holdUntil = os.clock() + 12
		end
	end
	function K.hud(st: any): any
		return { n = math.floor(st.heat / 5 + 0.5) * 5, max = 100, hot = glows(st), word = if os.clock() < st.steadyUntil then "UNBENDING" elseif st.heat > SOFT then "TOO HOT" elseif glows(st) then "GLOWING" else nil }
	end
	function K.clear(st: any)
		st.heat = 0
		if st.how ~= 0 then
			st.how = 0
			T.say(st, "glow", { how = 0 })
		end
	end
	-- (what a dodge's steam is worth: the last string's blow, kept as they land)
	local ender = K.ender
	function K.ender(st: any, m: any, amount: number, how: string)
		st.unit = amount
		ender(st, m, amount, how)
	end

	function K.moves.ringing(c: any, ab: any, st: any)
		for i = 1, ab.count do
			c.after((i - 1) * 0.26, function()
				local pos, look = c.root.Position, T.toward(c, ab.range)
				c.all(T.ahead(pos, look, ab.range, 0), 0.2 + i * 0.1, pos, i < ab.count)
				warm(st, 8)
				c.say("blow", { at = pos, dir = look, radius = ab.range, k = i })
				if i == ab.count and glows(st) then
					c.all(H.monstersIn(pos + look * 6, 15), 0.25, pos, true)
					c.say("ring", { at = pos + look * 6, radius = 15 })
				end
			end)
		end
	end
	function K.moves.shoulder(c: any, ab: any, st: any)
		local pos, dest, dir = T.dash(c, ab.range, 0.45, true)
		local r = ab.radius * (0.8 + 0.5 * st.heat / 100)
		c.say("leap", { at = pos, to = dest, dir = dir, radius = r })
		c.after(0.28, function()
			c.all(H.monstersIn(dest, r), 0.85 + 0.25 * st.heat / 100, dest)
			c.say("land", { at = dest, radius = r })
			warm(st, 12)
		end)
	end
	function K.moves.quake(c: any, ab: any, st: any)
		local at = c.root.Position
		local had = spend(st, 33)
		c.all(H.monstersIn(at, ab.radius), 0.7, at)
		c.say("quake", { at = at, radius = ab.radius, full = had })
		if had > 5 then
			local n = 0
			c.run(3.2, 1, function()
				n += 1
				c.all(H.monstersIn(at, ab.radius), 0.45 * had / 33 / 3, at, true)
				return n < 3
			end)
		end
	end
	function K.moves.chains(c: any, ab: any, st: any)
		local at = T.at(c, ab.range, ab.radius)
		local list = H.monstersIn(at, ab.radius)
		c.say("chains", { at = at, radius = ab.radius, left = ab.duration, targets = T.spots(list, 4) })
		c.all(list, 0.65, at)
		st.holdUntil = os.clock() + ab.duration
		warm(st, 20)
		local held, more = {}, 0
		for _, m in list do
			held[m] = true
		end
		c.onBlow(ab.duration, function(m: any, _a: number, basic: boolean)
			if basic and held[m] and more < 0.6 then
				more += 0.12
				c.hit(m, 0.12, nil, true)
				local mp = H.monsterPos(m)
				if mp then
					T.say(st, "hammer", { at = T.v3t(mp), full = 40, k = 1 })
				end
			end
			return true
		end)
	end
	function K.moves.unbending(c: any, ab: any, st: any)
		st.heat = 85
		st.steadyUntil = os.clock() + ab.duration
		c.say("unbending", { at = c.root.Position, left = ab.duration })
		c.all(H.monstersIn(c.root.Position, 10), 0.6, c.root.Position)
		c.onStruck(ab.duration, function(_m: any, amount: number)
			return amount * 0.65
		end)
	end
	function K.crown.world(c: any, ab: any, st: any)
		local at = c.root.Position
		local had = st.heat
		c.say("glow", { at = at, radius = ab.radius, time = ab.delay })
		c.after(ab.delay, function()
			c.all(H.monstersIn(at, ab.radius), 0.85 + 0.25 * had / 100, at)
			c.say("fall", { at = at, radius = ab.radius })
			st.heat = 60
			st.lastT = os.clock()
		end)
	end
	return K
end
