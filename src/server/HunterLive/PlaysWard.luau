--[[
	PLAYS THAT STAND BEFORE OTHERS, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysWard says what each is.
	Installed by server/HunterLive/PlaysMagic4, with what that one and the others made for all of them (M).

		poise      front: a wall that turns with them, and runs
		street     rounds: friends and foes passed, and again a moment later
		signature  their last three skills once more, small, and then everything
		dome       rain, feathers, parasol: over a whole team
		chalice    dew: drops gather; cup: blows fill it
		mercy      flash: its next blow mends them
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, flat, small = T.H, T.flat, T.small
	local V = Vector3.new
	local level, friends, mend, cover, self, need = M.level, M.friends, M.mend, M.cover, M.self, M.need
	local quiet, rootsOf, shove, aimed, mendAll, raise = M.quiet, M.rootsOf, M.shove, M.aimed, M.mendAll, M.raise

	-- ══ poise: a wall in front ═══════════════════════════════════════════════
	local poise = R.poise
	function R.poise(c, ab, form)
		if form ~= "front" then
			poise(c, ab, form)
			return
		end
		local pos, w = c.root.Position, ab.width
		local over, taken = false, 0
		local called = H.monstersIn(pos, ab.radius)
		for _, m in called do
			H.provoke(m, c.player, ab.duration)
		end
		c.msg.steer = ab.duration
		c.say("front", { at = pos, dir = c.look, left = ab.duration + 0.5, width = w, targets = T.spotsOf(called) })
		local ticks = math.floor(ab.duration / 0.5)
		local function forward(k: number, aim: any?)
			over = true
			c.stopWaiting()
			local a = c.root.Position
			local dir = T.toward(c, aim)
			local len = math.max(6, H.clearDistance(a, dir, ab.range))
			c.say("march", { at = a + dir * 3, to = a + dir * len, dir = dir, width = w, time = 0.32 })
			local met, t = {}, 0
			c.run(0.36, 0.08, function()
				t += 0.08
				for _, m in H.along(a, dir, len * math.min(1, t / 0.32) + 2, w * 0.6) do
					if not met[m] then
						met[m] = true
						c.hit(m, (0.5 + 0.05 * math.min(4, taken)) * k, a)
						shove(m, a, 85)
					end
				end
				return true
			end, function()
				c.say("crash", { at = a + dir * len, dir = dir, width = w })
			end)
		end
		-- (what comes from the front comes through a wall)
		c.onStruck(ab.duration, function(m: any, amount: number): number
			local mp = m and H.monsterPos(m)
			local at = c.root.Position
			if over or (mp and level(mp, at) > 2 and flat(mp - at):Dot(T.facing(c)) < 0.2) then
				return amount
			end
			taken += 1
			c.say("clang", { at = at, to = mp or at + c.look * 4 })
			return amount * math.min(0.45, ab.guard)
		end)
		c.run(ab.duration, 0.5, function(_left: number, e: any)
			if over then
				return false
			end
			e.k = (e.k or 0) + 1
			local at, look = c.root.Position, T.facing(c)
			local list = {}
			for _, m in H.along(at, look, 7, w * 0.6) do
				table.insert(list, m)
				c.hit(m, 0.42 / ticks, at, true)
				shove(m, at, 36)
			end
			local safe = {}
			for _, f in friends(c, at - look * 6, 13, false) do
				if (f.root.Position - at):Dot(look) < 2 then
					cover(f, math.min(0.6, ab.guard), 0.8)
					table.insert(safe, f)
				end
			end
			if #list > 0 or e.k % 3 == 0 then
				c.say("hold", { at = at, dir = look, targets = T.spotsOf(list), healed = rootsOf(safe) })
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				forward(0.7, nil)
			end
		end)
		c.again(ab.duration - 0.2, "FORWARD", function(aim)
			forward(1, aim)
			return false
		end)
	end

	-- ══ street: a round to walk ══════════════════════════════════════════════
	local street = R.street
	function R.street(c, ab, form)
		if form ~= "rounds" then
			street(c, ab, form)
			return
		end
		local pos = c.root.Position
		local marks: { any } = {}
		local met: { [any]: number } = {}
		-- (round and round the same one: less each time)
		local AGAIN = { 1, 0.6, 0.4, 0.25 }
		local times: { [any]: number } = {}
		local function share(key: any): number
			times[key] = (times[key] or 0) + 1
			return AGAIN[math.min(times[key], #AGAIN)]
		end
		local t, over, was, walked = 0, false, pos, 0
		c.say("round", { at = pos, dir = c.look, left = ab.duration + 0.5, radius = ab.radius })
		mend(c, self(c), ab.heal * 0.15)
		-- the second time it reaches them
		local function glow(x: any, k: number)
			x.done = true
			k *= x.k
			if x.f then
				if M.well(x.f) then
					mend(c, x.f, ab.heal * 0.22 * k)
					mend(c, self(c), ab.heal * 0.08)
					c.say("glow", { at = x.f.root.Position, of = 1, healed = { T.v3t(x.f.root.Position) } })
				end
			elseif x.m.hum.Health > 0 and not x.m.removed then
				local mp = H.monsterPos(x.m) or pos
				c.hit(x.m, 0.22 * k, mp, true)
				H.slow(x.m, 0.6, 1.5)
				c.say("glow", { at = mp, of = 2, targets = { T.v3t(mp) } })
			end
		end
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			t += 0.1
			local at = c.root.Position
			walked += math.min(4, level(at, was))
			was = at
			for _, f in friends(c, at, ab.radius, false) do
				local key = f.key or f.root
				if (met[key] or 0) <= t then
					met[key] = t + 3.4
					local k = share(key)
					mend(c, f, ab.heal * 0.42 * k)
					table.insert(marks, { f = f, at = t + 1.8, k = k })
					c.say("pass", { at = at, to = f.root.Position, of = 1, healed = { T.v3t(f.root.Position) } })
				end
			end
			for _, m in H.monstersIn(at, ab.radius) do
				if (met[m] or 0) <= t then
					met[m] = t + 3.4
					local mp = H.monsterPos(m) or at
					local k = share(m)
					c.hit(m, 0.26 * k, at)
					table.insert(marks, { m = m, at = t + 1.8, k = k })
					c.say("pass", { at = at, to = mp, of = 2, targets = { T.v3t(mp) } })
				end
			end
			-- (nobody about: the round itself does them good)
			if walked >= 16 then
				walked = 0
				mend(c, self(c), ab.heal * 0.09)
				c.say("alone", { at = at, dir = T.facing(c) })
			end
			for _, x in marks do
				if not x.done and t >= x.at then
					glow(x, 1)
				end
			end
			return true
		end, function()
			c.stopWaiting()
			c.say("gone", { at = c.root.Position })
		end)
		c.again(ab.duration - 0.2, "ALL AT ONCE", function()
			over = true
			local at = c.root.Position
			local near = H.monstersIn(at, ab.radius * 1.4)
			c.all(near, 0.24, at)
			mend(c, self(c), ab.heal * 0.2)
			c.say("ring", { at = at, radius = ab.radius * 1.4, targets = T.spotsOf(near), healed = { T.v3t(at) } })
			for i, x in marks do
				if not x.done then
					c.after(0.06 * math.min(8, i), function()
						glow(x, 1.5)
					end)
				end
			end
			return false
		end)
	end

	-- ══ signature: their last three skills, and everything ═══════════════════
	function R.signature(c, ab, form)
		local r = ab.radius
		local pos, look = c.root.Position, c.look
		local over = false
		-- (what they did last: three of them at the most, none of them this one)
		local list: { any } = {}
		local l = T.last(c.player)
		for _ = 1, 4 do
			if not l then
				break
			end
			if l.c ~= c and l.ab.play ~= "signature" and os.clock() - l.t < 45 and #list < ab.count then
				table.insert(list, l)
			end
			l = l.was
		end
		local first = H.monstersIn(pos, r * 0.5)
		c.all(first, 0.12, pos)
		c.say("three", { at = pos, dir = look, radius = r, left = ab.duration + 0.6, k = #list, of = ab.count })
		-- (each: a shape of them that strikes. A skill of theirs strikes as that skill does, at a third)
		local stepped = 0
		local function step(i: number)
			stepped = i
			local at = c.root.Position
			local way = T.turn(T.facing(c), (i - 2) * 1.15)
			local from = at + way * 5
			local x = list[i]
			local m = T.nearest(from + way * 8, 22) or T.nearest(at, r)
			local mp = m and H.monsterPos(m) or from + way * 8
			local foes = H.monstersIn(mp, 8)
			c.all(foes, if x then 0.1 else 0.13, from)
			c.say("shape", { at = from, to = mp, dir = way, k = i, of = if x then 2 else 1, targets = T.spotsOf(foes) })
			if x then
				-- (never more than a tenth of this one, however heavy it was)
				M.replay(c, x.c, math.min(0.22, 0.1 * c.dmg / math.max(1e-6, x.c.dmg)))
			end
		end
		local function out(k: number)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			for i = stepped + 1, ab.count do
				step(i)
			end
			local at = c.root.Position
			c.say("gather", { at = at, radius = r, time = 0.4 })
			c.after(0.4, function()
				local here = c.root.Position
				local all = H.monstersIn(here, r)
				c.all(all, (0.38 + 0.03 * #list) * k, here)
				for _, m in all do
					if small(m) and m.hum.Health > 0 then
						H.push(m, here, { knock = 60, launch = true })
						H.stun(m, 1)
					else
						H.stun(m, 0.6)
					end
				end
				c.say("all", { at = here, dir = T.facing(c), radius = r, k = #list, targets = T.spotsOf(all) })
				c.after(1.5, function()
					c.say("gone", { at = here })
				end)
			end)
		end
		local t = 0
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			t += 0.1
			if stepped < ab.count and t >= 0.35 + 0.55 * stepped then
				step(stepped + 1)
			end
			return true
		end, function(ok: boolean)
			if ok then
				out(1)
			end
		end)
		c.again(ab.duration - 0.1, "NOW", function()
			if t < 0.3 then
				return true
			end
			out(1.1)
			return false
		end)
	end

	-- ══ dome: over a whole team ══════════════════════════════════════════════
	local dome = R.dome
	local DOME: { [string]: (any, any) -> () } = {}
	function R.dome(c, ab, form)
		if DOME[form] then
			DOME[form](c, ab)
		else
			dome(c, ab, form)
		end
	end
	function DOME.rain(c: any, ab: any)
		local at, r = c.root.Position, ab.radius
		local over = false
		c.say("rain", { at = at, dir = c.look, radius = r, left = ab.duration + 0.8 })
		local first = H.monstersIn(at, r)
		c.all(first, 0.2, at)
		local ticks = math.floor(ab.duration)
		local function sweep(k: number)
			over = true
			c.stopWaiting()
			c.say("turn", { at = at, radius = r, time = 0.45 })
			c.after(0.45, function()
				local list = H.monstersIn(at, r * 1.15)
				c.all(list, 0.55 * k, at)
				for _, m in list do
					local mp = H.monsterPos(m)
					if small(m) and mp and m.hum.Health > 0 then
						-- (out of the square with them)
						T.put(m, V(at.X, mp.Y, at.Z) + flat(if level(mp, at) > 0.5 then mp - at else c.look) * math.min(r * 1.1, level(mp, at) + 22))
						H.stun(m, 0.8)
					else
						H.slow(m, 0.4, 2.5)
					end
				end
				for _, f in friends(c, at, r, true) do
					cover(f, ab.guard, 2.5)
				end
				c.say("wave", { at = at, radius = r * 1.15, k = k, targets = T.spotsOf(list) })
				c.after(1.4, function()
					c.say("gone", { at = at })
				end)
			end)
		end
		c.run(ab.duration, 0.5, function(_left: number, e: any)
			if over then
				return false
			end
			e.k = (e.k or 0) + 1
			local list = friends(c, at, r, true)
			for _, f in list do
				cover(f, math.max(0.4, ab.guard), 0.8)
				if f.p and H.steady and e.k % 6 == 0 then
					H.steady(f.p) -- (fires go out in it, and what weighs on them washes off)
				end
			end
			if e.k % 2 == 0 then
				local foes = H.monstersIn(at, r)
				c.all(foes, 0.4 / ticks, at, true)
				for _, m in foes do
					H.slow(m, 0.6, 1.3)
				end
				c.say("fall", { at = at, radius = r, targets = T.spotsOf(foes), healed = rootsOf(list) })
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				sweep(0.75)
			end
		end)
		c.again(ab.duration - 0.2, "WAVE", function()
			sweep(1)
			return false
		end)
	end
	-- something of it for each blow on one of theirs: fn(who struck, which friend) → how much of it gets through
	local function guardAll(c: any, list: { any }, seconds: number, fn: any)
		for _, f in list do
			if f.p then
				c.onStruck(seconds, function(m: any, amount: number): number
					return if amount > 0 then amount * fn(m, f) else amount
				end, f.p.player)
			end
		end
	end
	M.guardAll = guardAll
	function DOME.feathers(c: any, ab: any)
		local r = ab.radius
		local left, over = ab.count, false
		local pos = c.root.Position
		local list = friends(c, pos, r, true)
		raise(c, ab, pos, r)
		for _, f in list do
			mend(c, f, ab.heal * 0.45)
		end
		local first = H.monstersIn(pos, r)
		c.all(first, 0.2, pos)
		for _, m in first do
			shove(m, pos, 46)
		end
		c.say("fan", { at = pos, dir = c.look, radius = r, left = ab.duration + 1, k = left, targets = T.spotsOf(first), healed = rootsOf(list) })
		local function fly(m: any?, k: number, share: number)
			local at = c.root.Position
			local mp = m and H.monsterPos(m) or at + T.facing(c) * r
			c.say("feather", { at = at, to = mp, k = k, time = 0.25 })
			c.after(0.25, function()
				if m and m.hum.Health > 0 and not m.removed then
					quiet(c, c.hit, m, share, at)
				end
			end)
		end
		local lastAt = 0
		guardAll(c, list, ab.duration, function(m: any): number
			if over or left <= 0 then
				return 1
			end
			-- (a storm of small blows takes no more than five a second)
			if os.clock() >= lastAt then
				lastAt = os.clock() + 0.2
				fly(m, left, 0.09)
				left -= 1
				c.show({ pips = left, of = ab.count })
			end
			return math.max(0.35, ab.guard)
		end)
		local function all(k: number)
			over = true
			c.stopWaiting()
			local at = c.root.Position
			local foes = H.monstersIn(at, r * 1.35)
			quiet(c, c.all, foes, (0.25 + 0.045 * left) * k, at)
			for _, m in foes do
				shove(m, at, 80)
			end
			local got = mendAll(c, at, r, 0.25 + 0.02 * left)
			c.say("fly", { at = at, dir = T.facing(c), radius = r * 1.35, k = left, targets = T.spotsOf(foes), healed = rootsOf(got) })
			c.after(1.3, function()
				c.say("gone", { at = at })
			end)
		end
		c.show({ pips = left, of = ab.count })
		c.run(ab.duration, 0.5, function(_left: number, e: any)
			if over then
				return false
			end
			e.k = (e.k or 0) + 1
			for _, f in list do
				if f.n then
					cover(f, math.max(0.45, ab.guard), 0.7)
				end
			end
			if e.k % 4 == 0 and left > 0 then
				-- (one goes by itself now and then, at whoever comes too near)
				local m = T.nearest(c.root.Position, r * 0.8)
				if m then
					fly(m, left, 0.07)
					left -= 1
					c.show({ pips = left, of = ab.count })
				end
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				all(0.8)
			end
		end)
		c.again(ab.duration - 0.2, "ALL FLY", function()
			all(1)
			return false
		end)
	end
	function DOME.parasol(c: any, ab: any)
		local r = ab.radius
		local caught, over = 0, false
		local pos = c.root.Position
		local list = friends(c, pos, r, true)
		raise(c, ab, pos, r)
		for _, f in list do
			mend(c, f, ab.heal * 0.4)
		end
		local first = H.monstersIn(pos, r * 0.8)
		c.all(first, 0.22, pos)
		for _, m in first do
			shove(m, pos, 50)
		end
		c.say("open", { at = pos, dir = c.look, radius = r, left = ab.duration + 1.2, targets = T.spotsOf(first), healed = rootsOf(list) })
		local function catch(at: Vector3)
			if caught < ab.count then
				caught += 1
				c.show({ pips = caught, of = ab.count })
			end
			c.say("catch", { at = at, k = caught })
		end
		guardAll(c, list, ab.duration, function(m: any, f: any): number
			if over then
				return 1
			end
			catch(m and H.monsterPos(m) or f.root.Position)
			return math.max(0.3, ab.guard)
		end)
		local function spin(k: number)
			over = true
			c.stopWaiting()
			local at = c.root.Position
			c.say("spin", { at = at, radius = r * 1.4, k = caught, time = 0.4 })
			c.after(0.4, function()
				local foes = H.monstersIn(at, r * 1.4)
				quiet(c, c.all, foes, (0.4 + 0.08 * caught) * k, at)
				for _, m in foes do
					shove(m, at, 90)
				end
				local got = mendAll(c, at, r, 0.25 + 0.04 * caught)
				c.say("scatter", { at = at, radius = r * 1.4, k = caught, targets = T.spotsOf(foes), healed = rootsOf(got) })
				c.after(1.3, function()
					c.say("gone", { at = at })
				end)
			end)
		end
		c.run(ab.duration, 0.5, function(_left: number, e: any)
			if over then
				return false
			end
			e.k = (e.k or 0) + 1
			for _, f in list do
				if f.n then
					cover(f, math.max(0.42, ab.guard), 0.7)
				end
			end
			-- (it catches the light, too: something always falls on it)
			if e.k % 4 == 0 then
				catch(c.root.Position + V(0, 12, 0))
				mendAll(c, c.root.Position, r, 0.06)
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				spin(0.8)
			end
		end)
		c.again(ab.duration - 0.2, "SPIN", function()
			spin(1)
			return false
		end)
	end

	-- ══ chalice ══════════════════════════════════════════════════════════════
	local chalice = R.chalice
	local CHALICE: { [string]: (any, any) -> () } = {}
	function R.chalice(c, ab, form)
		if CHALICE[form] then
			CHALICE[form](c, ab)
		else
			chalice(c, ab, form)
		end
	end
	function CHALICE.dew(c: any, ab: any)
		local drops, t, over = 1, 0, false
		c.say("dew", { at = c.root.Position, left = ab.duration + 0.6, of = ab.count, k = drops })
		c.show({ pips = drops, of = ab.count })
		local function fall(k: number)
			over = true
			c.stopWaiting()
			local at = c.root.Position
			c.say("shower", { at = at, radius = ab.radius, k = drops, time = 0.3 })
			c.after(0.3, function()
				local list = friends(c, at, ab.radius, true)
				for _, f in list do
					mend(c, f, ab.heal * (0.3 + 0.17 * drops) * k)
					if f.p and H.steady then
						H.steady(f.p) -- (washed clean)
					end
				end
				local foes = H.monstersIn(at, ab.radius)
				c.all(foes, (0.35 + 0.09 * drops) * k, at)
				for _, m in foes do
					H.slow(m, 0.5, 2)
					shove(m, at, 34)
				end
				c.say("wash", { at = at, radius = ab.radius, k = drops, targets = T.spotsOf(foes), healed = rootsOf(list) })
				c.after(0.8, function()
					c.say("gone", { at = at })
				end)
			end)
		end
		c.onStruck(ab.duration, function(m: any, amount: number): number
			if over or drops <= 0 or amount <= 0 then
				return amount
			end
			drops -= 1
			t = 0
			c.say("spill", { at = c.root.Position, to = m and H.monsterPos(m) or c.root.Position + c.look * 3, k = drops })
			c.show({ pips = drops, of = ab.count })
			return amount * 0.35
		end)
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			t += 0.1
			if t >= 0.9 and drops < ab.count then
				t = 0
				drops += 1
				c.say("drop", { at = c.root.Position, k = drops })
				c.show({ pips = drops, of = ab.count })
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				fall(0.8)
			end
		end)
		c.again(ab.duration - 0.2, "LET FALL", function()
			fall(1)
			return false
		end)
	end
	function CHALICE.cup(c: any, ab: any)
		local pos = c.root.Position
		local m0 = T.picked(c, c.aim, ab.range) or T.nearest(pos, ab.range)
		local at = m0 and H.monsterPos(m0) or aimed(c, c.aim, ab.range)
		local foes = H.monstersIn(at, ab.radius)
		c.all(foes, 0.55, pos)
		local fill, over = 0, false
		c.say("bonk", { at = pos, to = at, radius = ab.radius, left = ab.duration + 0.4, of = ab.count, targets = T.spotsOf(foes) })
		c.onBlow(ab.duration, function()
			if over then
				return false
			end
			if not c.mine and fill < ab.count then
				fill += 1
				c.say("fill", { at = c.root.Position, k = fill })
				c.show({ pips = fill, of = ab.count })
			end
			return true
		end)
		c.show({ pips = 0, of = ab.count })
		-- out over that place, or down their own throat
		local function pour(aim: any?, k: number)
			over = true
			c.stopWaiting()
			local me = c.root.Position
			local to = if aim then aimed(c, aim, ab.range) else me
			local got: { any } = if aim then friends(c, to, ab.radius, false) else {}
			local list = if aim then H.monstersIn(to, ab.radius) else {}
			if #got == 0 and (#list == 0 or need(self(c)) > 0.3) then
				-- (nobody there, or they need it more)
				mend(c, self(c), ab.heal * (0.3 + 0.25 * fill) * k)
				local near = H.monstersIn(me, 7)
				quiet(c, c.all, near, 0.08 * fill, me)
				c.say("drink", { at = me, k = fill, healed = { T.v3t(me) }, targets = T.spotsOf(near) })
			else
				c.say("pour", { at = me, to = to, radius = ab.radius, k = fill, time = 0.28 })
				c.after(0.28, function()
					for _, f in got do
						mend(c, f, ab.heal * (0.4 + 0.25 * fill) * k)
					end
					local burned = H.monstersIn(to, ab.radius)
					quiet(c, c.all, burned, (0.14 + 0.11 * fill) * k, to)
					c.say("splash", { at = to, radius = ab.radius, k = fill, targets = T.spotsOf(burned), healed = rootsOf(got) })
				end)
			end
			c.after(0.9, function()
				c.say("gone", { at = me })
			end)
		end
		c.run(ab.duration, 0.5, function()
			return not over
		end, function(ok: boolean)
			if ok and not over then
				pour(nil, 0.7)
			end
		end)
		c.again(ab.duration - 0.2, "DRINK", function(aim)
			pour(aim or { at.X, at.Y, at.Z }, 1)
			return false
		end)
	end

	-- ══ mercy: it sees only itself ═══════════════════════════════════════════
	local mercy = R.mercy
	function R.mercy(c, ab, form)
		if form ~= "flash" then
			mercy(c, ab, form)
			return
		end
		local pos = c.root.Position
		local m = T.picked(c, c.aim, ab.range) or T.nearest(pos, ab.range)
		local at = m and H.monsterPos(m) or aimed(c, c.aim, ab.range)
		local foes = H.monstersIn(at, ab.radius)
		c.all(foes, 0.68, pos)
		local seen: { [any]: boolean } = {}
		for _, o in foes do
			seen[o] = true
			if small(o) then
				H.stun(o, 0.5)
			end
		end
		c.say("flash", { at = pos, to = at, radius = ab.radius, left = ab.duration, targets = T.spotsOf(foes) })
		local done = false
		c.onStruck(ab.duration, function(o: any, amount: number): number
			if done or not o or not seen[o] then
				return amount
			end
			done = true
			local me = self(c)
			mend(c, me, ab.heal * 0.8)
			local mp = H.monsterPos(o) or at
			c.after(0.1, function()
				quiet(c, c.hit, o, 0.42, c.root.Position)
			end)
			c.say("mirror", { at = me.root.Position, to = mp, healed = { T.v3t(me.root.Position) }, targets = { T.v3t(mp) } })
			return 0
		end)
		c.after(ab.duration + 0.1, function()
			c.say("gone", { at = at })
		end)
	end
end
