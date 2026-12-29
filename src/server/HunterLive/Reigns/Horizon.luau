--[[
	THE LONG BREATH (Hunter/ReignsMore: marksman). Aim, 0 to 100: stillness gives it, walking and a foe
	close by take it. A string ended with a settled aim calls a second arrow down.
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local STEADY, CLOSE, LOSES = 50, 11, 14
	local LEAP, FAR = 14, 54 -- (studs: the least a leap back is, and how far from the foe it ends)

	function K.new(st: any)
		st.aim, st.keepUntil, st.pinned = 0, 0, nil
	end
	local function full(st: any): number
		return st.aim / 100
	end
	local function take(st: any, n: number)
		if os.clock() >= st.keepUntil then
			st.aim = math.max(0, st.aim - n)
		end
	end
	function K.ender(st: any, m: any, amount: number, _how: string)
		local _, _, root = T.body(st)
		local mp = H.monsterPos(m)
		if not root or not mp then
			return
		end
		if st.pinned and st.pinned.m == m and os.clock() < st.pinned.untilT then
			st.aim = math.min(100, st.aim + 40)
		end
		if st.aim < STEADY then
			return
		end
		local far = math.clamp(((mp - root.Position).Magnitude - 14) / 40, 0, 1)
		local worth = amount * 0.55 * full(st) * (if st.tier >= 2 then 1 + 0.5 * far else 1)
		T.say(st, "loosed", { at = T.v3t(root.Position), to = T.v3t(mp) })
		take(st, 40)
		T.later(st, 0.55, function()
			local p = H.monsterPos(m)
			if p and m.hum.Health > 0 then
				T.say(st, "falls", { at = T.v3t(p) })
				T.hurt(st, m, worth)
			end
		end)
	end
	function K.struck(st: any, _m: any, amount: number): number
		take(st, 25)
		return amount
	end
	function K.step(st: any, _now: number)
		local _, _, root = T.body(st)
		if not root then
			return
		end
		local moved = st.was and V(root.Position.X - st.was.X, 0, root.Position.Z - st.was.Z).Magnitude or 0
		st.was = root.Position
		st.near = #H.monstersIn(root.Position, CLOSE) > 0
		if moved > 1.2 then
			take(st, LOSES)
		elseif st.near then
			-- (somebody in your face: it never settles past 40)
			if st.aim > 40 then
				take(st, 5)
			else
				st.aim = math.min(40, st.aim + st.rule.pace[st.tier] * 0.4)
			end
		else
			st.aim = math.min(100, st.aim + st.rule.pace[st.tier])
		end
	end
	function K.form(st: any, on: boolean)
		if on then
			st.aim = 100
		end
	end
	function K.hud(st: any): any
		return { n = math.floor(st.aim / 5 + 0.5) * 5, max = 100, hot = st.aim >= STEADY, word = if os.clock() < st.keepUntil then "BREATHE OUT" elseif st.near and st.aim < STEADY then "TOO CLOSE" elseif st.aim >= STEADY then "STEADY" else nil }
	end
	function K.clear(st: any)
		st.aim, st.pinned = 0, nil
	end

	function K.moves.past(c: any, ab: any, st: any)
		local pos, look = c.root.Position, T.toward(c, ab.range)
		local steady = st.aim >= STEADY
		c.all(H.along(pos, look, ab.range, ab.width), 0.7, pos)
		c.say("arrow", { at = pos, to = pos + look * ab.range, dir = look, full = false })
		if steady then
			local more = 0.2 + 0.3 * full(st)
			c.after(0.3, function()
				c.all(H.along(pos, look, ab.range, ab.width * 1.4), more, pos, true)
				c.say("arrow", { at = pos, to = pos + look * ab.range, dir = look, full = true })
			end)
			take(st, 30)
		end
	end
	function K.moves.leap(c: any, ab: any, st: any)
		local aimed, pos, look = st.aim, c.root.Position, T.toward(c, 60)
		local back = -look
		-- (back to where a bow still reaches: a high rank's leap is 120 studs long, and from there nobody shoots)
		local m = T.pick(c, 60)
		local mp = m and H.monsterPos(m)
		local gap = if mp then V(mp.X - pos.X, 0, mp.Z - pos.Z).Magnitude else 0
		local dest = pos + back * H.clearDistance(pos, back, math.min(ab.range, math.max(LEAP, FAR - gap)))
		c.ch:PivotTo(CFrame.lookAt(dest, dest + look))
		T.safe(c, 0.4)
		c.say("leap", { at = pos, to = dest, dir = look })
		local each = (0.75 + 0.35 * aimed / 100) / ab.count
		for i = 1, ab.count do
			c.after((i - 1) * 0.1, function()
				local m = T.nearest(pos + look * 14, 40, nil)
				local mp = m and H.monsterPos(m)
				if m and mp then
					c.hit(m, each, dest, i > 1)
					c.say("shot", { at = dest, to = mp, k = i })
				end
			end)
		end
		st.was = dest
		st.aim = aimed
	end
	function K.moves.rain(c: any, ab: any, st: any)
		local at = c.smartAim(ab.range, ab.radius)
		local f = full(st)
		local r = ab.radius * (1 - 0.3 * f)
		c.say("up", { at = c.root.Position, to = at, radius = r, time = ab.delay })
		take(st, 20)
		for k = 0, 2 do
			c.after(ab.delay + k * 0.22, function()
				c.all(H.monstersIn(at, r), (0.75 + 0.35 * f) / 3, at, k > 0)
				c.say("down", { at = at, radius = r, k = k })
			end)
		end
	end
	function K.moves.pin(c: any, ab: any, st: any)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		c.say("pin", { at = at, radius = ab.radius, left = ab.duration })
		c.all(H.monstersIn(at, ab.radius), 0.75 + 0.3 * full(st), at)
		if m then
			st.pinned = { m = m, untilT = os.clock() + ab.duration }
			c.onBlow(ab.duration, function(x: any)
				if x == m then
					st.aim = math.min(100, st.aim + 12)
				end
				return true
			end)
		end
	end
	function K.moves.eye(c: any, ab: any, st: any)
		st.aim = 100
		st.keepUntil = os.clock() + ab.duration
		c.say("eye", { at = c.root.Position, left = ab.duration })
		local n = 0
		c.onBlow(ab.duration, function(m: any, _a: number, basic: boolean)
			-- (while it lasts every third arrow has another behind it)
			if basic then
				n += 1
				local mp = H.monsterPos(m)
				if n % 3 == 0 and n <= 12 and mp then
					c.hit(m, 0.26, mp, true)
					T.say(st, "falls", { at = T.v3t(mp) })
				end
			end
			return true
		end)
	end
	function K.crown.over(c: any, ab: any, st: any)
		local at = c.root.Position
		local f = full(st)
		c.say("dark", { at = at, radius = ab.radius, time = ab.delay })
		T.safe(c, 0.6)
		c.after(ab.delay, function()
			local list = H.monstersIn(at, ab.radius)
			c.say("fall", { at = at, radius = ab.radius, targets = T.spots(list, 14) })
			c.after(0.12, function()
				c.all(list, 0.75 + 0.3 * f, at)
			end)
		end)
		take(st, 100)
	end
	return K
end
