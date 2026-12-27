--[[
	PLAYS OF BLADE AND BODY, ON THE SERVER, the fifth part (BitLeveling, ORIGINAL): more hands than two.
	Installed by server/HunterLive/PlaysBlades with its own tools (S).
	arsenal, pincer, boost, relay, copycat, giant, and thread's second form (loop).
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, S: any)
	local H, flat, turn, small, facing = T.H, T.flat, T.turn, T.small, T.facing
	local V = Vector3.new
	local CONTACT = S.CONTACT
	local function flatFar(a: Vector3, b: Vector3): number
		return V(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- whoever is with you: another Hunter first, then one of your companions
	local function friend(c, near: Vector3, range: number): (any, Vector3?)
		local best, bestD, at = nil, range, nil
		for _, o in H.playersIn(near, range) do
			if o.player and o.player ~= c.player and o.root then
				local d = flatFar(o.root.Position, near)
				if d < bestD then
					best, bestD, at = o, d, o.root.Position
				end
			end
		end
		return best, at
	end

	-- ══ four weapons, one key ════════════════════════════════════════════════
	-- 1 a sword's arc ahead, 2 an axe all round, 3 a spear's long line, 4 a hammer where you aim: each has
	-- its own best place to stand. four: in this order, a press each (one you leave out comes by itself,
	-- weaker). last: they turn over your head; the one on top as you press strikes, and strikes twice
	local NAMES = { "SWORD", "AXE", "SPEAR", "HAMMER" }
	local function weapon(c, ab, i: number, aim: any, share: number, key: number)
		local pos, dir = c.root.Position, T.toward(c, aim)
		local at = pos
		if i == 4 then
			at = H.aimPoint(aim, pos, dir, ab.range)
			local near = T.nearest(at, 6)
			at = near and H.monsterPos(near) or at
			if flatFar(at, pos) > 1 then
				dir = flat(at - pos)
			end
		end
		c.say("strike", { at = pos, to = at, dir = dir, k = i, of = key, radius = ab.radius, time = CONTACT })
		c.after(CONTACT, function()
			local list
			if i == 1 then
				list = T.cone(pos, dir, ab.radius + 3, 0.05)
			elseif i == 2 then
				list = H.monstersIn(pos, ab.radius)
			elseif i == 3 then
				list = H.along(pos, dir, ab.range + 6, 2.6)
			else
				list = H.monstersIn(at, 7)
			end
			for _, m in list do
				c.hit(m, share, if i == 4 then at else pos, key > 1)
				if small(m) then
					if i == 3 then
						H.push(m, pos, { knock = 34 })
					elseif i == 4 then
						H.stun(m, 0.9)
					end
				elseif i == 4 then
					S.open(m, 0.1, 3)
				end
			end
		end)
	end
	function R.arsenal(c, ab, form)
		if form == "last" then
			local t0, over = os.clock(), false
			local TURN = 0.55
			c.msg.steer = ab.duration
			c.say("wheel", { at = c.root.Position, left = ab.duration, time = TURN })
			local function pick(aim: any, byItself: boolean?)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				-- (what you saw on top as you pressed: the picture is a few hundredths behind)
				local i = if byItself then 4 else math.floor(math.max(0, os.clock() - t0 - 0.06) / TURN) % 4 + 1
				c.say("picked", { at = c.root.Position, k = i })
				weapon(c, ab, i, aim, if byItself then 0.62 else 0.54, 1)
				if not byItself then
					c.after(0.42, function()
						weapon(c, ab, i, nil, 0.54, 2)
					end)
				end
			end
			c.again(ab.duration, "THIS ONE", function(aim)
				pick(aim)
			end)
			c.after(ab.duration, function()
				pick(nil, true)
			end)
			return
		end
		local n = 0
		local step: any
		function step(aim: any, byItself: boolean?)
			n += 1
			local mine = n
			weapon(c, ab, mine, aim, if byItself then 0.15 elseif mine == 1 then 0.28 else 0.27, mine)
			if mine >= 4 then
				return
			end
			c.again(1.3, NAMES[mine + 1], function(a)
				step(a)
			end)
			c.show({ pips = 4 - mine, of = 4, word = NAMES[mine + 1] })
			c.after(1.3, function()
				if n == mine then
					step(nil, true)
				end
			end)
		end
		step(c.aim)
	end

	-- ══ from both sides ══════════════════════════════════════════════════════
	-- two of you come running in from left and right and cross where you aim. Press as they meet: you're the
	-- third, straight through the middle
	function R.pincer(c, ab, _form)
		local pos = c.root.Position
		local at = c.smartAim(ab.range, ab.radius)
		local dir = if flatFar(at, pos) > 1 then flat(at - pos) else c.look
		local sideways = V(-dir.Z, 0, dir.X)
		local T0 = 0.75
		local WIDE = 17
		local t0 = os.clock()
		local over = false
		c.say("run", { at = at, to = pos, dir = dir, radius = WIDE, time = T0 })
		c.after(T0, function()
			local list = H.monstersIn(at, ab.radius)
			c.say("meet", { at = at, dir = dir, radius = ab.radius, targets = T.spotsOf(list) })
			for i, m in list do
				c.hit(m, 0.62, at + sideways * (if i % 2 == 0 then 8 else -8))
				if small(m) then
					H.stun(m, 0.8)
				else
					S.open(m, 0.08, 3)
				end
			end
		end)
		local function third(aim: any)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local off = os.clock() - t0 - T0
			-- (right as they cross: all of it; too soon or too late you go through alone)
			local good = off > -0.24 and off < 0.4
			local wait = if off < -0.1 then math.min(0.22, -off - 0.1) else 0
			local from = c.root.Position
			local want = H.aimPoint(aim, from, T.toward(c, aim), ab.range)
			local to = if flatFar(want, at) < ab.radius * 2 then at else want
			local way = if flatFar(to, from) > 1 then flat(to - from) else c.look
			local far = math.min(flatFar(to, from) + 7, ab.range + 7)
			c.say("third", { at = from, to = from + way * far, dir = way, time = 0.16 + wait, k = if good then 1 else 0 })
			S.untouchable(c, 0.4 + wait)
			c.after(wait, function()
				local dest = T.go(c, from + way * far, way)
				c.after(0.12, function()
					for _, m in H.along(from, way, flatFar(dest, from) + 2, 3.6) do
						c.hit(m, if good then 0.62 else 0.3, from)
						if small(m) then
							H.push(m, from, { launch = good, knock = 20 })
						elseif good then
							S.open(m, 0.12, 3)
						end
					end
				end)
			end)
		end
		c.again(T0 + 0.75, "NOW", third)
		c.after(T0 + 0.8, function()
			over = true
			c.say("gone", { at = at })
		end)
	end

	-- ══ a leg up ═════════════════════════════════════════════════════════════
	-- hands together, and your double flies up and comes down where you aimed. Press while it hangs up there:
	-- you leap after it and land beside it. A friend by you is thrown up too: faster and stronger for a
	-- while, and yours lands twice as wide
	function R.boost(c, ab, _form)
		local pos = c.root.Position
		local at = c.smartAim(ab.range, ab.radius)
		local mate, mateAt = friend(c, pos, 16)
		local AIR = 0.8
		local over = false
		local wide = ab.radius * (if mate then 1.35 else 1)
		c.say("throw", { at = pos, to = at, dir = if flatFar(at, pos) > 1 then flat(at - pos) else c.look, time = AIR, radius = wide, k = if mate then 1 else 0, targets = if mateAt then { T.v3t(mateAt) } else {} })
		if mate then
			H.addBuff(mate.player, { dmg = 1.15, speed = 1.3 }, 6)
			H.tell(mate.player, { fx = "playMove", kind = "spring", up = 46 })
		end
		H.addBuff(c.player, { dmg = 1.08, speed = 1.15 }, 5)
		c.after(AIR, function()
			c.say("land", { at = at, radius = wide, k = if mate then 1 else 0 })
			for _, m in H.monstersIn(at, wide) do
				c.hit(m, 0.62, at)
				if small(m) then
					H.push(m, at, { knock = 24 })
				else
					S.open(m, 0.08, 3)
				end
			end
		end)
		c.again(AIR + 0.5, "AFTER IT", function(aim)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local from = c.root.Position
			local want = H.aimPoint(aim, from, T.toward(c, aim), ab.range)
			local to = if flatFar(want, at) < wide * 1.5 then at - flat(at - from) * 3 else want
			local dir = if flatFar(to, from) > 1 then flat(to - from) else c.look
			local far = S.way(from, dir, math.min(flatFar(to, from), ab.range))
			local dest = from + dir * far
			S.untouchable(c, 0.4)
			c.say("leap", { at = from, to = V(dest.X, c.floorY, dest.Z), dir = dir, time = 0.32, radius = ab.radius })
			c.after(0.32, function()
				c.ch:PivotTo(CFrame.lookAt(dest, dest + dir))
				for _, m in H.monstersIn(dest, ab.radius) do
					c.hit(m, 0.5, dest)
					if small(m) then
						H.push(m, dest, { knock = 30 })
					end
				end
			end)
		end)
	end

	-- ══ there and back ═══════════════════════════════════════════════════════
	-- a spark flies between you and your friend (alone: between you and your weapon, left standing) through
	-- everything between you. It comes back to you: catch it with a press and it flies again, bigger. So it's
	-- where you stand that aims it
	function R.relay(c, ab, _form)
		local pos = c.root.Position
		local aim = H.aimPoint(c.aim, pos, c.look, ab.range)
		local mate = friend(c, aim, 12) or friend(c, pos, ab.range)
		local post = aim
		if not mate then
			local dir = if flatFar(aim, pos) > 1 then flat(aim - pos) else c.look
			post = pos + dir * S.way(pos, dir, math.clamp(flatFar(aim, pos), 9, ab.range))
		end
		local function other(): Vector3
			if mate and mate.root and mate.root.Parent then
				return mate.root.Position
			end
			return post
		end
		local SPEED, MOST = 46, 5
		local n, over = 0, false
		local took: { [any]: number } = {}
		c.say("plant", { at = other(), to = pos, left = 12, k = if mate then 1 else 0 })
		local fly: any
		local function finish(at: Vector3, share: number, r: number)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("burst", { at = at, radius = r, k = n })
			for _, m in H.monstersIn(at, r) do
				local s = math.min(share, 1.3 - (took[m] or 0))
				if s > 0.02 then
					c.hit(m, s, at)
					if small(m) then
						H.push(m, at, { knock = 26 })
					end
				end
			end
			c.say("gone", { at = at })
		end
		-- (out: from you to there; back: from there to you)
		function fly(outward: boolean)
			if over then
				return
			end
			local a = if outward then c.root.Position else other()
			local b = if outward then other() else c.root.Position
			local time = math.max(0.16, flatFar(a, b) / SPEED)
			c.say("fly", { at = a, to = b, time = time, k = n, of = MOST, ["back"] = nil })
			local last = a
			local t0 = os.clock()
			c.run(time + 0.2, 0.05, function()
				if over then
					return false
				end
				local k = math.min(1, (os.clock() - t0) / time)
				-- (it keeps after whoever it flies to)
				local goal = if outward then other() else c.root.Position
				local now = a:Lerp(goal, k)
				if flatFar(now, last) > 0.2 then
					local way = flat(now - last)
					for _, m in H.along(last - way, way, flatFar(now, last) + 1.5, 2.2 + 0.35 * n) do
						local s = math.min(0.2 + 0.03 * n, 1.16 - (took[m] or 0))
						if s > 0.02 and (took[m] == nil or os.clock() - (m._relayT or 0) > 0.3) then
							m._relayT = os.clock()
							took[m] = (took[m] or 0) + s
							c.hit(m, s, last, n > 0)
						end
					end
				end
				last = now
				return k < 1
			end, function(ok: boolean)
				if not ok or over then
					return
				end
				if outward then
					c.say("turn", { at = other(), k = n })
					fly(false)
					return
				end
				-- (it's here: catch it)
				local mine = n
				c.say("here", { at = c.root.Position, k = n, time = 0.5 })
				c.after(0.42, function()
					if not over and n == mine then
						finish(c.root.Position, 0.24, 8)
					end
				end)
			end)
			if not outward then
				-- (a press a little early counts)
				local early = math.max(0, time - 0.28)
				c.after(early, function()
					if over then
						return
					end
					c.again(0.28 + 0.42, "CATCH", function()
						if over then
							return
						end
						n += 1
						c.stopWaiting()
						c.say("caught", { at = c.root.Position, k = n })
						if n >= MOST then
							finish(c.root.Position, 0.4, 13)
						else
							c.after(0.06, function()
								fly(true)
							end)
						end
					end)
				end)
			end
		end
		c.after(0.2, function()
			fly(true)
		end)
	end

	-- ══ what they did to you ═════════════════════════════════════════════════
	-- the first blow you take is halved, and you have learned it: press, and it's theirs. A small foe's
	-- swing, a big one's slam, a shot from afar: each comes back as what it was
	function R.copycat(c, ab, _form)
		local over, had = false, nil :: any
		local who: any = nil
		c.say("watch", { at = c.root.Position, left = ab.duration })
		c.onStruck(ab.duration, function(m: any, amount: number): number
			if over or had then
				return amount
			end
			local mp = m and H.monsterPos(m)
			who = m
			had = if not mp then "swing" elseif flatFar(mp, c.root.Position) > 13 + (m.def.size or 1) * 2 then "shot" elseif (m.def.size or 1) > 1.8 then "slam" else "swing"
			c.say("learn", { at = c.root.Position, to = mp or c.root.Position, k = if had == "shot" then 3 elseif had == "slam" then 2 else 1, left = 6 })
			c.show({ fill = 1, word = if had == "shot" then "SHOOT" elseif had == "slam" then "SLAM" else "SWING" })
			return amount * 0.5
		end)
		local function give(aim: any, byItself: boolean?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local pos = c.root.Position
			local dir = T.toward(c, aim)
			local back = who and S.alive(who) and H.monsterPos(who)
			if byItself and back then
				dir = flat(back - pos)
			end
			local share = (if had then 1 else 0.76) * (if byItself then 0.75 else 1)
			local what = had or "swing"
			local at = pos
			if what == "slam" then
				at = if byItself and back then back else H.aimPoint(aim, pos, dir, 22)
				local near = T.nearest(at, 7)
				at = near and H.monsterPos(near) or at
			end
			c.say("give", { at = pos, to = if what == "slam" then at else pos + dir * (if what == "shot" then 34 else 12), dir = dir, k = if what == "shot" then 3 elseif what == "slam" then 2 else 1, time = 0.2, radius = ab.radius })
			c.after(0.2, function()
				local list
				if what == "shot" then
					list = H.along(pos, dir, 36, 3)
				elseif what == "slam" then
					list = H.monstersIn(at, ab.radius)
				else
					list = T.cone(pos, dir, 14, 0)
				end
				for _, m in list do
					-- (the one who taught you takes it worst)
					c.hit(m, share * (if m == who then 1.12 else 1), pos)
					if small(m) then
						H.push(m, pos, { knock = 34 })
					else
						S.open(m, 0.12, 3)
					end
				end
			end)
		end
		c.again(ab.duration, "YOURS", function(aim)
			give(aim)
		end)
		c.after(ab.duration, function()
			give(nil, true)
		end)
	end

	-- ══ what stands behind you ═══════════════════════════════════════════════
	-- fist: a giant comes up behind you and strikes what you strike, a moment later. Press: it throws itself
	-- on the place you aim at. By itself it strikes now and then
	-- leap: something great under the ground; each press it comes up out of the floor where you aim, three times
	function R.giant(c, ab, form)
		if form == "leap" then
			local n = 0
			local SHARE = { 0.34, 0.34, 0.38 }
			local step: any
			function step(aim: any, byItself: boolean?)
				n += 1
				local mine = n
				local pos = c.root.Position
				local at = H.aimPoint(aim, pos, T.toward(c, aim), ab.range)
				local near = T.nearest(at, ab.radius)
				at = near and H.monsterPos(near) or at
				local dir = if flatFar(at, pos) > 1 then flat(at - pos) else c.look
				c.say("rise", { at = at, dir = dir, time = 0.42, k = mine, radius = ab.radius })
				c.after(0.42, function()
					for _, m in H.monstersIn(at, ab.radius) do
						c.hit(m, if byItself then 0.17 else SHARE[mine], at, mine > 1)
						if small(m) then
							H.push(m, at, { launch = true })
							m.airUntil = os.clock() + 1.1
						else
							S.open(m, 0.05, 3)
						end
					end
				end)
				if mine < 3 then
					c.after(0.35, function()
						c.again(2.2, "AGAIN", function(a)
							step(a)
						end)
						c.show({ pips = 3 - mine, of = 3 })
						c.after(2.25, function()
							-- (left to itself it comes up once more where it likes)
							if n == mine then
								step(nil, true)
							end
						end)
					end)
				end
			end
			step(c.aim)
			return
		end
		local over, n, lastT = false, 0, 0
		local MOST = 7
		local first = S.ahead(c, 16) or T.nearest(c.root.Position, 16)
		local at0 = first and H.monsterPos(first) or (c.root.Position + c.look * 9)
		c.say("up", { at = c.root.Position, dir = c.look, left = ab.duration, to = at0, time = 0.5 })
		local function fist(m: any, share: number)
			local at = H.monsterPos(m)
			if not at or over then
				return
			end
			lastT = os.clock()
			c.say("fist", { at = at, dir = flat(at - c.root.Position), k = n, time = 0.32, radius = 6.5 })
			c.after(0.32, function()
				local now = H.monsterPos(m) or at
				local spot = if flatFar(now, at) < 5 then now else at
				for _, o in H.monstersIn(spot, 6.5) do
					c.hit(o, share, spot, true)
					if small(o) then
						H.stun(o, 0.4)
					end
				end
			end)
		end
		c.after(0.5, function()
			if first and S.alive(first) then
				fist(first, 0.26)
			end
		end)
		c.onBlow(ab.duration, function(m: any)
			if over then
				return false
			end
			if n < MOST and os.clock() - lastT > 0.42 then
				n += 1
				fist(m, 0.07)
				c.show({ fill = n / MOST })
			end
			return n < MOST
		end)
		local function fall(aim: any, byItself: boolean?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local pos = c.root.Position
			local at = H.aimPoint(aim, pos, T.toward(c, aim), ab.range)
			local near = T.nearest(at, 8)
			at = near and H.monsterPos(near) or at
			c.say("fall", { at = at, to = pos, dir = if flatFar(at, pos) > 1 then flat(at - pos) else c.look, time = 0.45, radius = ab.radius })
			c.after(0.45, function()
				for _, m in H.monstersIn(at, ab.radius) do
					c.hit(m, if byItself then 0.2 else 0.34, at)
					if small(m) then
						H.stun(m, 1)
					else
						S.open(m, 0.12, 4)
					end
				end
			end)
		end
		-- (it doesn't only stand there)
		c.run(ab.duration, 0.4, function()
			if over then
				return false
			end
			if os.clock() - lastT > 1.7 then
				local m = T.nearest(c.root.Position, 17)
				if m then
					fist(m, 0.05)
				end
			end
			return true
		end, function(ok: boolean)
			if ok then
				fall(nil, true)
			end
		end)
		c.again(ab.duration, "FALL ON THEM", function(aim)
			fall(aim)
		end)
	end

	-- ══ three corners, and you are one ═══════════════════════════════════════
	-- (thread, its second form) a peg where you aim, a second one a press later, and threads between them
	-- and you: whoever is inside when you press again is cut as the three draw together
	local wire = R.thread
	function R.thread(c, ab, form)
		if form ~= "loop" then
			return wire(c, ab, form)
		end
		local over = false
		local pegs: { Vector3 } = {}
		local function peg(aim: any)
			local pos = c.root.Position
			local p = H.aimPoint(aim, pos, T.toward(c, aim), ab.range)
			table.insert(pegs, p)
			c.say("peg", { at = p, to = pos, k = #pegs, left = ab.duration + 3, time = 0.16 })
			c.after(0.16, function()
				for _, m in H.monstersIn(p, 4.5) do
					c.hit(m, 0.12, p, true)
				end
			end)
		end
		local function inside(p: Vector3, a: Vector3, b: Vector3, d: Vector3): boolean
			local function side(q: Vector3, r: Vector3): number
				return (p.X - r.X) * (q.Z - r.Z) - (q.X - r.X) * (p.Z - r.Z)
			end
			local s1, s2, s3 = side(a, b), side(b, d), side(d, a)
			return (s1 >= 0 and s2 >= 0 and s3 >= 0) or (s1 <= 0 and s2 <= 0 and s3 <= 0)
		end
		local function close(byItself: boolean?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local me = c.root.Position
			local a, b = pegs[1], pegs[2] or pegs[1]
			local mid = (a + b + me) / 3
			local list = {}
			for _, m in H.monstersIn(mid, 60) do
				local mp = H.monsterPos(m)
				if mp then
					local r = 1.5 + (m.def.size or 1) * 1.5
					local near = inside(mp, a, b, me)
					if not near then
						-- (a thread that cuts through it holds it as well)
						for _, e in { { a, b }, { b, me }, { me, a } } do
							local way = e[2] - e[1]
							local len = V(way.X, 0, way.Z).Magnitude
							if len > 0.5 then
								local u = V(way.X, 0, way.Z).Unit
								local t = math.clamp(V(mp.X - e[1].X, 0, mp.Z - e[1].Z):Dot(u), 0, len)
								if flatFar(mp, e[1] + u * t) < r then
									near = true
									break
								end
							end
						end
					end
					if near then
						table.insert(list, m)
					end
				end
			end
			c.say("close", { at = mid, to = me, time = 0.2, k = #pegs, targets = T.spotsOf(list) })
			c.after(0.2, function()
				for i, m in list do
					c.hit(m, if byItself then 0.55 elseif #pegs < 2 then 0.7 else 1.02, mid, i > 6)
					local mp = H.monsterPos(m)
					if mp and small(m) then
						local off = V(mp.X - mid.X, 0, mp.Z - mid.Z)
						if off.Magnitude > 4 then
							S.fly(c, m, V(mid.X, mp.Y, mid.Z) + off.Unit * 2.4, 0.4, 0.22, nil, nil, 0.7)
						end
						H.stun(m, 0.9)
					else
						S.open(m, 0.12, 3)
					end
				end
				c.say("gone", { at = mid })
			end)
		end
		peg(c.aim)
		local function wait()
			c.again(ab.duration, "PULL", function()
				close()
			end)
			c.after(ab.duration, function()
				close(true)
			end)
		end
		c.again(2.2, "2ND PEG", function(aim)
			peg(aim)
			wait()
		end)
		c.after(2.25, function()
			if #pegs == 1 and not over then
				wait()
			end
		end)
	end
end
