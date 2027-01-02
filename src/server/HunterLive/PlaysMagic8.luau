--[[
	PLAYS OF SHOT AND SPELL, ON THE SERVER: the great ones of the subclasses and the Monarchs' pupils
	(BitLeveling, ORIGINAL). Hunter/PlaysMagic8 says what each is. Installed by server/HunterLive/PlaysMagic with
	what those before it made (M).

		mountain       hangs, falls, stands, breaks
		whitesky       strikes whoever moves, and whoever you hit
		constellation  five stars you set, and the picture falls
		leafpage       floats down, they stick to it, it turns
		twinsuns       roll in from both sides; press as they meet
		bellows        five blasts, each longer
		horizon        out, once round the world, and from behind you
		skycrack       three shots at the sky, and it breaks
		ninth          eight stick, the ninth sets them off
		icecrown       shuts them in, closes twice, bursts
		gusts          four throws, each the way you look
		spearline      lightning between you and where it stands

	All of a play's hits on one foe come to about 1.1 of the move when it is played well: an A-rank's whole
	cast stays under Scaling.RANKED_MOST by that. S is server/HunterLive/PlaysBlades' own set (fly, limp, move).
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, S, flat, small, rng = T.H, T.S, T.flat, T.small, T.rng
	local V = Vector3.new
	local level, quiet = M.level, M.quiet
	local clock = os.clock
	local MOST = 14 -- (foes one of these moves about at once)

	local function round(a: number): Vector3
		return V(math.cos(a), 0, math.sin(a))
	end
	local function flung(list: { any }, from: Vector3)
		for i, m in list do
			if i <= MOST and small(m) and m.hum.Health > 0 then
				H.push(m, from, { launch = true })
				m.airUntil = clock() + 0.9
			end
		end
	end
	-- thrown `far` studs along a way (as far as there is room)
	local function thrown(c: any, m: any, way: Vector3, far: number, high: number, time: number, met: any?): boolean
		local mp = H.monsterPos(m)
		if not mp or not small(m) or m.hum.Health <= 0 then
			return false
		end
		local free = S.way(mp, way, far, m)
		S.fly(c, m, mp + way * math.max(0, free - 0.5), high, time, met, nil, 0.4)
		return free < far - 1 -- (something was in the way)
	end
	-- a spot that goes after your aim, no faster than `fast`, no farther from you than `range`
	local function chase(c: any, at: Vector3, range: number, fast: number, dt: number): Vector3
		local goal = M.aimNow(c, range)
		local off = V(goal.X - at.X, 0, goal.Z - at.Z)
		return if off.Magnitude < fast * dt then V(goal.X, at.Y, goal.Z) else at + off.Unit * fast * dt
	end

	-- ══ mountain ═════════════════════════════════════════════════════════════
	function R.mountain(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local hang, fell, over = 2.4, false, false
		c.msg.steer = hang
		c.say("hang", { at = at, dir = c.look, radius = ab.radius, left = hang + 0.6, time = 0.7 })
		local function breaks(share: number)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("split", { at = at, radius = ab.radius, time = 0.26 })
			c.after(0.26, function()
				local list = H.monstersIn(at, ab.radius * 1.4)
				c.all(list, share, at)
				flung(list, at)
				c.say("burst", { at = at, radius = ab.radius * 1.4, targets = T.spotsOf(list), k = share })
			end)
		end
		local function falls()
			if fell then
				return
			end
			fell = true
			c.stopWaiting()
			c.say("fall", { at = at, radius = ab.radius, time = 0.32 })
			c.after(0.32, function()
				local list = H.monstersIn(at, ab.radius)
				c.all(list, 0.78, at + V(0, 20, 0))
				for i, m in list do
					local mp = H.monsterPos(m)
					if mp and small(m) and i <= MOST and m.hum.Health > 0 then
						-- (out from under it: nobody stands in a mountain)
						local off = V(mp.X - at.X, 0, mp.Z - at.Z)
						local way = if off.Magnitude > 0.5 then off.Unit else round(i * 2.4)
						thrown(c, m, way, math.max(2, ab.radius * 0.95 - off.Magnitude), 2, 0.3)
						H.stun(m, 1.4)
					end
				end
				c.say("land", { at = at, radius = ab.radius, left = ab.duration + 0.6, targets = T.spotsOf(list) })
				c.after(0.25, function()
					c.again(ab.duration - 0.3, "BREAK IT", function()
						breaks(0.36)
					end)
				end)
				c.after(ab.duration, function()
					breaks(0.2)
				end)
			end)
		end
		local ticks = 0
		c.run(hang, 0.1, function()
			if fell then
				return false
			end
			ticks += 1
			at = chase(c, at, ab.range, 17, 0.1)
			if ticks % 2 == 0 then
				c.say("over", { at = at, time = 0.22 })
			end
			return true
		end, function(ok: boolean)
			if ok then
				falls()
			end
		end)
		c.again(hang - 0.05, "DROP IT", function()
			falls()
		end)
	end

	-- ══ whitesky ═════════════════════════════════════════════════════════════
	function R.whitesky(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local was: { [any]: Vector3 } = {}
		local cool: { [any]: number } = {}
		local n: { [any]: number } = {}
		local over, ticks = false, 0
		c.say("white", { at = at, dir = c.look, radius = ab.radius, left = ab.duration + 0.7 })
		local function strike(list: { any })
			local spots = {}
			for _, m in list do
				local mp = H.monsterPos(m)
				if mp and (n[m] or 0) < 5 and clock() >= (cool[m] or 0) then
					n[m] = (n[m] or 0) + 1
					cool[m] = clock() + 0.42
					quiet(c, c.hit, m, 0.11, mp + V(0, 20, 0), n[m] > 1)
					table.insert(spots, { mp.X, mp.Y, mp.Z })
				end
			end
			if #spots > 0 then
				c.say("strike", { at = at, radius = ab.radius, targets = spots })
			end
		end
		local function all()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("blind", { at = at, radius = ab.radius, time = 0.34 })
			c.after(0.34, function()
				local list = H.monstersIn(at, ab.radius)
				c.all(list, 0.45, at + V(0, 20, 0))
				for _, m in list do
					if small(m) then
						H.stun(m, 1)
					end
				end
				c.say("down", { at = at, radius = ab.radius, targets = T.spotsOf(list) })
			end)
		end
		c.onBlow(ab.duration, function(m: any)
			if over then
				return false
			end
			local mp = H.monsterPos(m)
			if not c.mine and mp and level(mp, at) < ab.radius + 1 then
				strike({ m })
			end
			return true
		end)
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			ticks += 1
			if ticks % 3 == 0 then
				local list = {}
				for _, m in H.monstersIn(at, ab.radius) do
					local mp = H.monsterPos(m)
					if mp then
						-- (three studs a second is a step; whoever only turns on the spot is left be)
						if was[m] and level(was[m], mp) > 0.9 then
							table.insert(list, m)
						end
						was[m] = mp
					end
				end
				strike(list)
			end
			if ticks % 10 == 0 then
				c.all(H.monstersIn(at, ab.radius), 0.03, at, true)
			end
			return true
		end, function(ok: boolean)
			if ok then
				all()
			end
		end)
		c.again(ab.duration - 0.05, "ALL OF IT", function()
			all()
		end)
	end

	-- ══ constellation ════════════════════════════════════════════════════════
	-- inside a shape of corners (x, z)?
	local function inside(p: Vector3, list: { Vector3 }): boolean
		local is = false
		local j = #list
		for i = 1, #list do
			local a, b = list[i], list[j]
			if (a.Z > p.Z) ~= (b.Z > p.Z) and p.X < (b.X - a.X) * (p.Z - a.Z) / (b.Z - a.Z) + a.X then
				is = not is
			end
			j = i
		end
		return is
	end
	local function besideLine(p: Vector3, a: Vector3, b: Vector3): number
		local ab = V(b.X - a.X, 0, b.Z - a.Z)
		local k = math.clamp(V(p.X - a.X, 0, p.Z - a.Z):Dot(ab) / math.max(0.01, ab:Dot(ab)), 0, 1)
		return level(p, a + ab * k)
	end
	function R.constellation(c, ab, _form)
		-- (right where you aim: whoever draws wants the corner there, not on the nearest foe)
		local first = M.aimNow(c, ab.range)
		local stars: { Vector3 } = {}
		local over, mine = false, 0
		c.msg.steer = ab.duration
		c.say("night", { at = first, dir = c.look, radius = ab.radius, left = ab.duration + 1.6 })
		local function star(p: Vector3)
			table.insert(stars, p)
			c.say("star", { at = p, to = stars[#stars - 1] or p, k = #stars, of = ab.count, left = ab.duration + 1.4 })
			c.after(0.16, function()
				c.all(H.monstersIn(p, 4.6), 0.07, p, true)
			end)
		end
		local function falls()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			-- (the corners in their order round the middle, so that the lines never cross)
			local mid = V(0, 0, 0)
			for _, p in stars do
				mid += p / #stars
			end
			local ring = table.clone(stars)
			table.sort(ring, function(a, b)
				return math.atan2(a.Z - mid.Z, a.X - mid.X) < math.atan2(b.Z - mid.Z, b.X - mid.X)
			end)
			local far = 5
			for _, p in ring do
				far = math.max(far, level(p, mid))
			end
			local corners = {}
			for _, p in ring do
				table.insert(corners, { p.X, p.Y, p.Z })
			end
			c.say("figure", { at = mid, radius = far, time = 0.32, targets = corners })
			c.after(0.32, function()
				local hit = {}
				for _, m in H.monstersIn(mid, far + 6) do
					local mp = H.monsterPos(m)
					if mp then
						local near = math.huge
						for i, p in ring do
							near = math.min(near, besideLine(mp, p, ring[i % #ring + 1]))
						end
						if inside(mp, ring) then
							c.hit(m, 0.68 + 0.28 * mine / (ab.count - 1), mid + V(0, 20, 0))
							table.insert(hit, m)
						elseif near < 4 then
							c.hit(m, 0.55 + 0.16 * mine / (ab.count - 1), mid + V(0, 20, 0))
							table.insert(hit, m)
						end
					end
				end
				flung(hit, mid)
				c.say("falls", { at = mid, radius = far, targets = T.spotsOf(hit), k = math.min(1, #hit / 5) })
			end)
		end
		star(first)
		c.show({ pips = 1, of = ab.count })
		c.again(ab.duration - 0.6, "NEXT STAR", function()
			if over or #stars >= ab.count then
				return false
			end
			mine += 1
			star(M.aimNow(c, ab.range))
			c.show({ pips = #stars, of = ab.count })
			if #stars >= ab.count then
				c.after(0.3, falls)
				return false
			end
			return true
		end)
		c.after(ab.duration - 0.5, function()
			-- (what you didn't set sets itself, round the first)
			local left = ab.count - #stars
			for i = 1, left do
				star(first + round(i / left * 6.283) * ab.radius * 0.62)
			end
			if left > 0 then
				c.after(0.3, falls)
			end
		end)
	end

	-- ══ leafpage ═════════════════════════════════════════════════════════════
	function R.leafpage(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local fall, over, ticks = ab.duration, false, 0
		c.msg.steer = fall + 2.3
		c.say("page", { at = at, dir = c.look, radius = ab.radius, time = fall, left = fall + 3 })
		c.run(fall, 0.1, function()
			ticks += 1
			at = chase(c, at, ab.range, 13, 0.1)
			if ticks % 2 == 0 then
				c.say("drift", { at = at, time = 0.22 })
				for _, m in H.monstersIn(at, ab.radius) do
					H.slow(m, 0.6, 0.4)
				end
			end
			return true
		end, function(ok: boolean)
			if not ok then
				return
			end
			local held = H.monstersIn(at, ab.radius)
			c.all(held, 0.5, at + V(0, 10, 0))
			for _, m in held do
				if small(m) then
					H.stun(m, 2.4)
					S.limp(m, V(1, 0, 0), 2.2)
				end
			end
			c.say("land", { at = at, radius = ab.radius, left = 2.4, targets = T.spotsOf(held) })
			local function turns(share: number)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local way = T.facing(c)
				c.say("turn", { at = at, dir = way, radius = ab.radius, time = 0.3 })
				c.after(0.3, function()
					local list = {}
					for _, m in held do
						if m.hum.Health > 0 and H.monsterPos(m) then
							table.insert(list, m)
						end
					end
					for _, m in H.monstersIn(at, ab.radius) do
						if not table.find(list, m) then
							table.insert(list, m)
						end
					end
					for i, m in list do
						c.hit(m, share, at)
						if i <= MOST then
							thrown(c, m, way, 13, 7, 0.6)
						end
					end
					c.say("flung", { at = at, dir = way, radius = ab.radius, targets = T.spotsOf(list) })
				end)
			end
			c.again(2, "TURN THE PAGE", function()
				turns(0.62)
			end)
			c.after(2.05, function()
				turns(0.42)
			end)
		end)
	end

	-- ══ twinsuns ═════════════════════════════════════════════════════════════
	function R.twinsuns(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.4)
		local way = c.look
		local side = V(-way.Z, 0, way.X)
		local wide = ab.radius * 1.9
		local time, t, over = ab.duration, 0, false
		local seen: { [any]: boolean } = {}
		local pushed: { [any]: number } = {}
		c.say("rise", { at = at, dir = way, radius = wide, width = ab.width, time = time, left = time + 0.6 })
		-- (slow at first, then faster and faster: how far each still is from the middle)
		local function off(k: number): number
			return wide * (1 - k * k)
		end
		local function meet(good: boolean)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local left = off(math.min(1, t / time))
			local hit = {}
			for _, o in { 1, -1 } do
				for _, m in H.monstersIn(at + side * left * o, ab.radius * 1.15) do
					if not table.find(hit, m) then
						table.insert(hit, m)
					end
				end
			end
			-- (far apart, each bursts by itself, and it is half of it)
			local share = if good then 0.94 elseif left > ab.width then 0.42 else 0.66
			c.all(hit, share, at)
			flung(hit, at)
			c.say("meet", { at = at, dir = way, radius = ab.radius * 1.3, width = left, k = if good then 1 else 0, targets = T.spotsOf(hit) })
		end
		c.run(time, 0.05, function()
			if over then
				return false
			end
			t += 0.05
			local left = off(math.min(1, t / time))
			for _, o in { 1, -1 } do
				local p = at + side * left * o
				for _, m in H.monstersIn(p, ab.width + 1.2) do
					if not seen[m] then
						seen[m] = true
						c.hit(m, 0.2, p + side * o * 4)
					end
					local mp = H.monsterPos(m)
					if mp and small(m) and m.hum.Health > 0 and (pushed[m] or 0) < 40 then
						-- (it rolls them along before it)
						pushed[m] = (pushed[m] or 0) + 1
						local along = V(mp.X - at.X, 0, mp.Z - at.Z):Dot(side) * o
						local want = math.max(0, left - ab.width * 0.8)
						if along > want then
							local step = math.min(1.8, along - want)
							if H.clearDistance(mp, side * -o, step + 1.5) >= step then
								S.move(m, mp - side * o * step)
							end
							H.stun(m, 0.25)
						end
					end
				end
			end
			return true
		end, function(ok: boolean)
			if ok then
				-- (a breath's grace after they touch: whoever presses on the flash was right)
				c.after(0.12, function()
					meet(false)
				end)
			end
		end)
		c.again(time + 0.1, "NOW", function()
			meet(t > time - 0.3)
		end, time * 0.65) -- (before that they are too far apart to touch anybody)
	end

	-- ══ bellows ══════════════════════════════════════════════════════════════
	function R.bellows(c, ab, _form)
		local n, nextAt, over = 0, 0, false
		-- (however many blasts there are, together they come to as much)
		local whole = 1.15 / (0.14 * ab.count + 0.015 * ab.count * (ab.count + 1))
		c.msg.steer = ab.duration
		c.say("stand", { at = c.root.Position, dir = c.look, left = ab.duration + 0.5 })
		local function pump(good: boolean)
			if over or clock() < nextAt then
				return
			end
			n += 1
			nextAt = clock() + 0.3
			local k = n
			local me, way = c.root.Position, T.facing(c)
			local len = H.clearDistance(me, way, ab.range * (0.6 + 0.17 * k))
			local w = ab.width * (1 + 0.12 * k)
			c.say("blow", { at = me, dir = way, range = len, width = w, k = k, of = ab.count })
			c.show({ pips = ab.count - n, of = ab.count })
			c.after(0.1, function()
				local list = H.along(me, way, len, w)
				c.all(list, (0.14 + 0.03 * k) * whole * (if good then 1 else 0.75), me, k > 1 and k < ab.count)
				for i, m in list do
					if i <= MOST and small(m) then
						H.push(m, me, { knock = if k == ab.count then 46 else 16 })
					end
				end
				c.say("burn", { at = me, dir = way, k = k, targets = T.spotsOf(list) })
			end)
			if n >= ab.count then
				over = true
				c.stopWaiting()
			end
		end
		pump(true)
		c.again(ab.duration, "PUMP", function()
			pump(true)
			return not over
		end)
		local idle = 0
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			-- (left alone they breathe by themselves, once a second, and not so hot)
			idle += 0.1
			if clock() > nextAt + 0.7 and idle > 0.6 then
				idle = 0
				pump(false)
			end
			return not over
		end)
	end

	-- ══ horizon ══════════════════════════════════════════════════════════════
	function R.horizon(c, ab, _form)
		local me, way = c.root.Position, c.look
		local t, back = 0, false
		c.msg.steer = ab.duration + 0.4
		c.say("shot", { at = me, dir = way, range = ab.range * 1.6, width = ab.width, time = 0.3, left = ab.duration + 1.2 })
		c.after(0.08, function()
			c.all(H.along(me, way, H.clearDistance(me, way, ab.range), ab.width), 0.2, me)
		end)
		local function comes()
			if back then
				return
			end
			back = true
			c.stopWaiting()
			local k = math.min(1, t / ab.duration)
			local here, dir = c.root.Position, T.facing(c)
			local from = here - dir * 26
			local L = 26 + H.clearDistance(here, dir, ab.range)
			c.say("line", { at = from, dir = dir, range = L, width = ab.width * 1.6, time = 0.3 })
			c.after(0.3, function()
				c.say("back", { at = from, dir = dir, range = L, width = ab.width * 1.6, time = 0.36, k = k })
				local gone, seen = 0, {}
				c.run(0.4, 0.05, function()
					gone = math.min(L, gone + L / 7)
					for _, m in H.along(from, dir, gone, ab.width * 1.6) do
						if not seen[m] then
							seen[m] = true
							c.hit(m, 0.55 + 0.4 * k, from)
							if small(m) then
								H.push(m, H.monsterPos(m) - dir * 4, { knock = 38 })
							end
							local mp = H.monsterPos(m)
							if mp then
								c.say("through", { at = mp, dir = dir })
							end
						end
					end
					return gone < L
				end)
			end)
		end
		c.run(ab.duration, 0.1, function()
			t += 0.1
			return not back
		end, function(ok: boolean)
			if ok then
				comes()
			end
		end)
		c.again(ab.duration - 0.05, "CALL IT BACK", function()
			if t < 0.35 then
				return true
			end
			comes()
			return
		end)
	end

	-- ══ skycrack ═════════════════════════════════════════════════════════════
	function R.skycrack(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local n, over, nextAt = 0, false, 0
		c.msg.steer = ab.duration
		local function shot(p: Vector3)
			n += 1
			nextAt = clock() + 0.95
			local k = n
			c.show({ pips = ab.count - n, of = ab.count })
			c.say("shot", { at = c.root.Position, to = p, dir = c.look, radius = ab.radius, k = k, of = ab.count, left = ab.duration + 1.4 })
			c.after(0.3, function()
				local list = H.monstersIn(p, ab.radius * 0.6)
				c.all(list, 0.45 / ab.count, p + V(0, 20, 0), true)
				c.say("bolt", { at = p, radius = ab.radius * 0.6, k = k, targets = T.spotsOf(list) })
				if k >= ab.count then
					over = true
					c.stopWaiting()
					at = p
					c.after(0.3, function()
						c.say("breaks", { at = at, radius = ab.radius, time = 0.42 })
						c.after(0.42, function()
							local all = H.monstersIn(at, ab.radius)
							c.all(all, 0.68, at + V(0, 20, 0))
							flung(all, at)
							c.say("shards", { at = at, radius = ab.radius, targets = T.spotsOf(all) })
						end)
					end)
				end
			end)
		end
		shot(at)
		c.again(ab.duration, "SHOOT THE SKY", function()
			if n >= ab.count then
				return false
			end
			if clock() > nextAt - 0.6 then
				shot(M.aimNow(c, ab.range))
			end
			return n < ab.count
		end)
		c.run(ab.duration, 0.1, function()
			-- (left alone, they follow by themselves, on the same spot)
			if n < ab.count and clock() > nextAt then
				shot(at)
			end
			return n < ab.count
		end)
	end

	-- ══ ninth ════════════════════════════════════════════════════════════════
	function R.ninth(c, ab, _form)
		local stuck: { [any]: number } = {}
		local n, over = 0, false
		c.msg.steer = ab.duration
		c.say("eight", { at = c.root.Position, dir = c.look, k = ab.count, left = ab.duration + 1 })
		local function last()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("call", { at = c.root.Position, dir = T.facing(c), time = 0.42 })
			c.after(0.42, function()
				local spot = M.aimNow(c, ab.range)
				-- (it goes to whoever carries most, if your aim doesn't say otherwise)
				local best, most = nil, 0
				for m, k in stuck do
					local mp = H.monsterPos(m)
					if m.hum.Health > 0 and mp and level(mp, c.root.Position) < ab.range * 1.4 then
						local v = k - level(mp, spot) * 0.1
						if not best or v > most then
							best, most = m, v
						end
					end
				end
				local bp = best and H.monsterPos(best)
				local at = if bp then V(bp.X, spot.Y, bp.Z) else spot
				local list = H.monstersIn(at, ab.radius)
				for m in stuck do
					local mp = H.monsterPos(m)
					if m.hum.Health > 0 and mp and not table.find(list, m) and level(mp, at) < ab.range then
						table.insert(list, m)
					end
				end
				for _, m in list do
					c.hit(m, 0.32 + 0.4 * (stuck[m] or 0) / ab.count, at + V(0, 20, 0))
				end
				flung(list, at)
				c.say("ninth", { at = c.root.Position, to = at, radius = ab.radius, targets = T.spotsOf(list) })
			end)
		end
		local t = 0
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			t += 0.1
			if t >= 0.35 + n * 0.27 and n < ab.count then
				n += 1
				local spot = M.aimNow(c, ab.range)
				local m = M.nearestOf(H.monstersIn(spot, 9), spot) or H.nearestAhead(c.root.Position, T.facing(c), ab.range, 0.5)
				local mp = m and H.monsterPos(m)
				c.say("spear", { at = c.root.Position, to = mp or spot, dir = T.facing(c), k = n, of = ab.count, time = 0.14, good = mp ~= nil or nil })
				c.show({ pips = ab.count - n, of = ab.count })
				if m then
					c.after(0.14, function()
						if m.hum.Health > 0 then
							stuck[m] = (stuck[m] or 0) + 1
							c.hit(m, 0.4 / ab.count, c.root.Position, true)
						end
					end)
				end
			end
			return n < ab.count or t < 0.35 + ab.count * 0.27 + 0.2
		end, function(ok: boolean)
			if ok then
				last()
			end
		end)
		c.again(ab.duration - 0.05, "THE NINTH", function()
			last()
		end)
	end

	-- ══ icecrown ═════════════════════════════════════════════════════════════
	function R.icecrown(c, ab, _form)
		local at = c.smartAim(8, 0)
		at = c.root.Position:Lerp(at, 0.35)
		local r, n, over, busy = ab.radius, 0, false, 0
		local ins: { [any]: boolean } = {}
		local bite = 0.18 / (ab.duration / 0.5)
		c.say("crown", { at = at, dir = c.look, radius = r, left = ab.duration + 0.8 })
		for i, m in H.monstersIn(at, r) do
			if small(m) and i <= MOST then
				ins[m] = true
			end
		end
		local function bursts()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("ring", { at = at, radius = r, time = 0.22 })
			c.after(0.22, function()
				local list = H.monstersIn(at, ab.radius)
				c.all(list, 0.5, at)
				flung(list, at)
				c.say("burst", { at = at, radius = ab.radius, width = r, targets = T.spotsOf(list) })
			end)
		end
		local function closes(share: number)
			n += 1
			busy = clock() + 0.45
			local was = r
			r = ab.radius * (1 - 0.56 * n / ab.count)
			c.say("close", { at = at, radius = r, width = was, k = n, time = 0.2 })
			c.show({ pips = ab.count - n, of = ab.count })
			c.after(0.2, function()
				local list = H.monstersIn(at, was + 1)
				c.all(list, share, at)
				for _, m in list do
					H.slow(m, 0.5, 1.2)
				end
			end)
		end
		local ticks = 0
		c.run(ab.duration, 0.1, function(left: number)
			if over then
				return false
			end
			ticks += 1
			local list = H.monstersIn(at, ab.radius + 3)
			for _, m in list do
				local mp = H.monsterPos(m)
				local far = mp and level(mp, at) or 0
				if mp and ins[m] and far > r - 0.6 and m.hum.Health > 0 then
					-- (nobody gets out, and as it closes they are pushed in)
					local want = math.max(far - 1.6, r - 0.8)
					S.move(m, V(at.X, mp.Y, at.Z) + flat(mp - at) * want)
				end
			end
			if ticks % 5 == 0 then
				c.all(list, bite, at, true)
			end
			-- (left alone it closes by itself, late, and not so hard)
			if left < ab.duration * (0.62 - n * 0.54 / ab.count) and n < ab.count then
				closes(0.32 / ab.count)
			end
			return true
		end, function(ok: boolean)
			if ok then
				bursts()
			end
		end)
		c.again(ab.duration - 0.05, "TIGHTER", function()
			if over then
				return false
			elseif clock() < busy then
				return true
			elseif n < ab.count then
				closes(0.48 / ab.count)
				return true
			end
			bursts()
			return false
		end)
	end

	-- ══ gusts ════════════════════════════════════════════════════════════════
	function R.gusts(c, ab, _form)
		local at = c.smartAim(ab.range, ab.radius * 0.5)
		local them: { [any]: boolean } = {}
		local hurt: { [any]: number } = {} -- (how often one has been thrown into something)
		local n, nextAt = 0, 0
		c.msg.steer = ab.duration
		c.say("gale", { at = at, dir = c.look, radius = ab.radius, left = ab.duration + 0.6 })
		local function gust(k: number)
			n += 1
			nextAt = clock() + 0.5
			local last = n >= ab.count
			-- (the wind stays with those it has: whoever was thrown out of it once is thrown again)
			local list = H.monstersIn(at, ab.radius)
			local mid, many = V(0, 0, 0), 0
			for m in them do
				local mp = H.monsterPos(m)
				if m.hum.Health > 0 and mp and level(mp, at) < ab.radius * 2.6 then
					if not table.find(list, m) then
						table.insert(list, m)
					end
				end
			end
			for _, m in list do
				them[m] = true
				local mp = H.monsterPos(m)
				if mp then
					mid += V(mp.X, 0, mp.Z)
					many += 1
				end
			end
			if many > 0 then
				at = V(mid.X / many, at.Y, mid.Z / many)
			end
			local way = T.facing(c)
			c.say("gust", { at = at, dir = way, radius = ab.radius, k = n, of = ab.count, time = 0.4 })
			c.show({ pips = ab.count - n, of = ab.count })
			c.after(0.12, function()
				for i, m in list do
					if m.hum.Health > 0 and H.monsterPos(m) then
						c.hit(m, (if last then 0.4 else 0.57 / math.max(1, ab.count - 1)) * k, at - way * 6)
						if i <= MOST then
							local wall = thrown(c, m, way, if last then 17 else 11, if last then 6 else 2.5, 0.42, function(o: any, where: Vector3)
								if (hurt[o] or 0) < 3 then
									hurt[o] = (hurt[o] or 0) + 1
									c.hit(o, 0.05, where, true)
									c.say("bump", { at = where })
								end
							end)
							if wall then
								c.after(0.4, function()
									local mp = H.monsterPos(m)
									if mp and m.hum.Health > 0 and (hurt[m] or 0) < 3 then
										hurt[m] = (hurt[m] or 0) + 1
										c.hit(m, 0.07, mp - way * 3, true)
										H.stun(m, 0.8)
										c.say("bump", { at = mp })
									end
								end)
							end
						end
					end
				end
			end)
			if last then
				c.stopWaiting()
				c.after(0.5, function()
					c.say("still", { at = at })
				end)
			end
		end
		gust(1)
		c.again(ab.duration, "TURN THE WIND", function()
			if n < ab.count and clock() >= nextAt - 0.1 then
				gust(1)
			end
			return n < ab.count
		end)
		c.run(ab.duration, 0.1, function()
			if n < ab.count and clock() > nextAt + 0.75 then
				gust(0.75)
			end
			return n < ab.count
		end)
	end

	-- ══ spearline ════════════════════════════════════════════════════════════
	function R.spearline(c, ab, _form)
		local me = c.root.Position
		local at = c.smartAim(ab.range, 3)
		local over = false
		local n: { [any]: number } = {}
		c.say("throw", { at = me, to = at, dir = flat(at - me), time = 0.24, left = ab.duration + 0.9 })
		c.after(0.24, function()
			local list = H.monstersIn(at, ab.radius)
			c.all(list, 0.2, me)
			c.say("stand", { at = at, radius = ab.radius, targets = T.spotsOf(list) })
			local function back(share: number)
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local here = c.root.Position
				local way = flat(here - at)
				local L = level(here, at)
				c.say("back", { at = at, to = here, dir = way, time = 0.3 })
				c.after(0.14, function()
					local through = H.along(at - way * 3, way, L + 3, ab.width * 2)
					c.all(through, share, at)
					for i, m in through do
						if i <= MOST and small(m) then
							H.push(m, at, { knock = 30 })
						end
					end
					c.say("caught", { at = here, targets = T.spotsOf(through) })
				end)
			end
			local ticks = 0
			c.run(ab.duration, 0.1, function()
				if over then
					return false
				end
				ticks += 1
				if ticks % 3 ~= 0 then
					return true
				end
				local here = c.root.Position
				local L = level(here, at)
				-- (too far off, and it tears)
				if L > ab.range * 1.6 then
					return true
				end
				local list = {}
				for _, m in H.along(here, flat(at - here), L, ab.width * 2) do
					if (n[m] or 0) < 11 then
						n[m] = (n[m] or 0) + 1
						c.hit(m, 0.045, here, n[m] > 1)
						H.slow(m, 0.45, 0.5)
						table.insert(list, m)
					end
				end
				c.say("line", { at = here, to = at, time = 0.3, targets = T.spotsOf(list) })
				return true
			end, function(ok: boolean)
				if ok then
					back(0.42)
				end
			end)
			c.again(ab.duration - 0.05, "BACK TO YOU", function()
				back(0.52)
			end)
		end)
	end
end
