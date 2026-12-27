--[[
	WHAT FALLS AND WHAT WALKS, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysTimber says what each is.
	Installed by server/HunterLive/PlaysMagic4, with what that one and the others made for all of them (M).

		timber     fall: a tree comes up, three chops, and it lies where they looked
		dome       fortress: walls round them that walk, push, take blows and fly apart
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, flat, small = T.H, T.flat, T.small
	local V = Vector3.new
	local level, friends, cover = M.level, M.friends, M.cover
	local rootsOf, shove, quiet = M.rootsOf, M.shove, M.quiet

	-- ══ timber: it falls the way they look ═══════════════════════════════════
	function R.timber(c, ab, _form)
		local pos, look, r = c.root.Position, c.look, ab.radius
		-- (just ahead of them, where they can reach it; nearer if a wall is)
		local at = pos + look * math.clamp(H.clearDistance(pos, look, 9) - 1.5, 3.5, 7)
		local over, chops, last = false, 0, 0
		c.msg.steer = ab.duration
		c.say("tree", { at = at, dir = look, left = ab.duration + 0.7, radius = r, width = ab.range })
		c.show({ pips = 0, of = ab.count })
		-- (it comes up under whoever stands there)
		c.after(0.12, function()
			local list = H.monstersIn(at, r)
			quiet(c, c.all, list, 0.14, at)
			for _, m in list do
				shove(m, at, 40)
			end
		end)
		local function fall(k: number, aim: any?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			-- (from its foot to where they aim; straight on, if that is behind them)
			local goal = if aim then H.aimPoint(aim, c.root.Position, T.facing(c), ab.range) else M.aimNow(c, ab.range)
			local way = V(goal.X - at.X, 0, goal.Z - at.Z)
			local dir = if way.Magnitude > 2 then way.Unit else T.facing(c)
			local len = math.max(10, H.clearDistance(at, dir, ab.range))
			c.say("fall", { at = at, to = at + dir * len, dir = dir, width = ab.width, radius = r, time = 0.5, k = chops })
			c.after(0.5, function()
				local list = H.along(at - dir * 2, dir, len + 2, ab.width)
				quiet(c, c.all, list, (0.42 + 0.12 * chops) * k, at)
				for _, m in list do
					H.stun(m, if small(m) then 1.1 else 0.3)
					H.slow(m, 0.5, 2)
				end
				c.say("crash", { at = at, to = at + dir * len, dir = dir, width = ab.width, k = chops, targets = T.spotsOf(list) })
			end)
			-- (and it lies there a moment, before it goes to leaves)
			c.after(2, function()
				c.say("gone", { at = at })
			end)
		end
		local function chop(aim: any?): boolean
			local now = os.clock()
			if over or now - last < 0.22 then
				return not over
			end
			last = now
			chops += 1
			c.show({ pips = chops, of = ab.count })
			local list = H.monstersIn(at, r * 1.4)
			quiet(c, c.all, list, 0.1, at, true)
			c.say("chop", { at = at, dir = flat(at - c.root.Position), k = chops, of = ab.count, radius = r * 1.4, targets = T.spotsOf(list) })
			if chops >= ab.count then
				c.after(0.12, function()
					fall(1, aim)
				end)
				return false
			end
			return true
		end
		c.onBlow(ab.duration, function(): boolean
			if not c.mine then
				chop()
			end
			return not over
		end)
		c.run(ab.duration, 0.25, function()
			return not over
		end, function(ok: boolean)
			if ok then
				fall(0.8, nil)
			end
		end)
		c.again(ab.duration - 0.1, "CHOP", chop)
	end

	-- ══ dome: a fortress that walks ══════════════════════════════════════════
	local dome = R.dome
	function R.dome(c, ab, form)
		if form ~= "fortress" then
			dome(c, ab, form)
			return
		end
		local r = ab.radius
		local pos = c.root.Position
		local over, taken = false, 0
		local met: { [any]: number }, times: { [any]: number } = {}, {}
		c.msg.steer = ab.duration
		-- (out with whoever stands inside; the great ones are only held up)
		local function out(m: any, share: number, light: boolean)
			local at, mp = c.root.Position, H.monsterPos(m)
			if not mp then
				return
			end
			quiet(c, c.hit, m, share, at, light)
			if small(m) and m.hum.Health > 0 then
				local way = if level(mp, at) > 0.5 then flat(mp - at) else T.facing(c)
				T.put(m, V(at.X, mp.Y, at.Z) + way * (r + 1.6 + (m.def.size or 1)))
			else
				H.slow(m, 0.45, 0.8)
			end
		end
		local first = H.monstersIn(pos, r)
		for _, m in first do
			out(m, 0.24, false)
			met[m] = os.clock() + 0.7
		end
		c.say("fort", { at = pos, dir = c.look, radius = r, left = ab.duration + 1, targets = T.spotsOf(first) })
		M.guardAll(c, friends(c, pos, r, true), ab.duration, function(m: any): number
			if over then
				return 1
			end
			if taken < ab.count then
				taken += 1
				c.show({ pips = taken, of = ab.count })
			end
			local at = c.root.Position
			c.say("block", { at = at, to = m and H.monsterPos(m) or at + T.facing(c) * r, radius = r, k = taken })
			return math.max(0.3, ab.guard)
		end)
		local function burst(k: number)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = c.root.Position
			local far = r * 2.2
			c.say("walls", { at = at, radius = far, k = taken, time = 0.3 })
			c.after(0.16, function()
				local list = H.monstersIn(at, far)
				quiet(c, c.all, list, (0.46 + 0.07 * taken) * k, at)
				for _, m in list do
					shove(m, at, 80)
				end
				c.say("fell", { at = at, radius = far, k = taken, targets = T.spotsOf(list) })
			end)
			c.after(1.1, function()
				c.say("gone", { at = at })
			end)
		end
		c.run(ab.duration, 0.15, function(_left: number, e: any)
			if over then
				return false
			end
			e.k = (e.k or 0) + 1
			local at, now, bumped = c.root.Position, os.clock(), {}
			for _, m in H.monstersIn(at, r + 0.6) do
				if (met[m] or 0) <= now then
					met[m] = now + 0.6
					times[m] = (times[m] or 0) + 1
					table.insert(bumped, m)
					out(m, if times[m] <= 4 then 0.1 else 0, true)
				end
			end
			local safe = {}
			if e.k % 3 == 0 then
				for _, f in friends(c, at, r + 1, false) do
					cover(f, math.max(0.42, ab.guard), 0.7)
					table.insert(safe, f)
				end
			end
			if #bumped > 0 then
				c.say("push", { at = at, radius = r, targets = T.spotsOf(bumped), healed = rootsOf(safe) })
			end
			return true
		end, function(ok: boolean)
			if ok then
				burst(0.8)
			end
		end)
		c.again(ab.duration - 0.2, "BURST", function()
			burst(1)
			return false
		end)
	end
end
