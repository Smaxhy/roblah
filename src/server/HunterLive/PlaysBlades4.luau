--[[
	PLAYS OF BLADE AND BODY, ON THE SERVER, the fourth part (BitLeveling, ORIGINAL): where you walk, when
	you press. Installed by server/HunterLive/PlaysBlades with its own tools (S).
	vault, windup, heat, stride, standoff, pins.
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, S: any)
	local H, flat, turn, small, go, facing, rng = T.H, T.flat, T.turn, T.small, T.go, T.facing, T.rng
	local V = Vector3.new
	local CONTACT = S.CONTACT
	local function flatFar(a: Vector3, b: Vector3): number
		return V(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end

	-- ══ over its head ════════════════════════════════════════════════════════
	-- over: a foot on its head and you're behind it, while it still looks for you ahead. Press at once: the
	-- sooner the deeper. off: you kick yourself off it and hang in the air; press: down where you aim.
	-- across: from head to head, a press for each; the last one hits the floor for all of them
	function R.vault(c, ab, form)
		local pos0 = c.root.Position
		local m = T.picked(c, c.aim, ab.range) or S.ahead(c, ab.range)
		local mp = m and H.monsterPos(m)
		if not mp then
			S.miss(c, 8)
			return
		end
		-- (where the top of its head is: as its body stands there, else by its size)
		local function high(o: any): number
			local tall = 5.2 * (o.def.size or 1)
			pcall(function()
				local _, size = o.model:GetBoundingBox()
				if size.Y > 2 then
					tall = math.clamp(size.Y, tall * 0.6, tall * 1.7)
				end
			end)
			return math.clamp(tall, 3, 42)
		end
		if form == "across" then
			local n = 0
			local last: any = nil
			local over = false
			local hop: any
			local function down()
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local p = c.root.Position
				c.say("land", { at = V(p.X, c.floorY, p.Z), radius = ab.radius, k = n })
				for _, o in H.monstersIn(p, ab.radius) do
					c.hit(o, 0.08 + 0.034 * n, p, true)
					if small(o) then
						H.push(o, p, { knock = 26 })
					end
				end
			end
			function hop(o: any)
				n += 1
				last = o
				local mine = n
				local from = c.root.Position
				local at = H.monsterPos(o) or from
				local dir = flat(at - from)
				S.untouchable(c, 0.75)
				c.say("hop", { at = from, to = at, dir = dir, time = 0.24, k = n, radius = high(o) })
				c.after(0.24, function()
					local now = H.monsterPos(o) or at
					-- (you stand where it stands, a step short of it: its head is under your foot)
					go(c, now - dir * (1.5 + o.def.size), dir)
					c.hit(o, if mine == 1 then 0.3 else 0.14, from, mine > 1)
					if small(o) then
						H.stun(o, 0.7)
					else
						S.open(o, 0.05 + 0.02 * mine, 3)
					end
					H.tell(c.player, { fx = "playMove", kind = "spring", up = 40 })
					if mine >= 5 then
						c.after(0.3, down)
						return
					end
					c.again(0.8, "NEXT", function(aim)
						local here = c.root.Position
						local want = H.aimPoint(aim, here, T.toward(c, aim), ab.range)
						local nxt = T.nearest(want, 8, { [last] = true }) or T.nearest(here, ab.range * 0.8, { [last] = true })
						-- (alone with one: from its head back onto its head)
						if not nxt and S.alive(last) then
							nxt = last
						end
						if nxt then
							hop(nxt)
						else
							down()
						end
					end)
					c.after(0.82, function()
						if n == mine then
							down()
						end
					end)
				end)
			end
			hop(m)
			return
		end
		local dir = flat(mp - pos0)
		local tall = high(m)
		local UP = 0.16 + math.min(0.14, tall * 0.006)
		S.untouchable(c, UP + 0.5)
		if small(m) then
			H.stun(m, 1.5)
		end
		c.say("run", { at = pos0, to = mp, dir = dir, time = UP, radius = tall, k = if form == "off" then 1 else 0 })
		if form == "off" then
			local over = false
			local AIR = 1
			c.after(UP, function()
				c.hit(m, 0.34, pos0)
				if small(m) then
					H.push(m, pos0, { knock = 46 })
				else
					S.open(m, 0.1, 3)
				end
				H.addBuff(c.player, { speed = 1.5 }, AIR)
				H.tell(c.player, { fx = "playMove", kind = "sky", time = AIR })
				c.say("off", { at = V(mp.X, pos0.Y, mp.Z), dir = dir, time = AIR, radius = ab.radius })
				local function down(aim: any, byItself: boolean?)
					if over then
						return
					end
					over = true
					c.stopWaiting()
					local here = V(c.root.Position.X, pos0.Y, c.root.Position.Z)
					local want = H.aimPoint(aim, here, T.toward(c, aim), ab.range)
					local off = V(want.X - here.X, 0, want.Z - here.Z)
					local far = if byItself or off.Magnitude < 1 then 0 else S.way(here, off.Unit, math.min(off.Magnitude, ab.range), m)
					local dest = here + (if far > 0 then off.Unit * far else Vector3.zero)
					H.tell(c.player, { fx = "playMove", kind = "stop" })
					c.say("dive", { at = c.root.Position, to = V(dest.X, c.floorY, dest.Z), time = 0.17 })
					c.after(0.17, function()
						c.ch:PivotTo(CFrame.lookAt(dest, dest + (if off.Magnitude > 1 then off.Unit else dir)))
						for _, o in H.monstersIn(dest, ab.radius) do
							c.hit(o, if byItself then 0.4 else 0.78, dest)
							if small(o) then
								H.stun(o, 0.9)
							else
								S.open(o, 0.1, 3)
							end
						end
						c.say("land", { at = V(dest.X, c.floorY, dest.Z), radius = ab.radius, k = 3 })
					end)
				end
				c.again(AIR, "DIVE", function(aim)
					down(aim)
				end)
				c.after(AIR, function()
					down(nil, true)
				end)
			end)
			return
		end
		-- (over)
		c.after(UP, function()
			local now = H.monsterPos(m) or mp
			c.hit(m, 0.26, pos0, true)
			c.say("step", { at = now, dir = dir, radius = tall })
		end)
		c.after(UP * 2, function()
			local now = H.monsterPos(m) or mp
			local far = 3.2 + m.def.size * 2
			local under = V(now.X, pos0.Y, now.Z)
			-- (a wall right behind it, or the end of the floor: down at its side, and if there is none, before it)
			for _, a in { 0, 1, -1, 1.7, -1.7, math.pi } do
				local way = turn(dir, a)
				if a == math.pi or S.way(under, way, far, m) >= far * 0.9 then
					dir = way
					break
				end
			end
			local dest = under + dir * far
			c.ch:PivotTo(CFrame.lookAt(dest, dest - dir))
			-- (it stands as it stood: its back to you)
			local t0 = os.clock()
			local WINDOW = 1.1
			local over = false
			c.say("behind", { at = dest, to = now, dir = -dir, left = WINDOW, time = UP })
			if not small(m) then
				S.open(m, 0.08, 2.5)
			end
			c.again(WINDOW, "BACK", function()
				if over then
					return
				end
				over = true
				local k = 1 - (os.clock() - t0) / WINDOW
				local at = H.monsterPos(m) or now
				c.say("back", { at = c.root.Position, to = at, dir = flat(at - c.root.Position), k = k, time = CONTACT })
				c.after(CONTACT, function()
					if S.alive(m) then
						-- (at once: all of it; as it turns round: half)
						c.hit(m, 0.42 + 0.4 * math.clamp(k * 1.35, 0, 1), dest)
						if small(m) then
							H.push(m, dest, { knock = 26 })
						end
					end
				end)
			end)
			c.after(WINDOW, function()
				if not over then
					over = true
					c.hit(m, 0.26, dest, true)
					c.say("late", { at = dest, to = H.monsterPos(m) or now, dir = -dir })
				end
			end)
		end)
	end

	-- ══ wound by where you walk ══════════════════════════════════════════════
	-- run: every step winds the blade behind you further round; press: one swing with all of it. turn: a rope
	-- runs from the place you began round everything you walk round; press: it draws tight on all inside
	function R.windup(c, ab, form)
		local over = false
		local pos0 = c.root.Position
		if form == "turn" then
			local center = c.smartAim(ab.range, ab.radius)
			local was = V(pos0.X - center.X, 0, pos0.Z - center.Z)
			local a0 = math.atan2(was.Z, was.X)
			local sum = 0
			c.say("rope", { at = center, to = pos0, radius = ab.radius, left = ab.duration })
			H.addBuff(c.player, { speed = 1.3 }, ab.duration)
			local n = 0
			local told = 0
			local function tight(byItself: boolean?)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				H.addBuff(c.player, { speed = 1 }, 0.1)
				local k = math.clamp(math.abs(sum) / (4 * math.pi), 0, 1)
				local list = H.monstersIn(center, ab.radius * 1.15)
				c.say("tight", { at = center, to = c.root.Position, radius = ab.radius, k = k, time = 0.22, targets = T.spotsOf(list) })
				c.after(0.22, function()
					for i, m in list do
						if S.alive(m) then
							c.hit(m, (0.46 + 0.66 * k) * (if byItself then 0.85 else 1), center, i > 6)
							if small(m) then
								local mp = H.monsterPos(m) -- (nil: this blow was its last)
								local off = if mp then V(mp.X - center.X, 0, mp.Z - center.Z) else V(0, 0, 0)
								if mp and off.Magnitude > 3 and k > 0.2 then
									S.fly(c, m, V(center.X, mp.Y, center.Z) + off.Unit * 2.6, 0.4, 0.2, nil, nil, 0.6)
								end
								H.stun(m, 0.6 + 1.4 * k)
							else
								S.open(m, 0.06 + 0.1 * k, 3)
							end
						end
					end
				end)
			end
			c.run(ab.duration, 0.05, function()
				if over then
					return false
				end
				n += 1
				local p = c.root.Position
				local off = V(p.X - center.X, 0, p.Z - center.Z)
				if off.Magnitude > 2 and off.Magnitude < ab.radius * 2.2 then
					local a = math.atan2(off.Z, off.X)
					local d = (a - a0 + math.pi) % (2 * math.pi) - math.pi
					a0 = a
					if math.abs(d) < 1.2 then
						sum += d
					end
				end
				if n % 4 == 0 then
					c.show({ fill = math.clamp(math.abs(sum) / (4 * math.pi), 0, 1) })
				end
				-- (each half turn is one more line of rope)
				local half = math.floor(math.abs(sum) / math.pi)
				if half > told then
					told = half
					c.say("turn", { at = center, k = half, radius = ab.radius })
				end
				-- (the rope holds back whoever wants out, a little)
				for _, m in H.monstersIn(center, ab.radius) do
					if small(m) and half > 0 then
						H.slow(m, 0.4, 1 - 0.12 * math.min(4, half))
					end
				end
				return true
			end, function(ok: boolean)
				if ok then
					tight(true)
				end
				c.say("gone", { at = center })
			end)
			c.again(ab.duration, "PULL", function()
				tight()
			end)
			return
		end
		local walked, last = 0, pos0
		local FULL = 62
		local told = 0
		H.addBuff(c.player, { speed = 1.25 }, ab.duration)
		c.say("wind", { at = pos0, dir = c.look, left = ab.duration, radius = ab.range })
		local n = 0
		local function let(aim: any, byItself: boolean?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			H.addBuff(c.player, { speed = 1 }, 0.1)
			local pos, dir = c.root.Position, T.toward(c, aim)
			local k = math.clamp(walked / FULL, 0, 1)
			local reach = ab.range * (0.55 + 0.45 * k)
			c.say("let", { at = pos, dir = dir, radius = reach, k = k, time = 0.17 })
			c.after(0.17, function()
				local share = (0.5 + 0.62 * k) * (if byItself then 0.85 else 1)
				for _, m in T.cone(pos, dir, reach, -0.1) do
					c.hit(m, share, pos)
					if small(m) then
						H.push(m, pos, { knock = 18 + 30 * k })
					else
						S.open(m, 0.05 + 0.1 * k, 3)
					end
				end
			end)
		end
		c.run(ab.duration, 0.05, function()
			if over then
				return false
			end
			n += 1
			local p = c.root.Position
			-- (steps only: whatever threw you or carried you along winds nothing)
			walked += math.min(2.4, flatFar(p, last))
			last = p
			local step = math.floor(math.min(1, walked / FULL) * 6)
			if n % 4 == 0 then
				c.show({ fill = math.min(1, walked / FULL) })
			end
			if step > told then
				told = step
				c.say("tick", { at = p, k = step, of = 6 })
			end
			return true
		end, function(ok: boolean)
			if ok then
				let(nil, true)
			end
			c.say("gone", { at = c.root.Position })
		end)
		c.again(ab.duration, "SWING", function(aim)
			let(aim)
		end)
	end

	-- ══ hotter each time ═════════════════════════════════════════════════════
	-- press and press: each comes sooner and hits harder, and the tenth is the last: it bursts, and the key
	-- rests as long as it ever does. Leave off before, and it's ready again the sooner
	function R.heat(c, ab, form)
		local n, over = 0, false
		local MOST = 10
		local lastT = -1
		local full = (H.cools and H.cools[c.player] and H.cools[c.player][c.slot]) or 0
		local t0 = os.clock()
		local whole = math.max(0, full - t0)
		local function finish(burst: boolean)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			if burst then
				c.after(0.1, function()
					local at = c.root.Position + facing(c) * (if form == "stomps" then 0 else 5)
					c.say("burst", { at = at, dir = facing(c), radius = ab.radius * 1.25 })
					for _, m in H.monstersIn(at, ab.radius * 1.25) do
						c.hit(m, 0.18, at)
						if small(m) then
							H.push(m, c.root.Position, { knock = 40 })
						else
							S.open(m, 0.1, 3)
						end
					end
				end)
			else
				-- (it cools with how far you went)
				if whole > 0 then
					S.ready(c, math.max(0.4, whole * (0.3 + 0.07 * n) - (os.clock() - t0)))
				end
				c.say("cool", { at = c.root.Position, k = n })
			end
		end
		local function press(aim: any)
			local now = os.clock()
			-- (each one is over before the next begins; that takes less and less)
			if over or now - lastT < 0.24 - 0.012 * n then
				return
			end
			lastT = now
			n += 1
			local mine = n
			local pos, dir = c.root.Position, T.toward(c, aim)
			local share = if mine == 1 then 0.3 else 0.03 + 0.007 * mine
			local list
			if form == "stomps" then
				local r = ab.radius * (0.55 + 0.045 * mine)
				list = H.monstersIn(pos, r)
				c.say("stomp", { at = pos, dir = dir, k = mine, of = MOST, radius = r })
			else
				local m = H.nearestAhead(pos, dir, ab.range, 0.1) or T.nearest(pos, 6)
				local mp = m and H.monsterPos(m)
				list = {}
				if mp then
					list = H.along(pos, flat(mp - pos), math.max(4, flatFar(mp, pos) + 1), 2.4)
				end
				c.say("jab", { at = pos, to = mp or (pos + dir * ab.range * 0.7), dir = if mp then flat(mp - pos) else dir, k = mine, of = MOST })
			end
			for _, m in list do
				c.hit(m, share, pos, mine > 1)
				if small(m) then
					H.stun(m, 0.3)
				end
			end
			if mine >= MOST then
				finish(true)
				return
			end
			c.again(1.1, "AGAIN", press)
			c.show({ fill = mine / MOST })
			c.after(1.1, function()
				if n == mine then
					finish(false)
				end
			end)
		end
		press(c.aim)
	end

	-- ══ every step ═══════════════════════════════════════════════════════════
	-- stomp: each foot comes down like a hammer. frost: each leaves ice that holds them; press: all of it
	-- breaks. bloom: each leaves a flower; friends who walk there mend, foes there are cut
	function R.stride(c, ab, form)
		local STEP = if form == "frost" then 4.6 else 5.2
		local last = c.root.Position
		local walked, foot = 0, 1
		local over = false
		local took: { [any]: number } = {}
		local spots: { Vector3 } = {}
		c.say("begin", { at = last, dir = c.look, left = ab.duration, radius = ab.radius })
		H.addBuff(c.player, { speed = 1.2 }, ab.duration)
		local most = if form == "stomp" then 1.12 elseif form == "frost" then 0.5 else 0.95
		local each = if form == "stomp" then 0.22 elseif form == "frost" then 0.15 else 0.18
		local half, still = false, 0
		local function step(at: Vector3)
			foot = -foot
			local dir = facing(c)
			local spot = at + V(-dir.Z, 0, dir.X) * foot * 1.3
			table.insert(spots, spot)
			c.say("step", { at = V(spot.X, at.Y, spot.Z), dir = dir, k = foot, radius = ab.radius, of = #spots, left = if form == "stomp" then 0.6 else ab.duration })
			for _, m in H.monstersIn(spot, ab.radius) do
				local share = math.min(if half then each * 0.36 else each, most - (took[m] or 0))
				if share > 0.01 then
					took[m] = (took[m] or 0) + share
					c.hit(m, share, spot, took[m] > each)
				end
				if form == "stomp" then
					if small(m) then
						H.push(m, spot, { knock = 16 })
					else
						S.open(m, 0.05, 2)
					end
				elseif form == "frost" then
					H.slow(m, 1.6, 0.5)
				end
			end
		end
		step(last)
		local healed = 0
		local n = 0
		c.run(ab.duration, 0.05, function()
			if over then
				return false
			end
			n += 1
			local p = c.root.Position
			walked += math.min(3, flatFar(p, last))
			last = p
			still += 0.05
			if walked >= STEP or still > 0.95 then
				-- (standing, you stamp where you stand: half as much)
				half = walked < STEP
				walked, still = 0, 0
				if #spots < 24 then
					step(p)
				end
			end
			if form == "bloom" and n % 10 == 0 then
				for _, o in H.playersIn(p, 60) do
					for i, s in spots do
						if healed < 40 and flatFar(o.root.Position, s) < ab.radius then
							healed += 1
							H.healPlayer(o, 0.012)
							break
						end
						local _ = i
					end
				end
				for _, m in H.monstersIn(p, 60) do
					local mp = H.monsterPos(m)
					for _, s in spots do
						if mp and flatFar(mp, s) < ab.radius * 0.8 then
							local share = math.min(0.035, most - (took[m] or 0))
							if share > 0.01 then
								took[m] = (took[m] or 0) + share
								c.hit(m, share, s, true)
							end
							break
						end
					end
				end
			end
			return true
		end, function(ok: boolean)
			if form == "frost" and ok and not over then
				over = true
				c.say("melt", { at = last })
			end
			c.say("gone", { at = last })
		end)
		if form == "frost" then
			c.again(ab.duration, "SHATTER", function()
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local ats = {}
				for i = math.max(1, #spots - 11), #spots do
					table.insert(ats, T.v3t(spots[i]))
				end
				c.say("shatter", { at = c.root.Position, targets = ats, radius = ab.radius, k = #spots })
				c.after(CONTACT, function()
					local had: { [any]: boolean } = {}
					for _, s in spots do
						for _, m in H.monstersIn(s, ab.radius * 1.1) do
							if not had[m] then
								had[m] = true
								c.hit(m, 0.36 + math.min(0.26, #spots * 0.03), s)
								if small(m) then
									H.stun(m, 1)
								else
									S.open(m, 0.1, 3)
								end
							end
						end
					end
				end)
			end)
		end
	end

	-- ══ who moves first ══════════════════════════════════════════════════════
	-- draw: you and one foe stand still. A flash comes when it comes: press right on it and you're through it.
	-- Before it, and you stumble; long after, and it has seen you. many: each foe near has its own flash
	function R.standoff(c, ab, form)
		local pos = c.root.Position
		local many = form == "many"
		local list: { any } = {}
		if many then
			for _, m in H.monstersIn(pos, ab.radius) do
				if #list < 5 and H.monsterPos(m) then
					table.insert(list, m)
				end
			end
			table.sort(list, function(a, b)
				return flatFar(H.monsterPos(a), pos) < flatFar(H.monsterPos(b), pos)
			end)
		else
			local m = T.picked(c, c.aim, ab.range) or S.ahead(c, ab.range)
			if m then
				list = { m }
			end
		end
		local first = list[1] and H.monsterPos(list[1])
		if not first then
			S.miss(c, 8)
			return
		end
		local MAX = if many then 1.1 + 0.75 * #list else 2.4
		for _, m in list do
			if small(m) then
				H.stun(m, MAX + 0.4)
			else
				H.slow(m, MAX, 0.35)
			end
		end
		H.addBuff(c.player, { speed = 0.35 }, MAX)
		H.addGuard(c.player, 0.6, MAX)
		c.say("face", { at = pos, to = first, dir = flat(first - pos), left = MAX, targets = T.spotsOf(list), k = #list })
		local i, over = 0, false
		local flashT: number? = nil
		local nextOne: any
		local function through(good: number)
			-- (good: 1 right on it, 0.5 late, 0 before it)
			local m = list[i]
			local mp = m and H.monsterPos(m)
			local here = c.root.Position
			if mp and S.alive(m) then
				local dir = flat(mp - here)
				local far = flatFar(mp, here)
				local dest = here
				if good > 0 then
					S.untouchable(c, 0.4)
					local free = S.way(here, dir, far + 4 + m.def.size * 2)
					dest = here + dir * free
					if free > far - 1 then
						c.ch:PivotTo(CFrame.lookAt(dest, dest + dir))
					end
				end
				c.say("cut", { at = here, to = if good > 0 then dest else mp, dir = dir, k = good, targets = { T.v3t(mp) } })
				local whole = if many then 0.8 / math.max(1, math.min(3, #list)) + 0.3 else 1.12
				c.hit(m, if good >= 1 then whole elseif good > 0 then whole * 0.5 else whole * 0.28, here)
				if good >= 1 then
					if not small(m) then
						S.open(m, 0.12, 3)
					end
					if many then
						for _, o in H.monstersIn(mp, 6) do
							if o ~= m then
								c.hit(o, 0.12, mp, true)
							end
						end
					end
				end
			else
				c.say("cut", { at = here, to = here + c.look * 8, dir = c.look, k = 0, targets = {} })
			end
		end
		local function done()
			if not over then
				over = true
				c.stopWaiting()
				H.addBuff(c.player, { speed = 1 }, 0.1)
				c.say("over", { at = c.root.Position })
			end
		end
		function nextOne()
			i += 1
			while list[i] and not S.alive(list[i]) do
				i += 1
			end
			if not list[i] or over then
				done()
				return
			end
			flashT = nil
			local mine = i
			local answered = false
			local wait = if many then 0.35 + rng:NextNumber() * 0.35 else 0.6 + rng:NextNumber() * 1.1
			local function answer()
				if answered or over or i ~= mine then
					return
				end
				answered = true
				local late = flashT and os.clock() - flashT
				-- (over the wire and back: a third of a second after the flash is still right on it)
				through(if not late then 0 elseif late < 0.42 then 1 else 0.5)
				c.after(0.22, nextOne)
			end
			c.again(wait + 1.2, "NOW", answer)
			c.after(wait, function()
				if not answered and not over then
					flashT = os.clock()
					c.say("flash", { at = H.monsterPos(list[mine]) or first, k = mine, time = 0.42 })
					c.after(0.85, function()
						if not answered and not over and i == mine then
							-- (it comes to its senses: a scratch, and on to the next)
							answered = true
							through(0.5)
							c.after(0.2, nextOne)
						end
					end)
				end
			end)
		end
		c.after(0.15, nextOne)
	end

	-- ══ nailed down ══════════════════════════════════════════════════════════
	-- nails through the shadows of all who stand there: they can't leave the spot. Each blow of yours drives
	-- one out and it hurts more. What is too big to hold bleeds from every one
	function R.pins(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius)
		local NAILS = 4
		local held: { [any]: number }, home: { [any]: Vector3 }, list = {}, {}, {}
		c.say("throw", { at = c.root.Position, to = at, radius = ab.radius, time = 0.28, left = ab.duration })
		c.after(0.28, function()
			for _, m in H.monstersIn(at, ab.radius) do
				local mp = H.monsterPos(m)
				if mp and #list < 6 then
					table.insert(list, m)
					held[m] = NAILS
					home[m] = mp
					c.hit(m, 0.42, at)
				end
			end
			local spots = {}
			for _, m in list do
				table.insert(spots, T.v3t(home[m]))
			end
			c.say("nail", { at = at, targets = spots, left = ab.duration, k = NAILS, radius = ab.radius })
			if #list == 0 then
				return
			end
			c.onBlow(ab.duration, function(m: any)
				local n = held[m]
				if not n then
					return true
				end
				if n > 0 then
					held[m] = n - 1
					local step = NAILS - n + 1
					c.hit(m, 0.11 + 0.035 * step, c.root.Position, true)
					c.say("out", { at = H.monsterPos(m) or home[m], k = step, of = NAILS, to = home[m] })
					if n - 1 <= 0 then
						if small(m) then
							H.push(m, c.root.Position, { knock = 24 })
						else
							S.open(m, 0.14, 3)
						end
					end
				end
				return true
			end)
			c.run(ab.duration, 0.1, function()
				local left = 0
				for _, m in list do
					if S.alive(m) and (held[m] or 0) > 0 then
						left += 1
						if small(m) then
							-- (it can strike, it can turn; it can't leave)
							local mp = H.monsterPos(m)
							if flatFar(mp, home[m]) > 1.2 then
								S.move(m, V(home[m].X, mp.Y, home[m].Z))
							end
							H.slow(m, 0.3, 0.05)
						else
							H.slow(m, 0.3, 0.7)
						end
					elseif (held[m] or 0) > 0 then
						-- (it died on its nails: they fly out with it)
						held[m] = 0
						c.say("out", { at = home[m], k = NAILS, of = NAILS, to = home[m], died = 1 })
					end
				end
				return left > 0
			end, function()
				c.say("gone", { at = at })
			end)
		end)
	end
end
