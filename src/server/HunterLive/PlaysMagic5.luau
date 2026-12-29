--[[
	PLAYS OF SHOT AND SPELL, ON THE SERVER: a third part (BitLeveling, ORIGINAL). Hunter/PlaysMagic5 says
	what each is. Installed by server/HunterLive/PlaysMagic with what that one and those before it made (M).

		tread      at a run: sound piles up in front of you; lances fly out on both sides
		bundle     tied together one by one, and dragged to you
		kindle     set alight; one that burns already blows up
		crossing   two notes: where their rings meet it grinds
		shove      pushed off, and called back into one heap
		weakspot   a light shows where to hit, and jumps on
		circler    a ring that circles one foe until you send it on
		taps       light on one, on the next; the third tap lights all of them
		kneel      point, and it kneels; up to three; then the sceptre falls
		turnover   a glass of sand over them: turned late, all of it falls at once

	S is server/HunterLive/PlaysBlades' own set (fly, limp, move ...).
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, S, flat, small = T.H, T.S, T.flat, T.small
	local V = Vector3.new
	local level, quiet, open, spots = M.level, M.quiet, M.open, M.spots
	local clock = os.clock

	-- the nearest of them to a spot, that `ok` lets through
	local function nearest(list: { any }, at: Vector3, ok: ((any, Vector3) -> boolean)?): any
		local best, bd = nil, math.huge
		for _, m in list do
			local mp = H.monsterPos(m)
			if mp and level(mp, at) < bd and (not ok or ok(m, mp)) then
				best, bd = m, level(mp, at)
			end
		end
		return best
	end
	M.nearestOf = nearest

	-- ══ tread: at a run ══════════════════════════════════════════════════════
	function R.tread(c, ab, form)
		local was = c.root.Position
		if form == "lances" then
			-- two lances at every few steps, one out of each side, seven times
			local took: { [any]: number } = {}
			local went, still, n = 1.5, 0, 0
			c.msg.steer = ab.duration + 0.2
			c.say("gale", { at = was, dir = c.look, left = ab.duration + 0.3, range = ab.range })
			c.run(ab.duration, 0.1, function()
				local me = c.root.Position
				local step = V(me.X - was.X, 0, me.Z - was.Z)
				was = me
				went, still = went + step.Magnitude, still + 0.1
				if went < 4 and still < 0.48 then
					return true
				end
				local running = went >= 4 or step.Magnitude > 0.4
				n += 1
				went, still = 0, 0
				local way = if step.Magnitude > 0.4 then flat(step) else T.facing(c)
				local near = H.monstersIn(me, ab.range)
				local from, ends, struck = {}, {}, {}
				local used, hurt = {}, {}
				for k = -1, 1, 2 do
					local side = V(-way.Z, 0, way.X) * k
					local at = me + side * 1.4
					-- (at whoever is on that side of you; else straight out, or, standing still, a little off your look)
					local m = nearest(near, me, function(o, mp)
						return not used[o] and (not running or flat(mp - me):Dot(side) > -0.15)
					end)
					local mp = m and H.monsterPos(m)
					if m then
						used[m] = true
					end
					local dir = if mp then flat(mp - at) elseif running then side else flat(way + side * 0.3)
					local len = H.clearDistance(at, dir, ab.range)
					for _, o in H.along(at, dir, len, ab.width) do
						-- (one of the two for each foe: they don't both go through the same one)
						if not hurt[o] then
							hurt[o] = true
							took[o] = (took[o] or 0) + 1
							c.hit(o, if took[o] == 1 then 0.3 else 0.14, at, took[o] > 1)
							if small(o) then
								H.push(o, at, { knock = 16 })
							end
							table.insert(struck, o)
						end
					end
					table.insert(from, at)
					table.insert(ends, at + dir * len)
				end
				c.say("lance", { at = me, dir = way, from = spots(from), ends = spots(ends), targets = T.spotsOf(struck), k = n })
				return n < 7
			end, function()
				c.say("gone", { at = c.root.Position })
			end)
			return
		end
		-- faster and faster; sound piles up; it breaks
		local k, tick_, over = 0, 0, false
		c.say("run", { at = was, dir = c.look, left = ab.duration + 0.2, radius = ab.radius })
		local function breaks()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local me = c.root.Position
			local r = ab.radius * (0.65 + 0.45 * k)
			local list = H.monstersIn(me, r)
			c.all(list, 0.5 + 0.65 * k, me)
			for i, m in list do
				local mp = H.monsterPos(m)
				if not mp then
					continue
				elseif not small(m) then
					H.slow(m, 0.6, 1 + 2 * k)
				elseif i <= 10 then
					-- (off their feet and away from you; they lie there reeling)
					local way = flat(mp - me)
					local free = H.clearDistance(mp, way, 6 + 13 * k)
					S.fly(c, m, mp + way * math.max(0, free - 1.4), 2 + 3 * k, 0.4 + 0.15 * k, nil, nil, 0.4 + 0.8 * k)
				else
					H.push(m, me, { knock = 34 + 34 * k })
				end
			end
			if k >= 1 then
				H.addBuff(c.player, { speed = 1.5 }, 1.5)
			end
			c.say("boom", { at = me, dir = T.facing(c), radius = r, k = k })
		end
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			local me = c.root.Position
			local fast = level(me, was) * 10
			was = me
			local before = k
			k = math.clamp(k + (if fast > 7 then 0.1 / 1.7 else -0.05), 0, 1)
			H.addBuff(c.player, { speed = 1.2 + 0.7 * k }, 0.3)
			c.show({ fill = k })
			tick_ += 1
			if tick_ % 3 == 0 and k > 0.05 then
				c.say("pile", { at = me, dir = T.facing(c), k = k })
			end
			if k >= 1 and before < 1 then
				c.say("full", { at = me, dir = T.facing(c), radius = ab.radius })
			end
			return true
		end, function(ok: boolean)
			if ok then
				breaks()
			end
		end)
		c.again(ab.duration - 0.05, "BREAK IT", function()
			breaks()
		end)
	end

	-- ══ bundle: tied together ════════════════════════════════════════════════
	function R.bundle(c, ab, _form)
		local pos = c.root.Position
		local first = T.picked(c, c.aim, ab.range)
		local at = first and H.monsterPos(first) or M.aimed(c, c.aim, ab.range)
		local time = math.clamp(level(pos, at) / 90, 0.08, 0.4)
		c.say("throw", { at = pos, to = at, dir = flat(at - pos), time = time })
		if not first then
			return
		end
		local tied: { any }, seat: { [any]: Vector3 } = {}, {}
		local over = false
		local t0 = 0
		local function alive(): { any }
			local out = {}
			for _, m in tied do
				if m.hum.Health > 0 and H.monsterPos(m) then
					table.insert(out, m)
				end
			end
			return out
		end
		local function tie(m: any)
			local from = H.monsterPos(m)
			if not from then
				return
			end
			local n = #tied
			table.insert(tied, m)
			c.hit(m, 0.36, pos)
			for i = 1, n do
				c.hit(tied[i], 0.05, from, true) -- (it bumps into them)
			end
			if n > 0 and small(m) then
				local a = n * 2.1
				seat[m] = V(math.cos(a), 0, math.sin(a)) * 2.6
				S.fly(c, m, V(at.X + seat[m].X, from.Y, at.Z + seat[m].Z), 1.6, 0.2)
			end
			H.stun(m, if small(m) then 1.2 else 0.4)
			c.say("tie", { at = at, to = from, targets = T.spotsOf(alive()), k = #tied, left = ab.duration })
		end
		c.after(time, function()
			if first.hum.Health <= 0 or not H.monsterPos(first) then
				return
			end
			at = H.monsterPos(first)
			tie(first)
			local nextT = 0.34
			c.run(ab.duration, 0.1, function()
				if over then
					return false
				end
				t0 += 0.1
				at = H.monsterPos(first) or at
				for _, m in tied do
					if m.hum.Health > 0 then
						if small(m) then
							H.stun(m, 0.3)
						else
							H.slow(m, 0.5, 0.3)
						end
					end
				end
				if t0 >= nextT and #tied < 5 then
					nextT += 0.34
					local near = nearest(H.monstersIn(at, ab.radius), at, function(o)
						return not table.find(tied, o)
					end)
					if near then
						tie(near)
					end
				end
				return true
			end, function(ok: boolean)
				if ok and not over then
					over = true
					c.stopWaiting()
					-- (let be, the cord only snaps tight)
					local list = alive()
					c.all(list, 0.34, at)
					c.say("snap", { at = at, targets = T.spotsOf(list), radius = 5 })
				end
			end)
			c.again(ab.duration - 0.05, "DRAG THEM", function()
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local list = alive()
				local me = c.root.Position
				local dest = me + T.facing(c) * 5
				local far = 0.34
				for i, m in list do
					local mp = H.monsterPos(m)
					if small(m) and mp then
						local o = if i == 1 then V(0, 0, 0) else (seat[m] or V(1, 0, 0)) * 0.8
						S.fly(c, m, V(dest.X + o.X, mp.Y, dest.Z + o.Z), 2.4, far, nil, nil, 0.7)
					end
				end
				c.say("drag", { at = at, to = dest, targets = T.spotsOf(list), time = far })
				c.after(far + 0.02, function()
					local still = {}
					for _, m in list do
						if m.hum.Health > 0 and H.monsterPos(m) then
							table.insert(still, m)
						end
					end
					c.all(still, 0.44 + 0.07 * math.min(3, #still - 1), dest)
					for _, m in still do
						if not small(m) then
							open(m, 1.12, 3)
						end
					end
					c.say("slam", { at = if #still > 0 and not small(still[1]) then H.monsterPos(still[1]) or dest else dest, targets = T.spotsOf(still), radius = 6, k = math.max(1, #still) })
				end)
			end)
		end)
	end

	-- ══ kindle: set alight ═══════════════════════════════════════════════════
	local function burns(m: any): boolean
		return m.burning ~= nil and m.burning.untilT > clock()
	end
	function R.kindle(c, ab, _form)
		local pos = c.root.Position
		local to = c.smartAim(ab.range, ab.splash)
		local dir = flat(to - pos)
		local far = math.min(level(to, pos), H.clearDistance(pos, dir, ab.range))
		-- (it bursts on the first one it touches)
		local hit = nearest(H.along(pos, dir, far, 1.4), pos)
		local hp = hit and H.monsterPos(hit)
		local at = if hp then V(hp.X, pos.Y, hp.Z) else pos + dir * far
		local time = math.clamp(level(at, pos) / ab.speed, 0.05, 1)
		c.say("ball", { at = pos, to = at, dir = dir, time = time })
		c.after(time, function()
			local list = H.monstersIn(at, ab.splash)
			local hot = {}
			for _, m in list do
				if burns(m) and #hot < 4 then
					table.insert(hot, m)
				end
			end
			c.all(list, 0.72, at)
			local function light(m: any)
				if m.hum.Health > 0 then
					H.burn(m, c.dmg * 0.045, c.player, c.life, "fire")
				end
			end
			c.say("burst", { at = at, radius = ab.splash, targets = T.spotsOf(list) })
			if #hot == 0 then
				for _, m in list do
					light(m)
				end
				return
			end
			-- (they burned already: they go up, and light the others)
			c.after(0.1, function()
				local wide = ab.splash * 1.75
				local lit: { [any]: boolean } = {}
				for _, m in hot do
					local mp = H.monsterPos(m) or at
					if m.burning then
						m.burning.untilT = 0
					end
					c.hit(m, 0.42, mp)
					for _, o in H.monstersIn(mp, wide) do
						if not lit[o] and not table.find(hot, o) then
							lit[o] = true
							c.hit(o, 0.32, mp)
							light(o)
						end
					end
				end
				local others = {}
				for o in lit do
					table.insert(others, o)
				end
				c.say("blow", { at = H.monsterPos(hot[1]) or at, radius = wide, targets = T.spotsOf(others), k = #hot })
			end)
		end)
	end

	-- ══ crossing: where they meet ════════════════════════════════════════════
	function R.crossing(c, ab, _form)
		local pos = c.root.Position
		local m = T.picked(c, c.aim, ab.range)
		local mp = m and H.monsterPos(m)
		-- (the other note stands as far behind them as you stand before them)
		local dir = if mp then flat(mp - pos) else flat(M.aimed(c, c.aim, ab.range) - pos)
		local far = H.clearDistance(pos, dir, if mp then math.clamp(level(mp, pos) * 2, 16, ab.range) else ab.range * 0.7)
		local note = pos + dir * far
		local speed = 36
		c.say("note", { at = pos, to = note, dir = dir, left = ab.duration + 0.5 })
		for i = 1, 3 do
			c.after(0.2 + (i - 1) * 0.85, function()
				if not c.fine() then
					return
				end
				local me = c.root.Position
				local apart = level(me, note)
				local r = math.max(ab.radius, apart * 0.5 + 7)
				local time = math.clamp(apart * 0.5 / speed, 0.12, 0.6)
				c.say("ring", { at = me, to = note, radius = r, time = time, k = i })
				c.after(time, function()
					local grind, brushed = {}, {}
					local seen = {}
					for _, from in { me, note } do
						for _, o in H.monstersIn(from, r) do
							local p = H.monsterPos(o)
							if p and not seen[o] then
								seen[o] = true
								local a, b = level(p, me), level(p, note)
								-- (as far from the one as from the other, near enough: both rings are there at once)
								if math.abs(a - b) < 6.5 + (o.def.size or 1) and a < r + 2 and b < r + 2 then
									table.insert(grind, o)
								else
									table.insert(brushed, o)
								end
							end
						end
					end
					c.all(grind, 0.38, note)
					c.all(brushed, 0.16, note, true)
					for _, o in grind do
						o.weakUntil, o.weakMult = clock() + 4, math.min(if (o.weakUntil or 0) > clock() then o.weakMult or 1 else 1, 0.7)
						H.slow(o, 0.5, 0.8)
					end
					c.say("grind", { at = (me + note) / 2, dir = flat(note - me), targets = T.spotsOf(grind), radius = math.sqrt(math.max(16, r * r - apart * apart / 4)), k = i })
				end)
			end)
		end
	end

	-- ══ shove: push and pull ═════════════════════════════════════════════════
	function R.shove(c, ab, _form)
		local pos, look = c.root.Position, c.look
		local list = T.cone(pos, look, ab.range, 0.35)
		local flung: { any } = {}
		local over = false
		-- (one bump for each of them, however many it flies into)
		local bumped: { [any]: boolean } = {}
		local function bump(m: any, share: number, at: Vector3)
			if not bumped[m] then
				bumped[m] = true
				c.hit(m, share, at, true)
			end
		end
		c.say("push", { at = pos, dir = look, range = ab.range, targets = T.spotsOf(list) })
		for i, m in list do
			local mp = H.monsterPos(m)
			if not mp then
				continue
			end
			c.hit(m, 0.5, pos)
			table.insert(flung, m)
			if not small(m) then
				H.slow(m, 0.5, 1.5)
				open(m, 1.12, 3)
			elseif i <= 10 then
				local way = flat(flat(mp - pos) + look * 0.7)
				local free = H.clearDistance(mp, way, 17)
				local wall = free < 15.5
				local met = false
				S.fly(c, m, mp + way * math.max(0, free - 1.6), 3, 0.42, function(o: any, at: Vector3)
					if not met then
						met = true
						bump(o, 0.14, at)
						bump(m, 0.14, at)
						c.say("bump", { at = at })
					end
				end, function(at: Vector3)
					if wall then
						bump(m, 0.25, at)
						H.stun(m, 0.8)
						c.say("bump", { at = at, k = 2 })
					end
				end)
			end
		end
		c.again(ab.duration, "PULL BACK", function()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local me = c.root.Position
			local dest = me + T.facing(c) * 6
			local come = {}
			for i, m in flung do
				local mp = m.hum.Health > 0 and H.monsterPos(m)
				if mp then
					table.insert(come, m)
					if small(m) and i <= 10 then
						local a = i * 2.4
						local o = V(math.cos(a), 0, math.sin(a)) * (if i == 1 then 0 else 1.9)
						S.fly(c, m, V(dest.X + o.X, mp.Y, dest.Z + o.Z), 3.4, 0.36, nil, nil, 0.7)
					end
				end
			end
			c.say("pull", { at = me, to = dest, dir = T.facing(c), targets = T.spotsOf(come), time = 0.36 })
			c.after(0.38, function()
				local heap = {}
				for _, m in come do
					if m.hum.Health > 0 and H.monsterPos(m) then
						table.insert(heap, m)
					end
				end
				c.all(heap, 0.48 + 0.05 * math.min(4, math.max(0, #heap - 1)), dest)
				c.say("heap", { at = dest, radius = ab.radius, targets = T.spotsOf(heap), k = math.max(1, #heap) })
			end)
		end)
	end

	-- ══ weakspot: a light shows where ════════════════════════════════════════
	function R.weakspot(c, ab, _form)
		local pos = c.root.Position
		local most = 5
		local lit: any, last_: any, n, since, over = nil, nil, 0, 0, false
		local struck: { [any]: number } = {}
		local all = H.monstersIn(pos, ab.radius)
		for _, m in all do
			H.slow(m, 0.45, 4)
			c.hit(m, 0.16, pos, true)
		end
		if ab.buff then
			H.addBuff(c.player, ab.buff, ab.duration)
		end
		c.say("open", { at = pos, dir = c.look, radius = ab.radius, left = ab.duration + 0.2, targets = T.spotsOf(all) })
		local function jump()
			local me = c.root.Position
			local around = H.monstersIn(me, ab.radius)
			local was = lit or last_
			-- (it burns where it rested, a little: hitting it yourself is worth twice that)
			if lit and lit.hum.Health > 0 and since >= 1.5 then
				quiet(c, c.hit, lit, 0.11, me, true)
			end
			local best, score = nil, math.huge
			for _, m in around do
				local mp = H.monsterPos(m)
				-- (one you can reach: ahead of you, near, and one you haven't struck yet before one you have)
				if mp then
					local s = level(mp, me) * (if flat(mp - me):Dot(T.facing(c)) > 0.2 then 1 else 1.5) + (if m == was then 40 else 0) + (struck[m] or 0) * 14
					if s < score then
						best, score = m, s
					end
				end
			end
			lit, since = best, 0
			if best then
				c.say("lit", { at = if was and was ~= best then H.monsterPos(was) or me else me, to = H.monsterPos(best), k = n, left = 1.9 })
			end
		end
		c.after(0.2, function()
			if c.fine() then
				jump()
			end
		end)
		c.onBlow(ab.duration, function(m: any)
			if over then
				return false
			end
			if m == lit and not c.mine then
				n += 1
				local at = H.monsterPos(m) or pos
				lit, last_ = nil, m
				struck[m] = (struck[m] or 0) + 1
				quiet(c, c.hit, m, 0.21, c.root.Position)
				open(m, 1.08, 2)
				c.say("found", { at = at, dir = flat(at - c.root.Position), k = n })
				c.show({ pips = most - n, of = most })
				c.after(0.22, function()
					if not over and n < most and c.fine() then
						jump()
					end
				end)
			end
			return n < most
		end)
		c.run(ab.duration, 0.2, function()
			since += 0.2
			if n >= most then
				return false
			end
			if since >= 1.7 or (lit and lit.hum.Health <= 0) then
				jump()
			end
			return true
		end, function()
			over = true
			c.say("gone", { at = c.root.Position })
		end)
	end

	-- ══ circler: round and round ═════════════════════════════════════════════
	function R.circler(c, ab, _form)
		local pos = c.root.Position
		local on = T.picked(c, c.aim, ab.range)
		local at = pos
		local took: { [any]: number } = {}
		local sends, left, over, flying = 0, 0, false, false
		local home
		-- (never more than all it is worth on one, however often you send it round)
		local function cut(m: any, share: number)
			local had = took[m] or 0
			share = math.min(if had > 0.8 then share * 0.5 else share, 1.2 - had)
			took[m] = had + math.max(0, share)
			c.hit(m, share, at, had > 0)
		end
		local function goTo(m: any, share: number)
			local mp = m and H.monsterPos(m)
			if not mp then
				home()
				return
			end
			on, flying = m, true
			local time = math.clamp(level(at, mp) / 75, 0.07, 0.6)
			c.say("go", { at = at, to = mp, dir = flat(mp - at), time = time, k = sends })
			c.after(time, function()
				flying = false
				at = H.monsterPos(m) or mp
				left = 1.7
				cut(m, share)
				c.say("round", { at = at, left = left + 0.4, k = sends })
			end)
		end
		function home()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local me = c.root.Position
			local time = math.clamp(level(at, me) / 75, 0.1, 0.6)
			for _, m in M.between(at, me, 2.2) do
				cut(m, 0.12)
			end
			c.say("back", { at = at, to = me, time = time })
		end
		if not on then
			local to = M.aimed(c, c.aim, ab.range)
			for _, m in M.between(pos, to, 2.2) do
				cut(m, 0.4)
			end
			c.say("go", { at = pos, to = to, dir = flat(to - pos), time = 0.4, k = 0 })
			c.after(0.42, function()
				at = to
				home()
			end)
			return
		end
		goTo(on, 0.3)
		local k = 0
		c.run(7, 0.1, function()
			if over then
				return false
			elseif flying then
				return true
			end
			k += 1
			left -= 0.1
			at = H.monsterPos(on) or at
			if on.hum.Health <= 0 or left <= 0 then
				-- (dead under it: on to the next by itself)
				local nxt = on.hum.Health <= 0 and nearest(H.monstersIn(at, ab.radius), at)
				if nxt then
					goTo(nxt, 0.22)
				else
					home()
				end
			elseif k % 3 == 0 then
				cut(on, 0.13)
				c.say("cut", { at = at })
			end
			return not over
		end, function(ok: boolean)
			if ok then
				home()
			end
		end)
		c.again(6, "SEND IT ON", function()
			if over then
				return false
			end
			if not flying then
				sends += 1
				local near = H.monstersIn(at, ab.radius)
				-- (one it hasn't been to yet, before one it has)
				local nxt = nearest(near, at, function(m)
					return m ~= on and not took[m]
				end) or nearest(near, at, function(m)
					return m ~= on
				end)
				goTo(nxt or on, 0.26)
			end
			return sends < 4 and not over
		end)
	end

	-- ══ taps: the third lights all of them ═══════════════════════════════════
	local tapped: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
	function R.taps(c, ab, _form)
		local pos = c.root.Position
		local s = tapped[c.player]
		if not s or clock() > s.untilT then
			s = { n = 0, list = {} }
			tapped[c.player] = s
		end
		s.n += 1
		s.untilT = clock() + ab.duration
		local n = s.n
		local near = H.monstersIn(pos, ab.range)
		-- (one that has no light over it yet, before one that has)
		local m = nearest(near, pos, function(o)
			return not table.find(s.list, o)
		end) or nearest(near, pos)
		local mp = m and H.monsterPos(m)
		c.say("tap", { at = pos, to = mp or nil, dir = c.look, k = n })
		if m then
			c.after(0.14, function()
				local at = H.monsterPos(m) or mp
				c.hit(m, 0.85, at)
				if small(m) then
					H.stun(m, 0.3)
				end
				if not table.find(s.list, m) then
					table.insert(s.list, m)
				end
				c.say("light", { at = at, k = n, left = if n >= 3 then 0.5 else ab.duration })
			end)
		end
		if n >= 3 then
			tapped[c.player] = nil
			c.after(0.5, function()
				local all = {}
				for _, o in s.list do
					if o.hum.Health > 0 and H.monsterPos(o) then
						table.insert(all, o)
					end
				end
				c.all(all, 0.5)
				c.say("chord", { at = c.root.Position, targets = T.spotsOf(all), radius = ab.radius, k = #all })
			end)
		end
		c.show({ pips = n % 3, of = 3 })
	end

	-- ══ kneel: point, and it kneels ══════════════════════════════════════════
	function R.kneel(c, ab, _form)
		local down: { any } = {}
		local over, since = false, 0
		local most = if c.slot == "G" then 6 else 3 -- (an ultimate brings twice as many to their knees)
		c.say("raise", { at = c.root.Position, dir = c.look, left = ab.duration + 0.5, range = ab.range })
		local function kneels(m: any)
			if small(m) then
				H.stun(m, 0.35)
			else
				H.slow(m, 0.35, 0.4) -- (a boss doesn't kneel: it bends under the weight)
			end
		end
		local function point(aim: any): boolean
			local me = c.root.Position
			local to = M.aimed(c, aim, ab.range)
			local m = nearest(H.monstersIn(me, ab.range), to, function(o)
				return not table.find(down, o)
			end)
			local mp = m and H.monsterPos(m)
			if not m or not mp then
				return false
			end
			table.insert(down, m)
			since = 0
			c.hit(m, 0.3, me)
			kneels(m)
			M.sink(m, 1.2)
			if not small(m) then
				open(m, 1.12, 3)
			end
			c.say("kneel", { at = me, to = mp, dir = flat(mp - me), k = #down, left = ab.duration })
			return true
		end
		local function falls()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local list, mid = {}, Vector3.zero
			for _, m in down do
				local mp = m.hum.Health > 0 and H.monsterPos(m)
				if mp then
					table.insert(list, m)
					mid += mp
				end
			end
			local at = if #list > 0 then mid / #list else M.aimNow(c, ab.range)
			local wide = ab.radius
			for _, m in list do
				kneels(m)
				wide = math.max(wide, level(H.monsterPos(m) or at, at) + 3)
			end
			c.say("fall", { at = at, dir = T.facing(c), radius = wide, time = 0.36, targets = T.spotsOf(list) })
			c.after(0.36, function()
				local hit = {}
				for _, m in down do
					M.sink(m, 0)
					if m.hum.Health > 0 and H.monsterPos(m) then
						table.insert(hit, m)
					end
				end
				c.all(hit, 0.72 + 0.08 * math.clamp(#down - 1, 0, 3), at)
				for _, m in hit do
					if small(m) then
						H.stun(m, 0.5)
					end
				end
				c.say("crash", { at = at, dir = T.facing(c), radius = wide, targets = T.spotsOf(hit), k = math.max(1, #down) })
			end)
		end
		local any = point(c.aim)
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			since += 0.1
			for _, m in down do
				if m.hum.Health > 0 then
					kneels(m)
				end
			end
			if since >= (if #down >= most or not any then 0.4 else 1.15) then
				falls()
				return false
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				falls()
			elseif not over then
				for _, m in down do
					M.sink(m, 0)
				end
			end
		end)
		if any then
			c.again(ab.duration, "POINT", function(aim: any)
				if over then
					return false
				elseif not point(aim) then
					falls()
					return false
				end
				return #down < most
			end)
		end
	end

	-- ══ turnover: a glass of sand ════════════════════════════════════════════
	function R.turnover(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius)
		local ran, over = 0, false
		local deep: { [any]: boolean } = {}
		local ticks = 0
		local function up()
			for m in deep do
				M.sink(m, 0)
			end
			table.clear(deep)
		end
		c.say("stand", { at = at, radius = ab.radius, left = ab.duration + 0.3, time = ab.duration })
		c.run(ab.duration + 0.05, 0.4, function()
			if over then
				return false
			end
			ticks += 1
			ran = math.min(1, ticks * 0.4 / ab.duration)
			local list = H.monstersIn(at, ab.radius)
			for _, m in list do
				c.hit(m, 0.13, at, true)
				H.slow(m, 0.65 - 0.35 * ran, 0.6)
				if small(m) then
					deep[m] = true
					M.sink(m, 0.4 + 1.3 * ran)
				end
			end
			c.say("sand", { at = at, k = ran, targets = T.spotsOf(list) })
			return true
		end, function()
			if not over then
				over = true
				up()
				c.stopWaiting()
				c.say("gone", { at = at })
			end
		end)
		c.again(ab.duration, "TURN IT", function()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local k = ran
			for m in deep do
				H.stun(m, 0.5)
			end
			c.say("turn", { at = at, k = k, radius = ab.radius, time = 0.32 })
			c.after(0.32, function()
				up()
				local list = H.monstersIn(at, ab.radius)
				c.all(list, 0.42 + 0.22 * k, at)
				for _, m in list do
					if small(m) then
						H.stun(m, 0.3 + 0.8 * k)
					end
				end
				c.say("burst", { at = at, k = k, radius = ab.radius, targets = T.spotsOf(list) })
			end)
		end)
	end
end
