--[[
	PLAYS EVERY HUNTER CAN LEARN, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysCraft says what each is.
	Installed by server/HunterLive/PlaysMagic4, with what that one and the others made for all of them (M).

		heels  nick: gone as a blow comes; far: run first, then strike
		poise  skin: MP pays; dare: at low Health; calm: stand still
		dome   bubble: for a friend, or round a foe
		pace   forge: three strokes and one; walk: don't stop
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, flat, small = T.H, T.flat, T.small
	local level, friends, mend, cover, self, need = M.level, M.friends, M.mend, M.cover, M.self, M.need
	local quiet, rootsOf, shove, aimed, mendAll = M.quiet, M.rootsOf, M.shove, M.aimed, M.mendAll

	local function manaOf(c: any): any
		return H.mana and H.mana(c.player)
	end

	-- ══ heels ════════════════════════════════════════════════════════════════
	local HEELS: { [string]: (any, any) -> () } = {}
	function R.heels(c, ab, form)
		HEELS[form](c, ab)
	end
	function HEELS.nick(c: any, ab: any)
		local from = c.root.Position
		local aim = aimed(c, c.aim, ab.range)
		local dir = if level(aim, from) > 2 then flat(aim - from) else c.look
		local len = math.max(4, H.clearDistance(from, dir, math.clamp(level(aim, from), 8, ab.range)))
		T.go(c, from + dir * len, dir)
		local at = c.root.Position
		local list = H.monstersIn(at, ab.radius)
		c.all(list, 0.34, at)
		c.say("blink", { at = from, to = at, dir = dir, radius = ab.radius, k = 1, targets = T.spotsOf(list) })
		local nicked, struck = false, false
		-- (a blow that was on its way: nobody is there)
		c.onStruck(0.55, function(m: any, amount: number): number
			if nicked then
				return 0
			end
			nicked = true
			local mana = manaOf(c)
			if mana then
				mana.cur = math.min(mana.max, mana.cur + mana.max * 0.12)
				H.showMana(c.player)
			end
			c.say("air", { at = c.root.Position, to = m and H.monsterPos(m) or from })
			c.show({ word = "TWICE" })
			return 0
		end)
		c.onBlow(4, function(m: any)
			if c.mine or struck then
				return not struck
			end
			struck = true
			local mp = H.monsterPos(m) or at
			quiet(c, c.hit, m, if nicked then 0.5 else 0.22, mp)
			c.say("twice", { at = mp, dir = T.facing(c), k = if nicked then 2 else 1 })
			return false
		end)
		c.again(ab.duration, "BACK", function()
			local here = c.root.Position
			local back = if level(from, here) > 2 then flat(from - here) else -dir
			T.go(c, here + back * H.clearDistance(here, back, math.min(level(from, here), ab.range * 1.4)), -back)
			local to = c.root.Position
			local near = H.monstersIn(to, ab.radius)
			quiet(c, c.all, near, 0.3, to)
			c.say("blink", { at = here, to = to, dir = back, radius = ab.radius, k = 2, targets = T.spotsOf(near) })
			return false
		end)
	end
	function HEELS.far(c: any, ab: any)
		local pos = c.root.Position
		local was, run, wind, over = pos, 0, 0, false
		H.addBuff(c.player, { speed = 1.45 }, ab.duration)
		local near = H.monstersIn(pos, ab.radius)
		c.all(near, 0.2, pos)
		for _, m in near do
			shove(m, pos, 30)
		end
		c.say("off", { at = pos, dir = c.look, left = ab.duration, radius = ab.radius, targets = T.spotsOf(near) })
		local function gust(k: number)
			wind = math.min(ab.count, wind + k)
			c.say("wind", { at = c.root.Position, k = wind })
			c.show({ pips = wind, of = ab.count })
		end
		c.onBlow(ab.duration + 1.5, function(m: any)
			if wind > 0 and not c.mine then
				local k = wind
				wind = 0
				local mp = H.monsterPos(m) or c.root.Position
				local list = H.monstersIn(mp, 4)
				quiet(c, c.all, list, 0.06 + 0.13 * k, c.root.Position)
				for _, o in list do
					shove(o, c.root.Position, 20 + 14 * k)
				end
				c.say("gust", { at = mp, dir = T.facing(c), k = k, targets = T.spotsOf(list) })
				c.show({ pips = 0, of = ab.count })
			end
			return not over or wind > 0
		end)
		c.show({ pips = 0, of = ab.count })
		c.run(ab.duration, 0.1, function()
			local at = c.root.Position
			run += math.min(5, level(at, was))
			was = at
			if run >= 14 and wind < ab.count then
				run = 0
				gust(1)
			end
			return true
		end, function()
			over = true
			c.stopWaiting()
			c.say("gone", { at = c.root.Position })
		end)
		c.again(ab.duration - 0.2, "BURST", function(aim)
			local a, dir = c.root.Position, T.toward(c, aim)
			local len = H.clearDistance(a, dir, T.P.through(a, dir, ab.range, ab.width))
			local list = H.along(a, dir, len + 2, ab.width)
			T.go(c, a + dir * len, dir)
			quiet(c, c.all, list, 0.32, a)
			for _, m in list do
				shove(m, a, 40)
			end
			was = c.root.Position
			c.say("burst", { at = a, to = c.root.Position, dir = dir, width = ab.width, targets = T.spotsOf(list) })
			gust(2)
			return false
		end)
	end

	-- ══ poise ════════════════════════════════════════════════════════════════
	local wrap = R.poise
	local POISE: { [string]: (any, any) -> () } = {}
	function R.poise(c, ab, form)
		if POISE[form] then
			POISE[form](c, ab)
		else
			wrap(c, ab, form)
		end
	end
	-- what they took against themselves goes off all round
	local function off(c: any, r: number, share: number, knock: number): { any }
		local at = c.root.Position
		local list = H.monstersIn(at, r)
		quiet(c, c.all, list, share, at)
		for _, m in list do
			shove(m, at, knock)
		end
		return list
	end
	function POISE.skin(c: any, ab: any)
		local held, over = 0, false
		c.say("skin", { at = c.root.Position, left = ab.duration + 0.4 })
		c.all(H.monstersIn(c.root.Position, 6), 0.15, c.root.Position)
		local function burst(k: number)
			over = true
			c.stopWaiting()
			local list = off(c, ab.radius, (0.38 + 0.15 * held) * k, 40 + 10 * held)
			c.say("shed", { at = c.root.Position, radius = ab.radius, k = held, targets = T.spotsOf(list) })
			c.after(0.6, function()
				c.say("gone", { at = c.root.Position })
			end)
		end
		c.onStruck(ab.duration, function(m: any, amount: number): number
			local mana = manaOf(c)
			if over or not mana or amount <= 0 then
				return amount
			end
			-- (a blow for half your Health costs a quarter of your MP)
			local hum = self(c).hum
			local cost = mana.max * math.clamp(amount / math.max(1, hum.MaxHealth), 0, 1) * 0.5
			local paid = if cost > 0 then math.min(1, mana.cur / cost) else 1
			mana.cur = math.max(0, mana.cur - cost)
			H.showMana(c.player)
			held = math.min(ab.count, held + 1)
			c.show({ pips = held, of = ab.count })
			c.say("held", { at = c.root.Position, to = m and H.monsterPos(m) or c.root.Position + c.look * 4, k = held })
			if paid < 1 then
				burst(0.5) -- (nothing left to pay with: it tears)
			end
			return amount * (1 - 0.86 * paid)
		end)
		c.run(ab.duration, 0.5, function()
			return not over
		end, function(ok: boolean)
			if ok and not over then
				burst(0.7)
			end
		end)
		c.again(ab.duration - 0.2, "BURST", function()
			burst(1)
			return false
		end)
	end
	function POISE.dare(c: any, ab: any)
		local pos, over, readyAt = c.root.Position, false, 0
		local list = H.monstersIn(pos, ab.radius)
		for _, m in list do
			H.provoke(m, c.player, ab.duration)
		end
		c.all(list, 0.28, pos)
		c.say("dare", { at = pos, radius = ab.radius, left = ab.duration + 0.3, targets = T.spotsOf(list), k = need(self(c)) })
		local function roar(k: number)
			over = true
			c.stopWaiting()
			local hurt = need(self(c))
			local out = off(c, ab.radius, (0.34 + 0.5 * hurt) * k, 50 + 50 * hurt)
			for _, m in out do
				if hurt > 0.5 and small(m) then
					H.stun(m, 1)
				end
			end
			c.say("roar", { at = c.root.Position, radius = ab.radius, k = 1 + math.floor(hurt * 3), targets = T.spotsOf(out) })
			c.after(0.6, function()
				c.say("gone", { at = c.root.Position })
			end)
		end
		c.onStruck(ab.duration, function(m: any, amount: number): number
			if over then
				return amount
			end
			local hurt = need(self(c))
			if m and readyAt <= os.clock() then
				readyAt = os.clock() + 0.5
				local mp = H.monsterPos(m)
				c.after(0.08, function()
					quiet(c, c.hit, m, 0.07 + 0.16 * hurt, c.root.Position, true)
				end)
				c.say("answer", { at = c.root.Position, to = mp or pos + c.look * 4, k = 1 + math.floor(hurt * 3) })
			end
			return amount * math.clamp(ab.guard - 0.42 * hurt, 0.25, 1)
		end)
		c.run(ab.duration, 0.5, function()
			if over then
				return false
			end
			for _, m in H.monstersIn(c.root.Position, ab.radius) do
				H.provoke(m, c.player, 1.5)
			end
			c.say("heat", { at = c.root.Position, k = need(self(c)) })
			return true
		end, function(ok: boolean)
			if ok and not over then
				roar(0.65)
			end
		end)
		c.again(ab.duration - 0.2, "ROAR", function()
			roar(1)
			return false
		end)
	end
	function POISE.calm(c: any, ab: any)
		local layers, still, over = 1, 0, false
		local was = c.root.Position
		c.all(H.monstersIn(was, 6), 0.18, was)
		c.say("stand", { at = was, left = ab.duration + 0.5, of = ab.count, k = 1 })
		c.show({ pips = layers, of = ab.count })
		local function shed(k: number)
			over = true
			c.stopWaiting()
			local list = off(c, ab.radius + layers * 0.8, (0.24 + 0.13 * layers) * k, 30 + 12 * layers)
			c.say("shed", { at = c.root.Position, radius = ab.radius + layers * 0.8, k = layers, targets = T.spotsOf(list) })
			c.after(0.7, function()
				c.say("gone", { at = c.root.Position })
			end)
		end
		c.onStruck(ab.duration, function(m: any, amount: number): number
			if over or layers <= 0 or amount <= 0 then
				return amount
			end
			layers -= 1
			c.say("crack", { at = c.root.Position, to = m and H.monsterPos(m) or was, k = layers })
			c.show({ pips = layers, of = ab.count })
			return amount * 0.2
		end)
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			local at = c.root.Position
			still = if level(at, was) > 0.3 then 0 else still + 0.1
			was = at
			if still >= 0.6 and layers < ab.count then
				still = 0
				layers += 1
				c.say("layer", { at = at, k = layers })
				c.show({ pips = layers, of = ab.count })
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				shed(0.7)
			end
		end)
		c.again(ab.duration - 0.2, "THROW IT", function()
			shed(1)
			return false
		end)
	end

	-- ══ dome ═════════════════════════════════════════════════════════════════
	local keepout = R.dome
	function R.dome(c, ab, form)
		if form ~= "bubble" then
			keepout(c, ab, form)
			return
		end
		local thrown = 0
		-- a friend near where they aim, or a foe, whichever is nearer to it; nobody: themselves
		local function throw(aim: any)
			thrown += 1
			local k = thrown
			local to = aimed(c, aim, ab.range)
			local f, d = nil, 7
			if aim ~= nil then
				for _, o in friends(c, to, 7, false) do
					local far = level(o.root.Position, to)
					if far < d then
						f, d = o, far
					end
				end
			end
			local m = T.nearest(to, d)
			if not m then
				f = f or self(c)
			end
			local from = c.root.Position
			if m then
				local mp = H.monsterPos(m) or to
				local closed, blows = true, 0
				c.say("shut", { at = from, to = mp, k = k, left = 2.6, radius = 2.4 + (m.def.size or 1) * 1.4 })
				if small(m) then
					H.stun(m, 2.6)
				else
					H.slow(m, 0.35, 2.6)
					m.weakUntil, m.weakMult = os.clock() + 2.6, 0.7
				end
				local function pop(share: number)
					if closed then
						closed = false
						local at = m.hum.Health > 0 and H.monsterPos(m) or mp
						quiet(c, c.hit, m, share, at)
						for _, o in H.monstersIn(at, ab.radius) do
							if o ~= m then
								quiet(c, c.hit, o, share * 0.5, at)
								shove(o, at, 40)
							end
						end
						c.say("pop", { at = at, radius = ab.radius, k = k, targets = { T.v3t(at) } })
					end
				end
				-- (three blows on it and it bursts sooner, and harder)
				c.onBlow(2.6, function(o: any)
					if o == m and closed and not c.mine then
						blows += 1
						if blows >= 3 then
							pop(0.62)
						end
					end
					return closed
				end)
				c.after(2.6, function()
					pop(0.48)
				end)
			else
				local blows, on = 3, true
				c.say("round", { at = from, to = f.root.Position, k = k, left = ab.duration, radius = 4.2, healed = { T.v3t(f.root.Position) } })
				local function pop()
					if on then
						on = false
						local at = f.root.Position
						local list = H.monstersIn(at, ab.radius)
						quiet(c, c.all, list, 0.45, at)
						for _, o in list do
							shove(o, at, 50)
						end
						c.say("pop", { at = at, radius = ab.radius, k = k, targets = T.spotsOf(list) })
					end
				end
				if f.p then
					c.onStruck(ab.duration, function(_m: any, amount: number): number
						if not on or amount <= 0 then
							return amount
						end
						blows -= 1
						c.say("dent", { at = f.root.Position, k = k, of = blows })
						if blows <= 0 then
							pop()
						end
						return amount * 0.18
					end, f.p.player)
				else
					cover(f, 0.4, ab.duration)
				end
				c.after(ab.duration, pop)
			end
		end
		throw(c.aim)
		c.again(5, "ONE MORE", function(aim)
			throw(aim)
			return thrown < ab.count
		end)
		c.after(ab.duration + 0.8, function()
			c.say("gone", { at = c.root.Position })
		end)
	end

	-- ══ pace ═════════════════════════════════════════════════════════════════
	local old = R.pace
	local STROKE, EARLY, LATE = 0.9, 0.24, 0.2
	local PACE: { [string]: (any, any) -> () } = {}
	function R.pace(c, ab, form)
		if PACE[form] then
			PACE[form](c, ab)
		else
			old(c, ab, form)
		end
	end
	function PACE.forge(c: any, ab: any)
		local at = aimed(c, c.aim, ab.range)
		local on = T.nearest(at, 12)
		at = on and H.monsterPos(on) or at
		local r = ab.radius
		local k, good, spoiled, over = 1, 0, false, false
		local first = H.monstersIn(at, r)
		c.all(first, 0.1, at)
		for _, m in first do
			local mp = H.monsterPos(m)
			if small(m) and mp then
				H.stun(m, 1.2)
				T.put(m, mp + flat(at - mp) * math.max(0, level(mp, at) - 3) * 0.7) -- (onto the anvil)
			else
				H.slow(m, 0.4, 3)
			end
		end
		local LEAD = 0.5
		c.say("anvil", { at = at, dir = c.look, radius = r, left = LEAD + STROKE * 4 + 2, time = STROKE, k = 3 })
		local t0 = os.clock() + LEAD
		local function stroke(well: boolean)
			good += if well then 1 else 0
			local list = H.monstersIn(at, r)
			c.all(list, if well then 0.17 else 0.1, at)
			for _, m in list do
				if small(m) then
					H.stun(m, 1)
				end
			end
			c.say("stroke", { at = at, radius = r, k = k, of = if well then 2 else 1, targets = T.spotsOf(list) })
			c.show({ pips = good, of = 3 })
			k += 1
			spoiled = false
			if k > 3 then
				over = true
				c.stopWaiting()
				c.say("lift", { at = at, radius = r * 1.4, k = good, time = STROKE + 0.1 })
				c.after(STROKE + 0.1, function()
					local all = H.monstersIn(at, r * 1.4)
					for _, m in all do
						c.hit(m, 0.3 + 0.12 * good, at)
						if good >= 3 then
							M.open(m, 1.25, 5) -- (a perfect blow leaves nothing whole)
						end
						if small(m) and m.hum.Health > 0 then
							H.push(m, at, { launch = true })
						end
					end
					c.say("master", { at = at, radius = r * 1.4, k = good, targets = T.spotsOf(all) })
					c.after(1.6, function()
						c.say("gone", { at = at })
					end)
				end)
			end
		end
		c.show({ pips = 0, of = 3 })
		c.again(LEAD + STROKE * 3 + LATE, "HAMMER", function()
			local late = os.clock() - (t0 + k * STROKE)
			if late >= -EARLY and not spoiled then
				stroke(true)
			else
				spoiled = true -- (too soon: this stroke is only half a one)
			end
			return not over
		end)
		c.run(LEAD + STROKE * 3 + 0.5, 0.05, function()
			if not over and os.clock() > t0 + k * STROKE + (if spoiled then 0 else LATE) then
				stroke(false)
			end
			return not over
		end)
	end
	function PACE.walk(c: any, ab: any)
		local pos = c.root.Position
		local was, walked, idle, kept, over = pos, 0, 0, 0, false
		local near = H.monstersIn(pos, 7)
		c.all(near, 0.3, pos)
		for _, m in near do
			shove(m, pos, 24)
		end
		mend(c, self(c), ab.heal * 0.12)
		c.say("set", { at = pos, dir = c.look, left = ab.duration + 0.5, radius = ab.radius, targets = T.spotsOf(near) })
		c.show({ pips = 0, of = ab.count })
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			local at = c.root.Position
			local d = math.min(4, level(at, was))
			was = at
			if d > 0.12 then
				walked, idle = walked + d, 0
			else
				idle += 0.1
				if idle > 1.4 and kept > 0 then
					-- (they stood still: the count is lost, a little of it stays)
					kept, idle = math.floor(kept / 2), 0
					c.say("lose", { at = at, k = kept })
					c.show({ pips = kept, of = ab.count })
				end
			end
			if walked >= 9 then
				walked = 0
				kept = math.min(ab.count, kept + 1)
				local list = mendAll(c, at, ab.radius, 0.035 + 0.007 * kept)
				local foes = H.monstersIn(at, 6)
				c.all(foes, 0.08, at, true)
				c.say("step", { at = at, dir = T.facing(c), k = kept, healed = rootsOf(list), targets = T.spotsOf(foes) })
				c.show({ pips = kept, of = ab.count })
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				local list = mendAll(c, c.root.Position, ab.radius, 0.2 + 0.02 * kept)
				c.say("rest", { at = c.root.Position, radius = ab.radius, k = kept // 2, healed = rootsOf(list) })
			end
			c.say("gone", { at = c.root.Position })
		end)
		c.again(ab.duration - 0.2, "REST", function()
			over = true
			local at = c.root.Position
			local list = mendAll(c, at, ab.radius, 0.22 + 0.05 * kept)
			local foes = H.monstersIn(at, 8)
			c.all(foes, 0.25 + 0.05 * kept, at)
			for _, m in foes do
				shove(m, at, 36)
			end
			c.say("rest", { at = at, radius = ab.radius, k = kept, healed = rootsOf(list), targets = T.spotsOf(foes) })
			return false
		end)
	end
end
