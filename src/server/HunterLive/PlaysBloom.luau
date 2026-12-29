--[[
	PLAYS OF WHAT GROWS, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysBloom says what each is.
	Installed by server/HunterLive/PlaysMagic4, with what that one and the others made for all of them (M).

		bed        beds of flowers: each new one sets off all that stand
		grove      a road that takes them along, and stays for the others
		season     winter, thaw, spring over the whole field
		bud        it drinks from whoever its roots hold, and from their blows; then it opens
		forest     three trees, and all that lies between them
		gale       in, and out
		second     a place, and the Health they had there, to come back to once
		chalice    their blows fill it; it pours out over everyone

	The fallen: a move whose row says `revive` lifts them at its peak (raise, below).
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, flat, turn, small = T.H, T.flat, T.turn, T.small
	local V = Vector3.new
	local level, friends, mend, cover, self, need, well = M.level, M.friends, M.mend, M.cover, M.self, M.need, M.well
	local spots, rootsOf, shove, aimNow = M.spots, M.rootsOf, M.shove, M.aimNow

	-- ══ what these share ══════════════════════════════════════════════════════
	-- whoever is down near gets up again (where the move is one that does)
	local function raise(c: any, ab: any, at: Vector3, r: number): number
		return if ab.revive and H.raise then H.raise(c.player, at, r) else 0
	end
	M.raise = raise
	local function mendAll(c: any, at: Vector3, r: number, share: number): { any }
		local list = friends(c, at, r, true)
		for _, f in list do
			mend(c, f, c.ab.heal * share)
		end
		return list
	end
	M.mendAll = mendAll
	-- where they aim, or on the foe ahead if their client says nothing
	local function aimed(c: any, aim: any, range: number): Vector3
		local pos = c.root.Position
		if aim == nil then
			local m = H.nearestAhead(pos, T.facing(c), range, 0.1)
			local mp = m and H.monsterPos(m)
			if mp then
				return mp
			end
		end
		return H.aimPoint(aim, pos, T.toward(c, aim), range)
	end
	M.aimed = aimed

	-- ══ bed: each new one sets off all that stand ════════════════════════════
	local beds: { [any]: { any } } = setmetatable({}, { __mode = "k" }) :: any
	function R.bed(c, ab, form)
		local at, now = c.smartAim(ab.range, ab.radius), os.clock()
		local mine = {}
		for _, b in beds[c.player] or {} do
			if b.untilT > now and level(b.at, c.root.Position) < 90 then
				table.insert(mine, b)
			end
		end
		beds[c.player] = mine
		-- (a foe who stands in two of them takes both, but never more than one and a fifth of the move)
		local took = {}
		local function bloom(p: Vector3, r: number, share: number, heal: number, k: number)
			local foes = H.monstersIn(p, r)
			for _, m in foes do
				local s = math.min(share, 1.2 - (took[m] or 0))
				took[m] = (took[m] or 0) + share
				c.hit(m, s, p, k > 1)
				shove(m, p, 18)
			end
			local list = mendAll(c, p, r + 1, heal)
			c.say("bloom", { at = p, radius = r, k = k, targets = T.spotsOf(foes), healed = rootsOf(list) })
		end
		bloom(at, ab.radius, 0.6, 0.6, 1)
		for i, b in mine do
			c.after(0.14 * i, function()
				if not b.over then
					bloom(b.at, ab.radius * 1.1, 0.35, 0.35, 2)
				end
			end)
		end
		local bed: any = { at = at, untilT = now + ab.duration }
		table.insert(mine, bed)
		if #mine > 3 then
			table.remove(mine, 1).over = true -- (it wilts)
		end
		c.say("sow", { at = at, radius = ab.radius, left = ab.duration, k = #mine })
		-- (who rests in one mends a little)
		c.run(ab.duration, 0.5, function()
			if bed.over then
				return false
			end
			mendAll(c, at, ab.radius, 0.02)
			return true
		end, function()
			bed.over = true
			c.say("gone", { at = at })
		end)
	end

	-- ══ grove: a road that takes them along ══════════════════════════════════
	function R.grove(c, ab, form)
		local a, look = c.root.Position, c.look
		local len = math.max(10, H.clearDistance(a, look, ab.range))
		local b = a + look * len
		local over = false
		local walked: { [any]: any } = {}
		c.say("grow", { at = a, to = b, dir = look, left = ab.duration, width = ab.width, time = len / 90 })
		local first = H.along(a, look, len, ab.width)
		c.all(first, 0.35, a)
		T.go(c, b, look)
		local function on(p: Vector3): (boolean, number)
			local k = math.clamp((p - a):Dot(look), 0, len)
			return level(p, a + look * k) < ab.width + 1.5, k
		end
		local ticks = math.floor(ab.duration / 0.25)
		c.run(ab.duration, 0.25, function(_left: number, e: any)
			if over then
				return false
			end
			e.k = (e.k or 0) + 1
			for _, f in friends(c, (a + b) / 2, len / 2 + 5, true) do
				local here, k = on(f.root.Position)
				if here then
					if f.p then
						H.addBuff(f.p.player, { speed = 1.4 }, 0.6)
					end
					local w = walked[f.key]
					if not w then
						w = { k = k, n = 0 }
						walked[f.key] = w
					end
					-- (a flower for every few steps; standing on it, one now and then)
					if (math.abs(k - w.k) > 5 or e.k % 5 == 0) and w.n < 9 then
						w.k, w.n = k, w.n + 1
						mend(c, f, ab.heal * 0.09)
						c.say("step", { at = f.root.Position, k = w.n, healed = { T.v3t(f.root.Position) } })
					end
				end
			end
			for _, m in H.along(a - look * 2, look, len + 4, ab.width) do
				H.slow(m, 0.45, 0.6)
				if e.k % 2 == 0 then
					c.hit(m, 0.3 / (ticks / 2), nil, true)
				end
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				over = true
				c.stopWaiting()
				c.say("wilt", { at = a, to = b, dir = look, width = ab.width })
			end
			c.say("gone", { at = a })
		end)
		c.again(ab.duration - 0.1, "BLOOM", function()
			over = true
			local list = H.along(a - look * 2, look, len + 4, ab.width * 1.5)
			c.all(list, 0.55, a)
			for _, m in list do
				if small(m) and m.hum.Health > 0 then
					H.push(m, a, { launch = true })
				end
			end
			local healed = {}
			for _, f in friends(c, (a + b) / 2, len / 2 + 6, true) do
				if on(f.root.Position) then
					mend(c, f, ab.heal * 0.6)
					table.insert(healed, f)
				end
			end
			c.say("bloom", { at = a, to = b, dir = look, width = ab.width * 1.5, targets = T.spotsOf(list), healed = rootsOf(healed) })
		end)
	end

	-- ══ season: winter, thaw, spring ═════════════════════════════════════════
	local EACH = 1.6 -- how long winter and thaw last, left alone
	function R.season(c, ab, form)
		local at, r = c.root.Position, ab.radius
		local stage, t, over = 0, 0, false
		local function next_()
			stage += 1
			t = 0
			local foes = H.monstersIn(at, r)
			local list = friends(c, at, r, true)
			if stage == 1 then
				c.all(foes, 0.28, at)
				for _, m in foes do
					H.slow(m, 0.35, EACH + 0.6)
					if small(m) then
						H.stun(m, EACH * 0.8)
					end
				end
				for _, f in list do
					cover(f, 0.7, EACH + 0.4) -- (snow lies over them)
				end
				c.say("winter", { at = at, radius = r, left = EACH + 0.2, k = 1, targets = T.spotsOf(foes) })
				c.show({ word = "THAW", pips = 1, of = 3 })
			elseif stage == 2 then
				c.all(foes, 0.27, at)
				for _, m in foes do
					shove(m, at, 60)
				end
				for _, f in list do
					mend(c, f, ab.heal * 0.2)
					if f.p and H.steady then
						H.steady(f.p)
					end
				end
				c.say("thaw", { at = at, radius = r, left = EACH, k = 2, targets = T.spotsOf(foes), healed = rootsOf(list) })
				c.show({ word = "SPRING", pips = 2, of = 3 })
			else
				over = true
				c.stopWaiting()
				raise(c, ab, at, r)
				c.all(foes, 0.5, at)
				for _, m in foes do
					if small(m) and m.hum.Health > 0 then
						H.push(m, at, { launch = true })
					end
				end
				for _, f in list do
					mend(c, f, ab.heal * 0.6)
				end
				c.say("spring", { at = at, radius = r, left = 3.6, k = 3, targets = T.spotsOf(foes), healed = rootsOf(list) })
				-- (it stays spring for a while)
				c.run(3.6, 0.9, function()
					local near = mendAll(c, at, r, 0.07)
					local there = H.monstersIn(at, r)
					c.all(there, 0.04, at, true)
					c.say("petal", { at = at, radius = r, targets = T.spotsOf(there), healed = rootsOf(near) })
					return true
				end, function()
					c.say("gone", { at = at })
				end)
			end
		end
		next_()
		c.run(EACH * 2 + 0.3, 0.1, function()
			if over then
				return false
			end
			t += 0.1
			if t >= EACH then
				next_()
			end
			return not over
		end)
		c.again(EACH * 2, "THAW", function()
			if t > 0.35 then
				next_()
			end
			return not over
		end)
	end

	-- ══ bud: it drinks, then it opens ════════════════════════════════════════
	function R.bud(c, ab, form)
		local at, r = c.smartAim(ab.range, ab.radius), ab.radius
		local fill, over, toldAt = 0.1, false, 0
		local held = H.monstersIn(at, r)
		c.all(held, 0.2, at)
		for _, m in held do
			if small(m) then
				H.stun(m, 1.4)
			end
			H.slow(m, 0.35, ab.duration)
		end
		c.say("grow", { at = at, radius = r, left = ab.duration, targets = T.spotsOf(held) })
		local function open()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local foes = H.monstersIn(at, r)
			c.all(foes, 0.3 + 0.5 * fill, at)
			for _, m in foes do
				if small(m) and m.hum.Health > 0 then
					H.push(m, at, { launch = true })
				else
					H.stun(m, 0.8)
				end
			end
			-- (whoever is under it, and whoever stands with you)
			local list, seen = friends(c, at, r + 8, true), {}
			for _, f in list do
				seen[f.key] = true
			end
			for _, f in friends(c, c.root.Position, 40, true) do
				if not seen[f.key] then
					table.insert(list, f)
				end
			end
			for _, f in list do
				mend(c, f, ab.heal * (0.5 + 0.7 * fill))
				if fill >= 0.99 then
					cover(f, 0.75, 4)
				end
			end
			c.say("open", { at = at, radius = r, k = fill, targets = T.spotsOf(foes), healed = rootsOf(list) })
		end
		c.onBlow(ab.duration, function(m: any, _amount: number, basic: boolean)
			local mp = H.monsterPos(m)
			if not over and not c.mine and mp and level(mp, at) < r + 4 then
				fill = math.min(1, fill + (if basic then 0.07 else 0.12))
				c.show({ fill = fill })
				if os.clock() > toldAt then
					toldAt = os.clock() + 0.25
					c.say("feed", { at = mp, to = at, k = fill })
				end
			end
			return not over
		end)
		c.run(ab.duration, 0.5, function()
			if over then
				return false
			end
			fill = math.min(1, fill + 0.04)
			local foes = H.monstersIn(at, r)
			M.quiet(c, c.all, foes, 0.025, at, true)
			for i, m in foes do
				if small(m) and i <= 14 then
					H.stun(m, 0.3)
				end
			end
			c.show({ fill = fill })
			c.say("sip", { at = at, radius = r, k = fill, targets = T.spotsOf(foes) })
			return true
		end, function(ok: boolean)
			if ok then
				open()
			end
		end)
		c.again(ab.duration - 0.1, "OPEN", function()
			open()
		end)
	end

	-- ══ forest: three trees, and what is between them ════════════════════════
	local function side(p: Vector3, a: Vector3, b: Vector3): number
		return (p.X - b.X) * (a.Z - b.Z) - (a.X - b.X) * (p.Z - b.Z)
	end
	function R.forest(c, ab, form)
		local trees: { Vector3 } = {}
		local over, t, waked = false, 0, false
		local r = ab.radius
		local function wake()
			waked = true
			local a, b, d = trees[1], trees[2], trees[3]
			local mid = (a + b + d) / 3
			local wide = math.max(level(a, mid), level(b, mid), level(d, mid)) + r * 0.6
			-- (inside: between the three, or right by one of them)
			local foes = {}
			for _, m in H.monstersIn(mid, wide) do
				local p = H.monsterPos(m)
				if p then
					local s1, s2, s3 = side(p, a, b), side(p, b, d), side(p, d, a)
					local inside = not ((s1 < 0 or s2 < 0 or s3 < 0) and (s1 > 0 or s2 > 0 or s3 > 0))
					if inside or math.min(level(p, a), level(p, b), level(p, d)) < r then
						table.insert(foes, m)
					end
				end
			end
			c.all(foes, 0.52, mid)
			for _, m in foes do
				if small(m) then
					H.stun(m, 1.5)
				else
					H.slow(m, 0.4, 2.5)
				end
			end
			local list, seen = friends(c, mid, wide, true), {}
			for _, f in list do
				seen[f.key] = true
			end
			if not seen[c.player] then
				table.insert(list, self(c))
			end
			for _, f in list do
				mend(c, f, ab.heal * 0.45)
				cover(f, 0.78, 4)
			end
			c.say("wake", { at = mid, radius = wide, targets = spots(trees), healed = rootsOf(list), left = 3 })
		end
		local function plant(at: Vector3)
			local n = #trees + 1
			trees[n] = at
			c.say("tree", { at = at, radius = r, left = math.max(2, ab.duration - t), k = n })
			c.show({ pips = n, of = 3 })
			c.after(0.3, function()
				local foes = H.monstersIn(at, r)
				c.all(foes, 0.15, at)
				for _, m in foes do
					if small(m) and m.hum.Health > 0 then
						H.push(m, at, { launch = true })
					end
				end
				mendAll(c, at, r, 0.14)
			end)
			if n == 3 then
				c.stopWaiting()
				c.after(0.85, wake)
			end
		end
		local first = aimed(c, c.aim, ab.range)
		plant(first)
		c.run(ab.duration, 0.5, function()
			t += 0.5
			-- (left alone it goes on by itself: round where the first one stands)
			if #trees < 3 and t >= 2.6 * #trees then
				plant(trees[1] + turn(flat(trees[1] - c.root.Position), 0.6 + 1.1 * (#trees - 1)) * r * 1.3)
			end
			local got, hit = {}, {}
			for _, at in trees do
				for _, f in friends(c, at, r, true) do
					got[f.key] = f
				end
				for _, m in H.monstersIn(at, r) do
					hit[m] = true
				end
			end
			local list, foes = {}, {}
			for _, f in got do
				mend(c, f, ab.heal * 0.03)
				table.insert(list, f)
			end
			for m in hit do
				c.hit(m, 0.014, nil, true)
				H.slow(m, 0.6, 0.7)
				table.insert(foes, m)
			end
			if t % 1 < 0.1 then
				c.say("rustle", { at = trees[1], healed = rootsOf(list), targets = T.spotsOf(foes) })
			end
			return true
		end, function()
			over = true
			c.stopWaiting()
			c.say("gone", { at = first })
		end)
		c.again(ab.duration - 1.5, "NEXT TREE", function(aim)
			if over or #trees >= 3 then
				return false
			end
			plant(aimed(c, aim, ab.range))
			return #trees < 3
		end)
	end

	-- ══ gale: in, and out ════════════════════════════════════════════════════
	local LUNG = 2.4 -- how long they can hold it
	function R.gale(c, ab, form)
		local r = ab.radius
		local t, over = 0, false
		c.say("into", { at = c.root.Position, radius = r, left = LUNG })
		local function out()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = c.root.Position
			local k = math.clamp(t / LUNG, 0.2, 1)
			local RUN = 1
			c.say("out", { at = at, radius = r, k = k, time = RUN })
			raise(c, ab, at, r)
			-- (it goes over them as it spreads: near ones first)
			local met, s = {}, 0
			c.run(RUN + 0.05, 0.1, function()
				s += 0.1
				local wide = r * math.min(1, s / RUN)
				for _, m in H.monstersIn(at, wide) do
					if not met[m] then
						met[m] = true
						c.hit(m, 0.55 + 0.45 * k, at)
						if small(m) and m.hum.Health > 0 then
							H.push(m, at, { knock = 60 + 40 * k })
							H.push(m, at, { launch = true })
						else
							H.slow(m, 0.4, 2)
						end
					end
				end
				local healed = {}
				for _, f in friends(c, at, wide, true) do
					if not met[f.key] then
						met[f.key] = true
						mend(c, f, ab.heal * (0.4 + 0.45 * k))
						cover(f, 0.7, 2 + 2 * k)
						table.insert(healed, f)
					end
				end
				if #healed > 0 then
					c.say("reach", { at = at, radius = wide, healed = rootsOf(healed) })
				end
				return true
			end, function()
				c.say("still", { at = at, radius = r, left = 3.5 })
				c.run(3.5, 0.7, function()
					local list = mendAll(c, at, r, 0.04)
					c.say("drift", { at = at, radius = r, healed = rootsOf(list) })
					return true
				end, function()
					c.say("gone", { at = at })
				end)
			end)
		end
		c.run(LUNG, 0.1, function(_left: number, e: any)
			if over then
				return false
			end
			t += 0.1
			e.k = (e.k or 0) + 1
			local at = c.root.Position
			-- (small ones come sliding, the big ones can hardly walk)
			local foes = H.monstersIn(at, r * 0.75)
			for _, m in foes do
				local mp = H.monsterPos(m)
				if mp and small(m) and level(mp, at) > 9 then
					T.put(m, mp + flat(at - mp) * math.min(1.3, level(mp, at) - 9))
				end
				H.slow(m, 0.4, 0.3)
			end
			if e.k % 6 == 0 then
				c.all(foes, 0.03, at, true)
				for _, f in friends(c, at, r * 0.5, true) do
					cover(f, 0.72, 0.8)
				end
			end
			c.show({ fill = math.min(1, t / LUNG) })
			return true
		end, function(ok: boolean)
			if ok then
				out()
			end
		end)
		c.again(LUNG - 0.05, "BREATHE OUT", function()
			if t < 0.45 then
				return true
			end
			out()
			return false
		end)
	end

	-- ══ second: a place to come back to ══════════════════════════════════════
	function R.second(c, ab, form)
		local pos, r = c.root.Position, ab.radius
		raise(c, ab, pos, r)
		local list = friends(c, pos, r, true)
		local saved: { any } = {}
		for _, f in list do
			mend(c, f, ab.heal * 0.5)
			table.insert(saved, { f = f, at = f.root.Position, hp = math.max(1 - need(f), 0.4) })
		end
		local near = H.monstersIn(pos, r * 0.6)
		c.all(near, 0.4, pos)
		for _, m in near do
			shove(m, pos, 40)
		end
		local hit = {}
		c.say("mark", { at = pos, radius = r, left = ab.duration, targets = rootsOf(list), healed = rootsOf(list) })
		-- back at their light, with the Health they had there (whoever stands round it is thrown off)
		local function back(x: any, move: boolean)
			x.used = true
			local f = x.f
			if not well(f) then
				return
			end
			local from = f.root.Position
			if move and level(from, x.at) > 3 then
				if f.me then
					T.go(c, x.at)
				elseif f.p then
					local face = flat(f.root.CFrame.LookVector)
					local to = V(x.at.X, from.Y, x.at.Z)
					f.root.Parent:PivotTo(CFrame.lookAt(to, to + face))
				end
			end
			local to = if move then x.at else from
			mend(c, f, math.max(x.hp - (1 - need(f)), ab.heal * 0.3))
			cover(f, 0.5, 1.5)
			local foes = H.monstersIn(to, 15)
			for _, m in foes do
				if not hit[m] then
					hit[m] = true
					c.hit(m, 0.55, to)
				end
				shove(m, to, 50)
			end
			c.say("back", { at = from, to = to, radius = 15, k = if move then 1 else 2, targets = T.spotsOf(foes), healed = { T.v3t(to) } })
		end
		local over = false
		for _, x in saved do
			local f = x.f
			if f.p then
				c.onStruck(ab.duration, function(_m: any, amount: number): number
					if not over and not x.used and amount >= f.hum.Health * 0.95 then
						back(x, true)
						return 0
					end
					return amount
				end, f.p.player)
			end
		end
		c.run(ab.duration, 0.2, function()
			if over then
				return false
			end
			for _, x in saved do
				-- (the ones who fight beside them: nobody asks about their blows)
				if x.f.n and not x.used and well(x.f) and need(x.f) > 0.88 then
					back(x, true)
				end
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				over = true
				c.stopWaiting()
				-- (never needed: the light goes to them)
				local rest = {}
				for _, x in saved do
					if not x.used then
						mend(c, x.f, ab.heal * 0.2)
						table.insert(rest, x.f)
					end
				end
				c.say("fade", { at = pos, healed = rootsOf(rest) })
			end
			c.say("gone", { at = pos })
		end)
		c.again(ab.duration - 0.1, "GO BACK", function()
			over = true
			for _, x in saved do
				if not x.used then
					back(x, x.f.me == true)
				end
			end
		end)
	end

	-- ══ chalice: their blows fill it ═════════════════════════════════════════
	function R.chalice(c, ab, form)
		local r = ab.radius
		local fill, over, toldAt = 0.12, false, 0
		local near = H.monstersIn(c.root.Position, r * 0.7)
		c.all(near, 0.25, c.root.Position)
		c.say("cup", { at = c.root.Position, radius = r, left = ab.duration, k = fill, targets = T.spotsOf(near) })
		local function pour()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = c.root.Position
			c.say("pour", { at = at, radius = r, k = fill, time = 0.45 })
			c.after(0.45, function()
				raise(c, ab, at, r)
				local list = friends(c, at, r, true)
				for _, f in list do
					local before = need(f)
					mend(c, f, ab.heal * (0.4 + 0.85 * fill))
					-- (what they had no room for lies over them)
					if before < ab.heal * 0.8 then
						cover(f, 0.65, 5)
					end
				end
				local foes = H.monstersIn(at, r)
				c.all(foes, 0.4 + 0.5 * fill, at)
				for _, m in foes do
					shove(m, at, 70)
				end
				c.say("flood", { at = at, radius = r, k = fill, targets = T.spotsOf(foes), healed = rootsOf(list), left = 2.5 })
			end)
		end
		c.onBlow(ab.duration, function(m: any, _amount: number, basic: boolean)
			if over then
				return false
			end
			fill = math.min(1, fill + (if basic then 0.08 else 0.13))
			c.show({ fill = fill })
			if os.clock() > toldAt then
				toldAt = os.clock() + 0.2
				c.say("fill", { at = H.monsterPos(m) or c.root.Position, k = fill })
			end
			return true
		end)
		c.run(ab.duration, 0.5, function()
			if over then
				return false
			end
			fill = math.min(1, fill + 0.03)
			c.show({ fill = fill })
			return true
		end, function(ok: boolean)
			if ok then
				pour()
			end
		end)
		c.again(ab.duration - 0.1, "POUR", function()
			pour()
		end)
	end
end
