--[[
	PLAYS OF LIGHT, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysHoly says what each is. Installed by
	server/HunterLive/PlaysMagic4, with what that one and the others made for all of them (M).

		lantern  stand: three flames to fetch, or all of them at once
		         road:  five behind them as they run, one for whoever walks through
		sun      noon:  it hangs over their aim, and foes under it heat up
		         dawn:  over the whole field, and noon to hit
		         hymn:  it grows while they don't strike
		grace    nobody under the wings can be brought down
		rebirth  a seed they wait in, and what comes out of it
		orchard  seven fruit that ripen, for whoever is there first
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, P, flat, small = T.H, T.P, T.flat, T.small
	local V = Vector3.new
	local level, friends, mend, cover, self, need, well = M.level, M.friends, M.mend, M.cover, M.self, M.need, M.well
	local quiet, aimNow, rootsOf, shove, aimed, mendAll, raise = M.quiet, M.aimNow, M.rootsOf, M.shove, M.aimed, M.mendAll, M.raise

	-- ══ lantern ══════════════════════════════════════════════════════════════
	local LANTERN: { [string]: (any, any) -> () } = {}
	function R.lantern(c, ab, form)
		LANTERN[form](c, ab)
	end
	function LANTERN.stand(c: any, ab: any)
		local at, r = c.smartAim(ab.range, ab.radius), ab.radius
		local left, over, burns = ab.count, false, 0
		local ticks = math.floor(ab.duration / 0.5)
		local again: { [any]: number } = {}
		c.say("stand", { at = at, radius = r, left = ab.duration, of = ab.count })
		local function burst(share: number)
			over = true
			c.stopWaiting()
			local list = H.monstersIn(at, r * 1.3)
			quiet(c, c.all, list, share, at)
			for _, m in list do
				shove(m, at, 44)
			end
			local got = mendAll(c, at, r * 1.3, 0.12 + 0.16 * left)
			c.say("burst", { at = at, radius = r * 1.3, k = left + 1, targets = T.spotsOf(list), healed = rootsOf(got) })
		end
		-- (a flame of it on their weapon: three blows)
		c.onBlow(ab.duration + 4, function(m: any, _amount: number)
			if burns > 0 and not c.mine then
				burns -= 1
				quiet(c, c.hit, m, 0.09, nil, true)
				c.say("sear", { at = H.monsterPos(m) or at, k = burns })
			end
			return not over or burns > 0
		end)
		c.show({ pips = left, of = ab.count })
		local t = 0
		c.run(ab.duration, 0.25, function()
			if over then
				return false
			end
			t += 0.25
			if t % 0.5 < 0.2 then
				c.all(H.monstersIn(at, r), 0.62 / ticks, at, true)
			end
			for _, f in friends(c, at, 5, true) do
				local key = f.key or f.root
				-- (one each, and somebody who fights beside them only when they need it)
				if left > 0 and t > 0.4 and (again[key] or 0) <= t and (f.p or need(f) > 0.05) then
					again[key] = t + 2.4
					left -= 1
					mend(c, f, ab.heal * 0.42)
					if f.me then
						burns = 3
					end
					c.say("take", { at = at, to = f.root.Position, k = left, healed = { T.v3t(f.root.Position) } })
					c.show({ pips = left, of = ab.count })
				end
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				burst(0.2 + 0.08 * left)
			end
			c.say("gone", { at = at })
		end)
		c.again(ab.duration - 0.2, "ALL OF IT", function()
			burst(0.32 + 0.1 * left)
			return false
		end)
	end

	function LANTERN.road(c: any, ab: any)
		local a = c.root.Position
		local _, dir = P.stepOf(c)
		local face = T.facing(c)
		local len = math.max(6, H.clearDistance(a, dir, ab.range))
		local list: { any } = {}
		for i = 1, ab.count do
			table.insert(list, { at = a + dir * (len * (i - 0.5) / ab.count), k = i, on = true })
		end
		T.go(c, a + dir * len, face)
		c.say("run", { at = a, to = a + dir * len, dir = dir, left = ab.duration + 0.5, of = ab.count, time = 0.28 })
		-- (the first one's light is their own; who stood in the way has felt them run past)
		mend(c, self(c), ab.heal * 0.25)
		for _, m in H.along(a, dir, len, 3.5) do
			c.hit(m, 0.25, a)
			shove(m, a, 24)
		end
		local met: { [any]: number } = {}
		local over = false
		local function light(x: any, share: number, r: number, who: any?)
			x.on = false
			local foes = H.monstersIn(x.at, r)
			for _, m in foes do
				-- (a foe takes five at the most, however they stand)
				met[m] = (met[m] or 0) + 1
				c.hit(m, share * (if met[m] == 1 then 1.6 elseif met[m] <= 3 then 1 else 0.4), x.at, met[m] > 1)
				shove(m, x.at, 20)
			end
			local got = if who then { who } else friends(c, x.at, r + 1, true)
			for _, f in got do
				mend(c, f, ab.heal * (if who then 0.3 else 0.22))
			end
			c.say("light", { at = x.at, radius = r, k = x.k, targets = T.spotsOf(foes), healed = rootsOf(got) })
		end
		local t = 0
		c.run(ab.duration, 0.1, function()
			t += 0.1
			local any = false
			for _, x in list do
				if x.on and not over then
					any = true
					-- (whoever walks through it: one of theirs, or a foe; it has to stand a moment first)
					if t > 0.55 then
						for _, f in friends(c, x.at, 3.4, true) do
							if (f.p or need(f) > 0.03) and (not f.me or t > 0.9) then
								light(x, 0.2, ab.radius, f)
								break
							end
						end
					end
					if x.on and t > 1.2 and #H.monstersIn(x.at, 2.2) > 0 then
						light(x, 0.2, ab.radius)
					end
				end
			end
			return any and not over
		end, function()
			c.stopWaiting()
			c.say("gone", { at = a })
		end)
		c.again(ab.duration - 0.2, "ALL TOGETHER", function()
			over = true
			for i, x in list do
				if x.on then
					c.after(0.07 * i, function()
						light(x, 0.24, ab.radius * 1.35)
					end)
				end
			end
			return false
		end)
	end

	-- ══ sun ══════════════════════════════════════════════════════════════════
	local SUN: { [string]: (any, any) -> () } = {}
	function R.sun(c, ab, form)
		SUN[form](c, ab)
	end
	function SUN.noon(c: any, ab: any)
		local r = ab.radius
		local at = c.smartAim(ab.range, r)
		local heat: { [any]: number } = {}
		local over, most, t = false, 0, 0
		c.msg.steer = ab.duration
		c.say("hang", { at = at, radius = r, left = ab.duration + 0.6 })
		local function fall(k: number)
			over = true
			c.stopWaiting()
			c.say("fall", { at = at, radius = r * 1.3, time = 0.3 })
			c.after(0.3, function()
				local list = H.monstersIn(at, r * 1.3)
				for _, m in list do
					c.hit(m, (0.18 + 0.03 * math.min(8, heat[m] or 0)) * k, at)
					shove(m, at, 40)
				end
				c.say("flare", { at = at, radius = r * 1.3, k = most, targets = T.spotsOf(list) })
			end)
		end
		c.run(ab.duration, 0.1, function(_left: number, e: any)
			if over then
				return false
			end
			t += 0.1
			e.k = (e.k or 0) + 1
			local want = aimNow(c, ab.range)
			local off = V(want.X - at.X, 0, want.Z - at.Z)
			local far = off.Magnitude
			if far > 0.6 then
				at += off / far * math.min(far, ab.speed * 0.1)
			end
			if e.k % 5 == 0 then
				local list, hot = H.monstersIn(at, r), {}
				most = 0
				for _, m in list do
					heat[m] = math.min(8, (heat[m] or 0) + 1)
					most = math.max(most, heat[m])
					c.hit(m, 0.018 + 0.009 * heat[m], at, true)
					if heat[m] == 5 then
						M.open(m, 1.12, 4) -- (so hot that everything goes deeper)
					end
					table.insert(hot, m)
				end
				c.say("beat", { at = at, radius = r, k = most, targets = T.spotsOf(hot) })
				c.show({ fill = most / 8 })
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				fall(0.7)
			end
		end)
		c.again(ab.duration - 0.2, "FALL", function()
			fall(1)
			return false
		end, 1.2)
	end

	local NOON = 2.6 -- when it stands highest
	function SUN.dawn(c: any, ab: any)
		local pos, look = c.root.Position, c.look
		local r = ab.radius
		local mid = pos + look * math.min(26, r * 0.4)
		local t, noon, over = 0, 0, false
		local met: { [any]: boolean } = {}
		c.say("rise", { at = mid, dir = look, radius = r, left = ab.duration + 1, time = NOON })
		local function high(k: number)
			if noon > 0 then
				return
			end
			noon = k
			c.stopWaiting()
			local list = H.monstersIn(mid, r)
			for i, m in list do
				c.hit(m, (if k == 2 then 0.62 else 0.42), mid, i > 6)
				if small(m) then
					H.stun(m, 1)
				end
			end
			local got = mendAll(c, pos, r, if k == 2 then 0.55 else 0.35)
			raise(c, ab, pos, r)
			c.say("noon", { at = mid, dir = look, radius = r, k = k, left = ab.duration - t, targets = T.spotsOf(list), healed = rootsOf(got) })
		end
		-- (first light: it runs over the field from where the sun comes up, and on past them)
		c.run(ab.duration, 0.1, function(_left: number, e: any)
			t += 0.1
			e.k = (e.k or 0) + 1
			if t > 0.4 and t < 1.6 then
				local front = 2 * r * (t - 0.4) / 1.2
				for _, m in H.monstersIn(mid, r) do
					local mp = H.monsterPos(m)
					if mp and not met[m] and r - (mp - mid):Dot(look) <= front then
						met[m] = true
						c.hit(m, 0.26, mid + look * r, true)
					end
				end
			elseif t >= NOON + 0.3 and noon == 0 then
				high(1)
			end
			if t >= 0.9 and not over then
				over = true
				mendAll(c, pos, r, 0.3)
			end
			if e.k % 10 == 0 and noon > 0 then
				local list = H.monstersIn(mid, r)
				c.all(list, 0.05, mid, true)
				local got = mendAll(c, pos, r, 0.07)
				c.say("warm", { at = mid, radius = r, targets = T.spotsOf(list), healed = rootsOf(got) })
			end
			return true
		end, function()
			c.say("gone", { at = mid })
		end)
		c.again(NOON + 0.25, "NOON", function()
			if t < NOON - 0.55 then
				c.say("early", { at = mid })
				return t < 1 -- (once too soon is forgiven, and then it comes by itself)
			end
			high(2)
			return false
		end)
	end

	function SUN.hymn(c: any, ab: any)
		local r = ab.radius
		local t, over = 0, false
		c.say("sing", { at = c.root.Position, radius = r, left = ab.duration + 0.5 })
		local function send(m: any?, k: number)
			over = true
			c.stopWaiting()
			local from = c.root.Position + V(0, 9, 0)
			local mp = m and H.monsterPos(m) or aimed(c, nil, ab.range)
			c.say("send", { at = from, to = mp, time = 0.35, k = k })
			c.after(0.35, function()
				local at = m and H.monsterPos(m) or mp
				local list = H.monstersIn(at, 9)
				quiet(c, c.all, list, 0.24 + 0.075 * k, at)
				local got = friends(c, c.root.Position, r, true)
				for _, f in got do
					mend(c, f, ab.heal * (0.1 + 0.03 * k))
				end
				c.say("hit", { at = at, radius = 9, k = k, targets = T.spotsOf(list), healed = rootsOf(got) })
				c.after(0.6, function()
					c.say("gone", { at = at })
				end)
			end)
		end
		c.onBlow(ab.duration, function(m: any)
			if not c.mine and not over and t > 0.6 then
				send(m, math.floor(t))
			end
			return not over
		end)
		c.run(ab.duration, 0.5, function(_left: number, e: any)
			if over then
				return false
			end
			t += 0.5
			e.k = (e.k or 0) + 1
			if e.k % 2 == 0 then
				local got = friends(c, c.root.Position, r, true)
				for _, f in got do
					mend(c, f, ab.heal * 0.12)
				end
				c.say("mend", { at = c.root.Position, k = math.floor(t), healed = rootsOf(got) })
			end
			c.show({ fill = t / ab.duration })
			return true
		end, function(ok: boolean)
			if ok and not over then
				send(T.nearest(c.root.Position, ab.range), 8)
			end
		end)
		c.again(ab.duration - 0.2, "SEND IT", function(aim)
			if t < 0.6 then
				return true
			end
			send(T.picked(c, aim, ab.range) or T.nearest(c.root.Position, ab.range), math.floor(t))
			return false
		end, 1.05)
	end

	-- ══ grace: nobody under them can be brought down ═════════════════════════
	function R.grace(c, ab, form)
		local pos, r = c.root.Position, ab.radius
		local over, saved = false, 0
		raise(c, ab, pos, r)
		local list = friends(c, pos, r, true)
		c.say("open", { at = pos, dir = c.look, radius = r, left = ab.duration, healed = rootsOf(list) })
		c.after(0.45, function()
			local got = mendAll(c, c.root.Position, r, 0.5)
			local near = H.monstersIn(c.root.Position, r * 0.6)
			c.all(near, 0.3, c.root.Position)
			for _, m in near do
				shove(m, c.root.Position, 50)
			end
			c.say("shine", { at = c.root.Position, radius = r, targets = T.spotsOf(near), healed = rootsOf(got) })
		end)
		-- (a blow that would have been the last: a feather takes the rest of it)
		local again: { [any]: number } = {}
		for _, f in list do
			if f.p then
				c.onStruck(ab.duration, function(_m: any, amount: number): number
					local floor = f.hum.MaxHealth * 0.15
					if over or f.hum.Health - amount >= floor or not well(f) then
						return amount
					end
					local now = os.clock()
					if (again[f.root] or 0) <= now then
						again[f.root] = now + 0.8
						saved += 1
						if saved <= 4 then
							mend(c, f, ab.heal * 0.08)
						end
						c.say("feather", { at = f.root.Position, k = saved })
					end
					return math.clamp(f.hum.Health - floor, 0, amount)
				end, f.p.player)
			end
		end
		local function beat(k: number)
			over = true
			c.stopWaiting()
			local at = c.root.Position
			local foes = H.monstersIn(at, r)
			c.all(foes, 0.42 * k, at)
			for _, m in foes do
				if small(m) and m.hum.Health > 0 then
					H.push(m, at, { knock = 95, launch = true })
				else
					H.slow(m, 0.4, 2)
				end
			end
			local got = mendAll(c, at, r, 0.4 * k)
			c.say("beat", { at = at, dir = T.facing(c), radius = r, k = k, targets = T.spotsOf(foes), healed = rootsOf(got) })
			c.after(1.2, function()
				c.say("gone", { at = at })
			end)
		end
		c.run(ab.duration, 0.5, function()
			if over then
				return false
			end
			for _, f in friends(c, c.root.Position, r, false) do
				if f.n then
					cover(f, if need(f) > 0.7 then 0.35 else 0.7, 0.7)
				end
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				beat(0.8)
			end
		end)
		c.again(ab.duration - 0.2, "BEAT", function()
			beat(1)
			return false
		end)
	end

	-- ══ rebirth: wait in the seed, then rise ═════════════════════════════════
	function R.rebirth(c, ab, form)
		local pos, r = c.root.Position, ab.radius
		local t, fed, over = 0, 0, false
		if H.steady then
			H.steady({ player = c.player })
		end
		c.say("fold", { at = pos, dir = c.look, radius = r, left = ab.duration + 0.3 })
		c.onStruck(ab.duration, function(_m: any, amount: number): number
			if over then
				return amount
			end
			fed = math.min(4, fed + 1)
			c.say("fed", { at = c.root.Position, k = fed })
			return amount * 0.1
		end)
		local function rise()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local k = math.min(1, t / 3 + 0.06 * fed)
			local at = c.root.Position
			raise(c, ab, at, r)
			local foes = H.monstersIn(at, r)
			c.all(foes, 0.4 + 0.5 * k, at)
			for _, m in foes do
				shove(m, at, 70)
			end
			local got = mendAll(c, at, r, 0.35 + 0.6 * k)
			for _, f in got do
				if f.p then
					H.addBuff(f.p.player, { speed = 1.2 }, 6)
				end
			end
			c.say("rise", { at = at, dir = T.facing(c), radius = r, k = 1 + math.floor(k * 3), left = 3.5, targets = T.spotsOf(foes), healed = rootsOf(got) })
			-- (what falls from the wings goes on for a while)
			c.run(3, 1, function()
				local list = mendAll(c, c.root.Position, r, 0.08)
				c.say("drift", { at = c.root.Position, radius = r, healed = rootsOf(list) })
				return true
			end, function()
				c.say("gone", { at = c.root.Position })
			end)
		end
		c.run(ab.duration, 0.25, function(_left: number, e: any)
			if over then
				return false
			end
			t += 0.25
			e.k = (e.k or 0) + 1
			if e.k % 4 == 0 then
				local at = c.root.Position
				local foes = H.monstersIn(at, r * 0.5)
				c.all(foes, 0.05, at, true)
				c.say("pulse", { at = at, radius = r * 0.5, k = e.k // 4, targets = T.spotsOf(foes) })
			end
			c.show({ fill = math.min(1, t / 3) })
			return true
		end, function(ok: boolean)
			if ok then
				rise()
			end
		end)
		c.again(ab.duration - 0.1, "RISE", function()
			if t < 0.45 then
				return true
			end
			rise()
			return false
		end)
	end

	-- ══ orchard: for whoever is there first ══════════════════════════════════
	function R.orchard(c, ab, form)
		local pos, r = c.root.Position, ab.radius
		local trees: { any } = {}
		for i = 1, ab.count do
			local far = if i <= 3 then 0.27 else 0.64
			local a = if i <= 3 then i / 3 * 2 * math.pi + 0.5 else (i - 3) / (ab.count - 3) * 2 * math.pi
			table.insert(trees, { at = pos + V(math.cos(a), 0, math.sin(a)) * r * far, ripe = 0.9 + 0.3 * i })
		end
		local near = H.monstersIn(pos, r)
		c.all(near, 0.22, pos)
		for _, m in near do
			shove(m, pos, 40)
		end
		local spots_ = {}
		for _, x in trees do
			table.insert(spots_, T.v3t(x.at))
		end
		c.say("grow", { at = pos, dir = c.look, radius = r, left = ab.duration + 0.5, targets = spots_ })
		local t, eaten = 0, 0
		local again: { [any]: number } = {}
		local function pick(i: number, f: any, share: number)
			trees[i].ripe = t + 2.6
			eaten += 1
			mend(c, f, ab.heal * share)
			c.say("eat", { at = trees[i].at, to = f.root.Position, k = i, healed = { T.v3t(f.root.Position) } })
		end
		c.run(ab.duration, 0.25, function(_left: number, e: any)
			t += 0.25
			e.k = (e.k or 0) + 1
			local all = friends(c, pos, r + 3, true)
			if e.k % 2 == 0 then
				for _, f in all do
					cover(f, ab.guard, 0.7)
				end
			end
			for i, x in trees do
				if x.ripe > 0 and t >= x.ripe and not x.gold then
					x.gold = true
					c.say("ripe", { at = x.at, k = i })
				end
				if t >= x.ripe then
					for _, f in all do
						-- (you walk to it; who fights beside you takes one when they need it)
						local d = level(f.root.Position, x.at)
						if (again[f.root] or 0) <= t and (d < 5 or (f.n and need(f) > 0.2 and d < r)) and (f.p or need(f) > 0.05) then
							again[f.root] = t + 1.2
							x.gold = false
							pick(i, f, 0.2)
							break
						end
					end
				end
			end
			if e.k % 4 == 0 then
				-- (roots of the trees hold whoever has no business here)
				local list = H.monstersIn(pos, r)
				c.all(list, 0.045, pos, true)
				for _, m in list do
					H.slow(m, 0.7, 1.2)
				end
			end
			return true
		end, function()
			c.say("gone", { at = pos })
		end)
		local shakes = 0
		c.again(ab.duration - 0.3, "SHAKE", function()
			if t < 1 then
				return true
			end
			shakes += 1
			local hurt = friends(c, pos, r + 3, true)
			table.sort(hurt, function(a, b)
				return need(a) > need(b)
			end)
			local foes = H.monstersIn(pos, r)
			local n = 0
			for i, x in trees do
				if t >= x.ripe then
					x.gold = false
					x.ripe = t + 2.6
					n += 1
					local f = hurt[(n - 1) % math.max(1, #hurt) + 1]
					local m = foes[(n - 1) % math.max(1, #foes) + 1]
					if f and need(f) > 0.05 and (n % 2 == 1 or not m) then
						mend(c, f, ab.heal * 0.2)
						c.say("eat", { at = x.at, to = f.root.Position, k = i, healed = { T.v3t(f.root.Position) } })
					elseif m then
						local mp = H.monsterPos(m) or x.at
						c.say("drop", { at = x.at, to = mp, k = i, time = 0.4 })
						c.after(0.4, function()
							if m.hum.Health > 0 and not m.removed then
								c.hit(m, 0.2, x.at)
								shove(m, x.at, 30)
							end
						end)
					end
				end
			end
			c.say("shake", { at = pos, radius = r, k = n })
			return shakes < 3
		end)
	end
end
