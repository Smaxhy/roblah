--[[
	PLAYS OF BLADE AND BODY, ON THE SERVER, the second part (BitLeveling, ORIGINAL): slabs, posts, called
	blades, rings, things you kick, things you catch. server/HunterLive/PlaysBlades installs it with its
	own tools: S (open, limp, way, fly, move, hold, ahead, ready, untouchable...).
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, S: any)
	local H, flat, turn, small, go, facing, rng = T.H, T.flat, T.turn, T.small, T.go, T.facing, T.rng
	local V = Vector3.new
	local CONTACT = S.CONTACT
	local function side(dir: Vector3): Vector3
		return V(-dir.Z, 0, dir.X)
	end
	local function flatFar(a: Vector3, b: Vector3): number
		return V(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- the floor right under a point (or the caster's own)
	local function floorAt(c: any, p: Vector3): Vector3
		local down = S.floorUnder(p + V(0, 2, 0))
		return V(p.X, if down and down < 60 then p.Y + 2 - down else c.floorY, p.Z)
	end

	-- ══ a slab, one end down, the other up ═══════════════════════════════════
	-- slab: who stands on it goes over your head and comes down behind you, all in one heap: the more at once
	-- the harder each lands. self: you are the one who flies; come down when you like
	function R.seesaw(c, ab, form)
		local pos, look = c.root.Position, c.look
		if form == "self" then
			local AIR, WAIT = ab.duration, 0.24
			local over = false
			c.msg.steer = AIR + WAIT + 0.2
			S.untouchable(c, WAIT + AIR + 0.3)
			c.say("perch", { at = pos, dir = look, radius = 13, width = ab.width, time = WAIT })
			local function down(byItself: boolean?)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				H.tell(c.player, { fx = "playMove", kind = "stop" })
				H.addBuff(c.player, { speed = 1 }, 0.1)
				H.tell(c.player, { fx = "playMove", kind = "dive", dir = { 0, 0, 0 } })
				local p = c.root.Position
				local floor = floorAt(c, p)
				c.say("drop", { at = p, to = floor, time = 0.17, radius = ab.radius })
				c.after(0.17, function()
					for _, m in H.monstersIn(floor + V(0, 3, 0), ab.radius) do
						c.hit(m, if byItself then 0.62 else 1, floor)
						if small(m) then
							H.push(m, floor, { knock = 36 })
						else
							S.open(m, 0.1, 3)
						end
					end
					c.say("land", { at = floor, radius = ab.radius })
				end)
			end
			c.after(WAIT, function()
				H.addBuff(c.player, { speed = ab.speed / 16 }, AIR)
				H.tell(c.player, { fx = "playMove", kind = "sky", time = AIR })
				H.tell(c.player, { fx = "playMove", kind = "ride", time = AIR, hold = true })
				c.say("thrown", { at = c.root.Position, dir = facing(c), time = AIR })
				c.again(AIR, "DROP", function()
					down()
				end)
			end)
			c.after(WAIT + AIR, function()
				down(true)
			end)
			return
		end
		local wait = CONTACT + 0.05
		c.say("stamp", { at = pos, dir = look, radius = ab.range, width = ab.width, time = wait })
		c.after(wait, function()
			local list = H.along(pos, look, ab.range, ab.width / 2)
			local n = 0
			for _, m in list do
				if small(m) then
					n += 1
				end
			end
			if n > 0 then
				c.say("over", { at = pos, dir = look, targets = T.spotsOf(list), time = 0.7, k = n })
			end
			local more = math.min(0.35, (n - 1) * 0.09)
			local free = S.way(pos, -look, 12)
			local thrown = {}
			local i = 0
			for _, m in list do
				if not small(m) then
					-- (the slab breaks on it, and it loses its footing)
					c.hit(m, 0.9, pos)
					S.open(m, 0.1, 3)
					continue
				end
				c.hit(m, 0.38, pos, true)
				local mp = H.monsterPos(m)
				if not mp or not S.alive(m) then
					continue
				end
				i += 1
				thrown[m] = true
				local aside = side(look) * (((i * 2) % 3) - 1) * (if free > 5 then 1.7 else 0.8)
				local to = V(pos.X, mp.Y, pos.Z) - look * math.min(free, 8.5 + (i % 3) * 1.5) + aside
				S.fly(c, m, to, 13, 0.7, nil, function(at: Vector3)
					c.hit(m, 0.42 + more, at, true)
					for _, o in H.monstersIn(at, 5) do
						if not thrown[o] then
							thrown[o] = true
							c.hit(o, 0.55, at, true)
							if small(o) then
								H.push(o, at, { knock = 28 })
							end
						end
					end
					c.say("land", { at = V(at.X, c.floorY, at.Z), radius = 6 })
				end, 0.85)
			end
		end)
	end

	-- ══ whirled round ════════════════════════════════════════════════════════
	-- you: you are the post; they swing round you on chains, into whoever else is there, and fly where you aim
	-- when you let go (furthest once it is at full speed). post: it stands by itself, and your blows beside it
	-- turn it faster
	function R.maypole(c, ab, form)
		local post = form == "post"
		local center = c.root.Position
		if post then
			center = c.smartAim(ab.range, ab.radius)
		end
		local y0 = c.root.Position.Y
		local over = false
		local got: { any }, held: { [any]: any } = {}, {}
		local w, full = 2.4, if post then 7 else 10
		local t0 = os.clock()
		local bumped: { [any]: number } = {}
		local function hook()
			for _, m in H.monstersIn(center, ab.radius) do
				if small(m) and not held[m] and #got < 6 then
					local mp = H.monsterPos(m)
					local off = V(mp.X - center.X, 0, mp.Z - center.Z)
					held[m] = { a = math.atan2(off.Z, off.X), r = math.clamp(off.Magnitude, 5.5, 8.5), y = math.clamp(mp.Y - y0, -2, 3) }
					table.insert(got, m)
					H.stun(m, ab.duration + 0.3)
					S.limp(m, if off.Magnitude > 0.1 then off.Unit else c.look, ab.duration + 0.3)
				end
			end
		end
		hook()
		c.say("hook", { at = center, radius = ab.radius, left = ab.duration, targets = T.spotsOf(got), k = #got, time = 1 })
		local function let(aim: any, byItself: boolean?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local spun = math.clamp((w - 2.4) / (full - 2.4), 0, 1)
			local dir = T.toward(c, aim)
			c.say("let", { at = center, dir = dir, k = if byItself then 0 else 1, targets = T.spotsOf(got) })
			for _, m in got do
				local h = held[m]
				local mp = H.monsterPos(m)
				if mp and S.alive(m) then
					local way = if byItself or post then V(-math.sin(h.a), 0, math.cos(h.a)) else dir
					local far, wall = S.way(mp, way, if byItself then 8 else 11 + 7 * spun, m)
					local met = {}
					S.fly(c, m, mp + way * far, 2, math.clamp(far / 56, 0.12, 0.4), function(o: any, at: Vector3)
						if not held[o] and not met[o] then
							met[o] = true
							c.hit(o, 0.35, at, true)
							if small(o) then
								H.push(o, at - way * 3, { knock = 30 })
							end
						end
					end, function(at: Vector3)
						c.hit(m, (if byItself then 0.2 else 0.3 + 0.25 * spun) + (if wall then 0.12 else 0), at, true)
						c.say("land", { at = V(at.X, c.floorY, at.Z), radius = 4.5 })
					end, 0.7)
				end
			end
			-- (what was too big to swing gets the chains themselves)
			for _, m in H.monstersIn(center, ab.radius) do
				if not small(m) then
					c.hit(m, if byItself then 0.2 else 0.3 + 0.25 * spun, center)
					S.open(m, 0.1, 3)
				end
			end
		end
		local n = 0
		c.run(ab.duration, 0.05, function()
			if over then
				return false
			end
			n += 1
			w = math.min(full, w + (if post then 0.12 else 0.5))
			if not post then
				center = c.root.Position
				if n % 4 == 0 then
					c.show({ fill = (w - 2.4) / (full - 2.4) })
				end
			end
			local beat = n % 6 == 0
			for i = #got, 1, -1 do
				local m, h = got[i], held[got[i]]
				if not S.alive(m) then
					table.remove(got, i)
					continue
				end
				h.a += w * 0.05
				local way = V(math.cos(h.a), 0, math.sin(h.a))
				local free = H.clearDistance(center, way, h.r, m.model)
				local at = V(center.X, (if post then y0 else center.Y) + h.y, center.Z) + way * math.min(h.r, math.max(2.5, free))
				S.move(m, at)
				if free < h.r and w > 4 and os.clock() - (bumped[m] or 0) > 0.5 then
					bumped[m] = os.clock()
					c.hit(m, 0.14, at, true)
					c.say("bump", { at = at })
				elseif beat then
					c.hit(m, if post then 0.02 + 0.02 * w / 10 else 0.03 + 0.03 * w / 10, center, true)
				end
				for _, o in H.monstersIn(at, 3.6) do
					if not held[o] and os.clock() - (bumped[o] or 0) > 0.55 then
						bumped[o] = os.clock()
						c.hit(o, 0.28, at, true)
						c.hit(m, 0.08, at, true)
						if small(o) then
							H.push(o, center, { knock = 26 })
						end
						c.say("bump", { at = H.monsterPos(o) or at })
					end
				end
			end
			if beat then
				hook()
				for _, m in H.monstersIn(center, ab.radius) do
					if not small(m) then
						c.hit(m, if post then 0.025 + 0.02 * w / 10 else 0.04 + 0.03 * w / 10, center, true)
					end
				end
			end
			return true
		end, function(ok: boolean)
			if ok then
				let(nil, true)
			end
			c.say("gone", { at = center })
		end)
		if post then
			c.onSwing(ab.duration, function()
				if over then
					return false
				end
				if flatFar(c.root.Position, center) < 9 then
					full = 13
					w = math.min(full, w + 3)
					c.say("spur", { at = center, k = w })
				end
				return true
			end)
			return
		end
		c.again(ab.duration, "LET GO", function(aim)
			let(aim)
		end)
		local _ = t0
	end

	-- ══ blades that come back when they're called ════════════════════════════
	-- they stand where they land; the way each comes home is a line from there to you, wherever you are by then
	function R.callback(c, ab, form)
		local pos, look = c.root.Position, c.look
		local n = if form == "fan" then 3 elseif form == "ring" then 8 else 1
		local OUT = if form == "fan" then 0.16 elseif form == "ring" then 0.26 else 0.42
		local BACK = if form == "fan" then 0.27 elseif form == "ring" then 0.24 else 0.62
		local MOST = if form == "ring" then 0.92 else 1
		local ends = {}
		for i = 1, n do
			local a = if form == "fan" then (i - 2) * 0.34 elseif form == "ring" then i / n * 2 * math.pi else 0
			local dir = turn(look, a)
			local far = H.clearDistance(pos, dir, ab.range)
			ends[i] = pos + dir * math.max(3, far)
		end
		local targets = {}
		for _, e in ends do
			table.insert(targets, { e.X, e.Y, e.Z })
		end
		c.say("throw", { at = pos, dir = look, targets = targets, time = 0.2, left = ab.duration, k = n })
		local home = false
		c.after(CONTACT, function()
			-- (whoever stands right beside you is in the way of all of them: of a ring only one counts)
			local had: { [any]: number } = {}
			for _, e in ends do
				local off = V(e.X - pos.X, 0, e.Z - pos.Z)
				for _, m in H.along(pos, off.Unit, off.Magnitude, 2) do
					had[m] = (had[m] or 0) + 1
					if had[m] <= (if form == "ring" then 1 else 3) then
						c.hit(m, OUT, pos, had[m] > 1)
					end
				end
			end
		end)
		local function back(byItself: boolean?)
			if home then
				return
			end
			home = true
			c.stopWaiting()
			local here = c.root.Position
			c.say("call", { at = here, targets = targets, time = 0.3, k = n })
			c.after(CONTACT, function()
				local to = c.root.Position
				local sum: { [any]: number } = {}
				for _, e in ends do
					local off = V(to.X - e.X, 0, to.Z - e.Z)
					if off.Magnitude > 1 then
						for _, m in H.along(e, off.Unit, off.Magnitude, 2.3) do
							local got = sum[m] or 0
							local share = math.min(MOST - got, BACK * (if byItself then 0.35 else 1))
							if share > 0.02 then
								sum[m] = got + share
								c.hit(m, share, e, got > 0)
							end
							if form == "one" and not byItself then
								-- (it drags whoever it meets along, to your feet)
								if small(m) and S.alive(m) then
									local mp = H.monsterPos(m)
									local at = V(to.X, mp.Y, to.Z) - off.Unit * 5
									if flatFar(mp, to) > 6 then
										S.fly(c, m, at, 1, 0.26, nil, nil, 0.7)
									end
								else
									S.open(m, 0.12, 3)
								end
							end
						end
					end
				end
				c.say("caught", { at = to, k = n })
			end)
		end
		c.after(0.28, function()
			c.again(ab.duration - 0.28, "CALL", function()
				back()
			end)
		end)
		c.after(ab.duration, function()
			back(true)
		end)
	end

	-- ══ a ring shuts ═════════════════════════════════════════════════════════
	-- crowd: everyone near is shut in with you, and each blow you land on one is felt by all. Shut it: it
	-- closes on them. duel: you and one; nobody else gets in, and both of you hit harder
	function R.ringed(c, ab, form)
		local pos = c.root.Position
		local over = false
		if form == "duel" then
			local m = T.picked(c, c.aim, ab.range) or S.ahead(c, ab.range)
			local mp = m and H.monsterPos(m)
			if not mp then
				S.miss(c, 8)
				return
			end
			local mid = pos:Lerp(V(mp.X, pos.Y, mp.Z), 0.5)
			local r = math.max(ab.radius, flatFar(pos, mp) / 2 + 5 + m.def.size)
			c.say("shut", { at = mid, to = mp, radius = r, left = ab.duration, k = 1 })
			c.hit(m, 0.34, pos, true)
			H.provoke(m, c.player, ab.duration)
			local blows = 0
			c.onBlow(ab.duration, function(o: any)
				if over or blows >= 8 then
					return false
				end
				if o == m then
					blows += 1
					c.hit(m, 0.11, c.root.Position, true)
					if blows % 2 == 0 then
						c.say("felt", { at = H.monsterPos(m) or mp, k = blows })
					end
				end
				return true
			end)
			c.onStruck(ab.duration, function(who: any, amount: number): number
				if over then
					return amount
				end
				return if who == m then amount * 1.2 else amount * 0.5 -- (nobody else's business)
			end)
			c.run(ab.duration, 0.1, function()
				if over then
					return false
				end
				if not S.alive(m) then
					over = true
					c.say("won", { at = mid, radius = r })
					S.ready(c, 1)
					return false
				end
				for _, o in H.monstersIn(mid, r + 1.5) do
					local op = H.monsterPos(o)
					if o ~= m and small(o) and op then
						-- (put back outside, on the side it came from)
						local off = V(op.X - mid.X, 0, op.Z - mid.Z)
						local way = if off.Magnitude > 0.1 then off.Unit else c.look
						if off.Magnitude < r + 1.5 then
							local far = S.way(op, way, r + 2.5 - off.Magnitude, o)
							S.move(o, op + way * far)
							H.slow(o, 0.3, 0.6)
						end
					end
				end
				if small(m) then
					local at = H.monsterPos(m)
					local off = V(at.X - mid.X, 0, at.Z - mid.Z)
					if off.Magnitude > r - 1 then
						S.move(m, V(mid.X, at.Y, mid.Z) + off.Unit * (r - 1.2))
					end
				end
				return true
			end, function()
				over = true
				c.say("gone", { at = mid })
			end)
			return
		end
		local r = ab.radius
		local inside: { any }, is: { [any]: boolean } = {}, {}
		local function take()
			for _, m in H.monstersIn(pos, r - 1.5) do
				if not is[m] and #inside < 14 then
					is[m] = true
					table.insert(inside, m)
					H.provoke(m, c.player, ab.duration)
				end
			end
		end
		take()
		c.say("shut", { at = pos, radius = r, left = ab.duration, k = #inside })
		for _, m in inside do
			c.hit(m, 0.3, pos, true)
		end
		H.addGuard(c.player, 0.8, ab.duration)
		local felt = 0
		c.onBlow(ab.duration, function(o: any)
			if over or felt >= 8 then
				return false
			end
			if is[o] then
				felt += 1
				for _, m in inside do
					if m ~= o and S.alive(m) then
						c.hit(m, 0.09, pos, true)
					end
				end
				if #inside > 1 then
					c.say("felt", { at = H.monsterPos(o) or pos, k = felt, targets = T.spotsOf(inside) })
				end
			end
			return true
		end)
		local function shut(byItself: boolean?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local n = 0
			for _, m in inside do
				if S.alive(m) then
					n += 1
				end
			end
			local share = if byItself then 0.4 else 0.5 + math.min(0.32, math.max(0, n - 1) * 0.08)
			c.say("close", { at = pos, radius = r, k = n, time = 0.24 })
			for _, m in inside do
				local mp = H.monsterPos(m)
				if mp and S.alive(m) and small(m) then
					local off = V(mp.X - pos.X, 0, mp.Z - pos.Z)
					if off.Magnitude > 4.5 then
						S.fly(c, m, V(pos.X, mp.Y, pos.Z) + off.Unit * 3.6, 0.5, 0.22, nil, nil, 0.7)
					end
				end
			end
			c.after(0.24, function()
				for _, m in inside do
					if S.alive(m) then
						c.hit(m, share, pos)
						if small(m) then
							H.stun(m, 0.8)
						else
							S.open(m, 0.1, 3)
						end
					end
				end
			end)
		end
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			take()
			for _, m in inside do
				local mp = H.monsterPos(m)
				if mp and S.alive(m) and small(m) then
					local off = V(mp.X - pos.X, 0, mp.Z - pos.Z)
					if off.Magnitude > r - 0.5 then
						S.move(m, V(pos.X, mp.Y, pos.Z) + off.Unit * (r - 1.2))
					end
				end
			end
			return true
		end, function(ok: boolean)
			if ok then
				shut(true)
			end
		end)
		c.again(ab.duration, "SHUT", function()
			shut()
		end)
	end

	-- ══ a thing stands up before you, and your own blows do the rest ══════════
	-- slab: the first blow sends it flying the way you strike. bell: each blow rings it, all round. crystal:
	-- each blow breaks splinters off that find whoever is near; the last bursts it
	function R.kickable(c, ab, form)
		local pos, look = c.root.Position, c.look
		local at = pos + look * math.max(3, H.clearDistance(pos, look, 5.5))
		local over, struck = false, 0
		local most = ab.uses or 1
		c.say("rise", { at = at, dir = look, left = ab.duration, radius = ab.radius, k = most, time = CONTACT })
		c.after(CONTACT, function()
			for _, m in H.monstersIn(at, 4) do
				c.hit(m, 0.3, pos)
				if small(m) then
					H.push(m, pos, { knock = 20, launch = true })
				end
			end
		end)
		local function finish()
			if over then
				return
			end
			over = true
			c.say("fall", { at = at, dir = look })
			for _, m in H.monstersIn(at, 7) do
				c.hit(m, 0.26, at, true)
			end
		end
		c.onSwing(ab.duration, function(way: any, _reach: any, heavy: any)
			if over then
				return false
			end
			local here = c.root.Position
			local off = V(at.X - here.X, 0, at.Z - here.Z)
			local dir = if typeof(way) == "Vector3" and way.Magnitude > 0.1 then flat(way) else facing(c)
			if off.Magnitude > 9 or (off.Magnitude > 2.5 and off.Unit:Dot(dir) < 0.1) then
				return true
			end
			struck += 1
			if form == "slab" then
				over = true
				local far, wall = S.way(at, dir, ab.range)
				local time = math.clamp(far / 72, 0.12, 0.6)
				c.say("shove", { at = at, to = at + dir * far, dir = dir, time = time, k = if heavy then 2 else 1 })
				local seen = {}
				local t = 0
				c.run(time + 0.1, 0.05, function()
					t += 0.05
					local p = at + dir * far * math.min(1, t / time)
					for _, m in H.monstersIn(p, 3.6) do
						if not seen[m] then
							seen[m] = true
							c.hit(m, if heavy then 0.85 else 0.75, p - dir * 3)
							if small(m) then
								H.push(m, p - dir * 3, { knock = 44 })
							else
								S.open(m, 0.1, 3)
							end
						end
					end
					return t < time
				end, function()
					local e = at + dir * far
					c.say("break", { at = e, dir = dir, k = if wall then 1 else 0 })
					if wall then
						for _, m in H.monstersIn(e, 7) do
							c.hit(m, 0.2, e, true)
						end
					end
				end)
				return false
			end
			c.after(CONTACT, function()
				if form == "bell" then
					c.say("ring", { at = at, radius = ab.radius, k = struck, of = most })
					local list = H.monstersIn(at, ab.radius)
					c.all(list, 0.17, at, true)
					for _, m in list do
						if small(m) then
							H.stun(m, 0.35)
						end
					end
				else
					local list = H.monstersIn(at, ab.radius)
					local spots = {}
					for i = 1, 3 do
						local m = list[(i - 1) % math.max(1, #list) + 1]
						if m then
							c.hit(m, 0.07, at, i > 1)
							table.insert(spots, m)
						end
					end
					c.say("chip", { at = at, k = struck, of = most, targets = T.spotsOf(spots) })
				end
				if struck >= most and not over then
					over = true
					c.say("burst", { at = at, radius = ab.radius * 0.7 })
					c.all(H.monstersIn(at, ab.radius * 0.7), if form == "bell" then 0.26 else 0.3, at)
				end
			end)
			return struck < most
		end)
		c.after(ab.duration, finish)
	end

	-- ══ thrown up, and caught ════════════════════════════════════════════════
	-- axe: it springs off the foe, high, and comes down where the ring closes. Be there and you throw it again
	-- at once, harder, up to three times. spear: it goes through them and stands in the floor behind: pull it
	-- out in time and the floor comes with it, and it is soon ready again
	function R.catch(c, ab, form)
		if form == "spear" then
			local pos, look = c.root.Position, c.look
			local far = math.max(6, H.clearDistance(pos, look, ab.range))
			local at = pos + look * far
			local time = math.clamp(far / 110, 0.12, 0.35)
			c.say("toss", { at = pos, to = at, dir = look, time = time, k = 1 })
			c.after(time * 0.6, function()
				c.all(H.along(pos, look, far, 2.4), 0.5, pos)
			end)
			c.after(time, function()
				local spot = floorAt(c, at - look * 1.5)
				c.say("stand", { at = spot, left = ab.duration, radius = 5 })
				local t0 = os.clock()
				c.run(ab.duration, 0.05, function()
					if flatFar(c.root.Position, spot) > 5 then
						return true
					end
					c.say("pull", { at = spot, radius = ab.radius, k = 1 })
					for _, m in H.monstersIn(spot + V(0, 3, 0), ab.radius) do
						c.hit(m, 0.6, spot)
						if small(m) then
							H.push(m, spot, { launch = true, knock = 14 })
							m.airUntil = os.clock() + 1
						else
							S.open(m, 0.1, 3)
						end
					end
					S.ready(c, math.max(0.4, 1.6 - (os.clock() - t0)))
					return false
				end, function(ok: boolean)
					if ok then
						c.say("left", { at = spot })
					end
				end)
			end)
			return
		end
		local SHARE = { 0.52, 0.34, 0.44 }
		local n = 0
		local throw: any
		function throw(aim: any)
			n += 1
			local mine = n
			local from = c.root.Position
			local m = T.picked(c, aim, ab.range) or S.ahead(c, ab.range)
			local mp = m and H.monsterPos(m)
			local to = mp or (from + T.toward(c, aim) * ab.range * 0.6)
			local time = math.clamp((to - from).Magnitude / 90, 0.1, 0.35)
			c.say("toss", { at = from, to = to, dir = flat(to - from), time = time, k = n })
			c.after(time, function()
				if m then
					c.hit(m, SHARE[mine], from)
					for _, o in H.monstersIn(to, 6) do
						if o ~= m then
							c.hit(o, SHARE[mine] * 0.5, to, true)
						end
					end
					if not small(m) then
						S.open(m, 0.08, 2)
					end
				end
				if mine >= 3 then
					c.say("done", { at = to })
					return
				end
				-- (off it, up, and down a few steps from where you stand now)
				local here = c.root.Position
				local spot = here
				for _ = 1, 5 do
					local way = turn(T.toward(c, aim), (rng:NextNumber() - 0.5) * 3.4)
					local far = S.way(here, way, 8 + rng:NextNumber() * 4)
					spot = here + way * far
					if far > 6 then
						break
					end
				end
				local floor = floorAt(c, spot)
				local AIR = 1.25
				c.say("up", { at = to, to = floor, time = AIR, radius = 4.6, k = mine })
				c.after(AIR, function()
					if flatFar(c.root.Position, floor) <= 5.2 then
						c.say("caught", { at = c.root.Position, k = mine })
						c.after(0.12, function()
							throw(nil)
						end)
					else
						c.say("stuck", { at = floor })
						c.all(H.monstersIn(floor + V(0, 3, 0), 5), 0.3, floor, true)
					end
				end)
			end)
		end
		throw(c.aim)
	end
end
