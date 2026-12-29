--[[
	HUNGER (Hunter/ReignsMore: wildheart). Fed, 0 to 100: blows feed it, time empties it. Full, the end
	of a string pounces. The beast's shape claws twice and starves twice as fast (never to death).
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local EACH, SKILL, EMPTIES, FLOOR = 9, 12, 1.2, 0.12

	function K.new(st: any)
		st.fed, st.beastUntil, st.prey, st.eaten = 0, 0, nil, {}
	end
	local function beast(st: any): boolean
		return st.form or os.clock() < st.beastUntil
	end
	local function eat(st: any, n: number)
		st.fed = math.clamp(st.fed + n, 0, 100)
	end
	function K.ender(st: any, m: any, amount: number, _how: string)
		local mp = H.monsterPos(m)
		if st.fed < 90 or not mp then
			return
		end
		st.fed = 20
		T.say(st, "pounce", { at = T.v3t(mp), radius = 9 })
		T.later(st, 0.12, function()
			for _, x in H.monstersIn(mp, 9) do
				T.hurt(st, x, amount * 0.7)
			end
		end)
		local _, h = T.body(st)
		if h then
			h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * 0.04)
		end
	end
	function K.blow(st: any, m: any, amount: number, basic: boolean)
		if st.within then
			return
		end
		local twice = st.prey and st.prey.m == m and os.clock() < st.prey.untilT
		eat(st, (if basic then EACH else SKILL) * (if twice then 2 else 1))
		if m.hum.Health <= 0 and st.tier >= 2 and not st.eaten[m] then
			st.eaten[m] = true
			eat(st, 100)
		end
		if basic and beast(st) then
			local mp = H.monsterPos(m)
			st.within = true
			T.hurt(st, m, amount * 0.35)
			st.within = false
			if mp then
				T.say(st, "claw", { at = T.v3t(mp) })
			end
		end
	end
	function K.struck(st: any, _m: any, amount: number): number
		return if os.clock() < (st.deafUntil or 0) then amount * 0.6 else amount
	end
	function K.step(st: any, now: number)
		local _, h = T.body(st)
		local b = beast(st)
		st.fed = math.max(0, st.fed - EMPTIES * (if b then 2.4 else 1))
		if b and st.fed <= 0 and h then
			h.Health -= math.min(h.MaxHealth * 0.008, math.max(0, h.Health - h.MaxHealth * FLOOR))
			st.starving = now
		end
		if st.shape ~= b then
			st.shape = b
			T.say(st, "shape", { on = b })
		end
		if next(st.eaten) and now > (st.eatenT or 0) then
			st.eatenT = now + 20
			st.eaten = {}
		end
	end
	function K.form(st: any, on: boolean)
		if on then
			st.fed = 100
		end
	end
	function K.hud(st: any): any
		return { n = math.floor(st.fed / 5 + 0.5) * 5, max = 100, hot = st.fed >= 90, word = if st.starving and os.clock() - st.starving < 0.5 then "STARVING" elseif st.fed >= 90 then "POUNCE" elseif beast(st) then "THE BEAST" else nil }
	end
	function K.clear(st: any)
		st.fed, st.prey, st.beastUntil = 0, nil, 0
	end

	function K.moves.claw(c: any, ab: any, _st: any)
		local t = 0
		for i = 1, ab.count do
			c.after(t, function()
				local pos, look = c.root.Position, T.toward(c, ab.range)
				c.all(T.ahead(pos, look, ab.range, 0.15), 1.05 / ab.count, pos, i < ab.count)
				c.say("claw", { at = pos, dir = look, radius = ab.range, k = i })
			end)
			t += 0.2 - i * 0.025
		end
	end
	function K.moves.pounce(c: any, ab: any, st: any)
		local hops = 0
		local function hop()
			hops += 1
			local m = T.pick(c, ab.range) or T.nearest(c.root.Position, ab.range, nil)
			local mp = m and H.monsterPos(m)
			local pos = c.root.Position
			local dir = if mp then H.flat(mp - pos) else c.look
			local want = if mp then math.max(0, (mp - pos).Magnitude - 4) else 20
			local dest = pos + dir * H.clearDistance(pos, dir, want)
			c.ch:PivotTo(CFrame.lookAt(dest, dest + dir))
			T.safe(c, 0.35)
			c.say("leap", { at = pos, to = dest, dir = dir, radius = ab.radius })
			c.after(0.16, function()
				c.all(H.monstersIn(dest + dir * 3, ab.radius), if hops == 1 then 1.05 else 0.6, dest, hops > 1)
				c.say("land", { at = dest + dir * 3, radius = ab.radius })
				if m and m.hum.Health <= 0 and hops < 3 then
					eat(st, 30)
					c.after(0.18, hop)
				end
			end)
		end
		hop()
	end
	function K.moves.prey(c: any, ab: any, st: any)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		c.say("prey", { at = at, left = ab.duration })
		if not m then
			return
		end
		st.prey = { m = m, untilT = os.clock() + ab.duration }
		c.hit(m, 0.45, at)
		local more = 0
		c.onBlow(ab.duration, function(x: any, amount: number)
			if x == m and more < 0.7 then
				local add = math.min(0.7 - more, amount * 0.4 / math.max(1, c.dmg))
				more += add
				st.within = true
				c.hit(m, add, nil, true)
				st.within = false
			end
			return true
		end)
	end
	function K.moves.roar(c: any, ab: any, st: any)
		local at = c.root.Position
		local hungry = 1 - st.fed / 100
		local r = ab.radius * (0.8 + 0.4 * hungry)
		st.deafUntil = os.clock() + 4
		c.all(H.monstersIn(at, r), 0.75 + 0.3 * hungry, at)
		c.say("roar", { at = at, radius = r })
	end
	function K.moves.beast(c: any, ab: any, st: any)
		st.beastUntil = os.clock() + ab.duration
		eat(st, 50)
		c.say("beast", { at = c.root.Position, left = ab.duration })
		c.all(H.monstersIn(c.root.Position, ab.radius), 0.5, c.root.Position)
		H.addBuff(c.player, { speed = 1.25 }, ab.duration)
		c.run(ab.duration, 0.5, function()
			if st.fed <= 0 and st.starving and os.clock() - st.starving > 2 then
				return false
			end
			c.all(H.monstersIn(c.root.Position, 6), 0.5 / (ab.duration * 2), nil, true)
			return true
		end, function()
			st.beastUntil = 0
		end)
	end
	function K.crown.rampage(c: any, ab: any, st: any)
		local at = c.root.Position
		T.safe(c, ab.duration)
		st.beastUntil = os.clock() + ab.duration + 6
		c.say("loose", { at = at, radius = ab.radius, left = ab.duration })
		local rounds = 7
		local n = 0
		c.run(ab.duration, ab.duration / rounds - 0.02, function()
			n += 1
			if n > rounds then
				return false
			end
			local list = H.monstersIn(at, ab.radius)
			c.all(list, 0.9 / rounds, at, true)
			c.say("run", { at = at, radius = ab.radius, targets = T.spots(list, 8), k = n })
			return true
		end, function()
			c.all(H.monstersIn(at, ab.radius), 0.2, at)
			c.say("stop", { at = c.root.Position, radius = ab.radius })
			st.fed = 100
		end)
	end
	return K
end
