--[[
	THE TIDE (Hunter/ReignsMore: tidewall). 0 (low water) to 100 (high), rising and falling by itself
	about once in fourteen seconds. High throws, low drags in and softens blows. A heavy string turns
	it; at the very top or bottom the turn breaks over everyone near (a window of about a second and a half).
]]
return function(T: any): any
	local H = T.H
	local K: any = { moves = {}, crown = {} }
	local PACE = 3.4 -- (each quarter second)
	local EDGE = 14 -- (this near the top or the bottom counts)

	function K.new(st: any)
		st.water, st.way, st.stillUntil, st.lowUntil = 20, 1, 0, 0
	end
	local function high(st: any): boolean
		return st.water >= 50 and os.clock() >= st.lowUntil
	end
	local function flow(st: any)
		T.say(st, "water", { n = 0, h = math.floor(st.water), way = st.way })
	end
	local function turn(st: any, way: number?)
		st.way = way or -st.way
		flow(st)
	end
	local function drag(m: any, at: Vector3)
		if T.small(m) then
			H.lure(m, at, 0.9)
		end
	end
	function K.ender(st: any, m: any, amount: number, how: string)
		local _, _, root = T.body(st)
		local mp = H.monsterPos(m)
		if not root or not mp then
			return
		end
		local pos = root.Position
		local look = H.flat(if (mp - pos).Magnitude > 1 then mp - pos else root.CFrame.LookVector)
		if how == "heavy" and st.tier >= 2 then
			local atTop, atLow = st.water >= 100 - EDGE, st.water <= EDGE
			turn(st, if atTop then -1 elseif atLow then 1 else nil)
			if atTop or atLow then
				T.say(st, "breaks", { at = T.v3t(pos), radius = 16, high = atTop })
				for _, x in H.monstersIn(pos, 16) do
					T.hurt(st, x, amount * 0.7)
					if atTop then
						H.push(x, pos, { knock = 34 })
					else
						drag(x, pos + look * 4)
					end
				end
				return
			end
		end
		if high(st) then
			T.say(st, "wave", { at = T.v3t(pos), dir = { look.X, 0, look.Z } })
			for _, x in T.ahead(pos, look, 20, 0.3) do
				T.hurt(st, x, amount * 0.45)
				H.push(x, pos, { knock = 18 })
			end
		else
			T.say(st, "drag", { at = T.v3t(pos + look * 4), radius = 16 })
			for _, x in H.monstersIn(pos, 16) do
				drag(x, pos + look * 4)
				T.hurt(st, x, amount * 0.25)
			end
		end
	end
	function K.struck(st: any, _m: any, amount: number): number
		if high(st) then
			if os.clock() >= st.stillUntil then
				st.water = math.max(0, st.water - 12)
				st.way = -1
				flow(st)
			end
			return amount
		end
		return amount * 0.8
	end
	function K.step(st: any, now: number)
		if now < st.stillUntil then
			return
		end
		st.water += st.way * PACE
		if st.water >= 100 or st.water <= 0 then
			st.water = math.clamp(st.water, 0, 100)
			-- (it stands a moment at each end)
			if not st.endT then
				st.endT = now + 0.9
			elseif now >= st.endT then
				st.endT = nil
				turn(st)
			end
		else
			st.endT = nil
		end
		if now >= (st.tellT or 0) then
			st.tellT = now + 3
			flow(st)
		end
	end
	function K.form(st: any, on: boolean)
		if on then
			st.water, st.way = 100, -1
			flow(st)
		end
	end
	function K.hud(st: any): any
		local edge = st.water >= 100 - EDGE or st.water <= EDGE
		return { n = math.floor(st.water / 10 + 0.5) * 10, max = 100, hot = edge and st.tier >= 2, word = if edge and st.tier >= 2 then "TURN IT NOW" elseif high(st) then "HIGH" else "LOW" }
	end
	function K.clear(st: any)
		st.stillUntil, st.lowUntil = 0, 0
		T.say(st, "out", { ids = { 0 } })
	end

	function K.moves.undertow(c: any, ab: any, st: any)
		local pos, look = c.root.Position, T.toward(c, ab.range)
		local up = high(st)
		local list = T.ahead(pos, look, ab.range, 0.1)
		c.all(list, if up then 1.05 else 0.6, pos)
		c.say("undertow", { at = pos, dir = look, radius = ab.range, high = up })
		if up then
			for _, m in list do
				H.push(m, pos, { knock = 36 })
			end
		else
			for _, m in list do
				drag(m, pos + look * 4)
			end
			c.after(0.35, function()
				c.all(H.monstersIn(c.root.Position + look * 5, 10), 0.5, nil, true)
				c.say("again", { at = c.root.Position + look * 5, dir = look, radius = 10 })
			end)
		end
	end
	function K.moves.ride(c: any, ab: any, st: any)
		local up = high(st)
		local pos, dest, dir = T.dash(c, ab.range * (if up then 1.3 else 0.8), 0.4)
		c.say("ride", { at = pos, to = dest, dir = dir, high = up })
		local list = H.along(pos, dir, (dest - pos).Magnitude + 3, ab.width)
		c.all(list, if up then 1.05 else 0.75, pos)
		if up then
			for _, m in list do
				H.push(m, pos, { knock = 30 })
			end
		else
			c.mend(0.05 + 0.02 * math.min(4, #list))
		end
	end
	function K.moves.maelstrom(c: any, ab: any, st: any)
		local at = c.smartAim(ab.range, ab.radius)
		st.stillUntil = os.clock() + ab.duration
		c.say("maelstrom", { at = at, radius = ab.radius, left = ab.duration })
		c.run(ab.duration, 0.75, function()
			for _, m in H.monstersIn(at, ab.radius) do
				c.hit(m, 0.16, at, true)
				drag(m, at)
			end
			return true
		end)
	end
	function K.moves.prison(c: any, ab: any, st: any)
		local at = T.at(c, ab.range, ab.radius)
		c.say("prison", { at = at, radius = ab.radius, left = ab.duration })
		c.all(H.monstersIn(at, ab.radius), 0.6, at)
		c.after(ab.duration, function()
			c.all(H.monstersIn(at, ab.radius + 4), 0.6, at)
			c.say("burst", { at = at, radius = ab.radius + 4 })
			turn(st)
		end)
	end
	function K.moves.dome(c: any, ab: any, st: any)
		local at = c.root.Position
		st.lowUntil = os.clock() + ab.duration
		c.say("dome", { at = at, radius = ab.radius, left = ab.duration })
		c.all(H.monstersIn(at, ab.radius), 0.55, at)
		c.run(ab.duration, 1, function()
			for _, p in H.playersIn(at, ab.radius) do
				if p.player ~= c.player then
					H.healPlayer(p, 0.015)
				end
			end
			if (c.root.Position - at).Magnitude <= ab.radius then
				c.mend(0.012)
			end
			return true
		end)
		c.onStruck(ab.duration, function(_m: any, amount: number)
			return if (c.root.Position - at).Magnitude <= ab.radius + 1 then amount * 0.75 else amount
		end)
	end
	function K.crown.flood(c: any, ab: any, st: any)
		local at = c.root.Position
		c.say("ebb", { at = at, radius = ab.radius, time = ab.delay })
		st.stillUntil = os.clock() + ab.delay
		for _, m in H.monstersIn(at, ab.radius) do
			drag(m, at + H.flat((H.monsterPos(m) or at) - at) * 8)
		end
		c.after(ab.delay, function()
			c.all(H.monstersIn(at, ab.radius), 1.08, at)
			c.say("flood", { at = at, radius = ab.radius })
			st.water, st.way = 100, -1
			flow(st)
		end)
	end
	return K
end
