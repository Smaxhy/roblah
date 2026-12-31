--[[
	PLAYS OF THE GRAVECALLER, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysGrave says what each is.
	Installed by server/HunterLive/PlaysMagic4, with what that one and the others made for all of them (M).

		point    one:  a splinter in one foe: everyone raised goes for it, and it takes more
		         rush: they come up round one foe and all strike at once
		corpse   swap: trade places with one of them; burst: one runs in and bursts; drink: from each a little
		bones    wall, hands, cage, coat, hand (the giant one), gate
		wake     all: raise what fell, and three nameless with them; stand: all whole, and faster

	The raised are H.risen's (server/HunterLive/Risen). Nobody raised, or an NPC Hunter casting it: old
	bones do the same for a little less, so no key of theirs is ever empty.
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, flat, turn, small = T.H, T.flat, T.turn, T.small
	local V = Vector3.new
	local level, friends, mend = M.level, M.friends, M.mend
	local quiet, aimNow, rootsOf, shove, aimed = M.quiet, M.aimNow, M.rootsOf, M.shove, M.aimed

	local function alive(m: any): boolean
		return m.hum.Health > 0 and not m.removed
	end
	-- those of theirs that stand, the nearest first (an NPC Hunter has none)
	local function mine(c: any, n: number?): { any }
		return if H.risen and H.walking[c.player] then H.risen.list(c.player, n) else {}
	end
	local function where(r: any): Vector3?
		return H.risen and H.risen.posOf(r)
	end
	local function spotsOf(list: { any }, n: number?): { any }
		local out = {}
		for i, r in list do
			local p = i <= (n or 10) and where(r)
			if p then
				table.insert(out, T.v3t(p))
			end
		end
		return out
	end
	local function target(c: any, aim: any, range: number): any
		local m = T.picked(c, aim, range)
		return if m and alive(m) then m else T.nearest(c.root.Position, range)
	end
	local function toss(list: { any }, from: Vector3)
		for _, m in list do
			if small(m) and alive(m) then
				H.push(m, from, { launch = true })
			end
		end
	end

	-- ══ point ═════════════════════════════════════════════════════════
	local POINT: { [string]: (any, any) -> () } = {}
	function R.point(c, ab, form)
		POINT[form](c, ab)
	end
	function POINT.one(c: any, ab: any)
		local pos = c.root.Position
		local m = target(c, c.aim, ab.range)
		local mp = m and H.monsterPos(m)
		local dir = if mp and level(mp, pos) > 0.5 then flat(mp - pos) else T.toward(c, c.aim)
		local to = mp or pos + dir * H.clearDistance(pos, dir, ab.range)
		local time = math.clamp((to - pos).Magnitude / 150, 0.05, 0.4)
		c.say("throw", { at = pos, to = to, dir = dir, time = time, width = ab.width })
		c.after(time, function()
			if not m or not alive(m) then
				return
			end
			local at = H.monsterPos(m) or to
			c.hit(m, 0.8, pos)
			if not alive(m) then
				return
			end
			M.open(m, 1.12, ab.duration)
			local list = mine(c)
			if H.risen then
				H.risen.order(c.player, m, ab.duration, 1.15)
			end
			c.say("stick", { at = at, left = ab.duration, targets = spotsOf(list) })
			-- (the bone in it answers twice, whoever is there or not)
			for k = 1, 2 do
				c.after(0.5 * k, function()
					if alive(m) then
						c.hit(m, 0.12, at, true)
					end
				end)
			end
		end)
	end
	function POINT.rush(c: any, ab: any)
		local m = target(c, c.aim, ab.range)
		local at = m and H.monsterPos(m) or aimed(c, c.aim, ab.range)
		at = V(at.X, c.root.Position.Y, at.Z)
		local list = mine(c, 8)
		c.say("call", { at = c.root.Position, to = at, radius = ab.radius, time = 0.35, k = #list })
		if #list > 0 then
			H.risen.gather(c.player, at, ab.radius)
			if m then
				H.risen.order(c.player, m, ab.duration, 1.3)
			end
		end
		c.after(0.4, function()
			local here = m and alive(m) and H.monsterPos(m) or at
			local near = H.monstersIn(here, ab.radius)
			local n = math.max(1, #list)
			-- (together they are the move: more of them, more blows of it; nobody there, bones do)
			local whole = 0.72 + math.min(0.5, #list * 0.07)
			for i, r in if #list > 0 then list else { false } do
				c.after(0.06 * (i - 1), function()
					if r and m and alive(m) then
						H.risen.swing(r, m)
					end
					if m and alive(m) then
						c.hit(m, whole / n, r and where(r) or here, i > 1)
					end
					for _, o in H.monstersIn(here, ab.radius) do
						if o ~= m then
							c.hit(o, whole / n * 0.6, here, true)
						end
					end
				end)
			end
			for _, o in near do
				H.stun(o, if small(o) then (ab.stun or 0.6) * 1.4 else 0.3)
			end
			c.say("strike", { at = here, radius = ab.radius, k = #list, targets = T.spotsOf(near), units = spotsOf(list) })
		end)
	end

	-- ══ corpse ════════════════════════════════════════════════════════
	local CORPSE: { [string]: (any, any) -> () } = {}
	function R.corpse(c, ab, form)
		CORPSE[form](c, ab)
	end
	-- the one of theirs nearest where they aim (never the great one, if somebody else is there)
	local function chosen(c: any, at: Vector3, r: number): any
		local best, bd = nil, r
		for _, x in mine(c) do
			local p = where(x)
			if p and not x.till then
				local d = level(p, at) + (if x.e.g then 40 else 0)
				if d < bd or (best == nil and d < r + 40) then
					best, bd = x, d
				end
			end
		end
		return best
	end
	function CORPSE.swap(c: any, ab: any)
		local pos = c.root.Position
		local to = aimNow(c, ab.range)
		local r = chosen(c, to, ab.range)
		local there = r and where(r)
		local w = H.walking[c.player]
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 0.5)
		end
		if r and there and math.abs(there.Y - pos.Y) < 14 then
			local me = V(there.X, pos.Y + (there.Y - pos.Y) * 0, there.Z)
			local floor = H.under(V(there.X, there.Y + 2, there.Z))
			if floor and floor < 30 then
				local mine_ = H.under(pos)
				me = V(there.X, there.Y + 2 - floor + (if mine_ and mine_ < 10 then mine_ else 3), there.Z)
			end
			H.risen.place(r, pos)
			c.ch:PivotTo(CFrame.lookAt(me, me + c.look))
			there = me
		else
			local dir = if level(to, pos) > 2 then flat(to - pos) else T.facing(c)
			local far = H.clearDistance(pos, dir, math.min(ab.range, math.max(8, level(to, pos))))
			there = pos + dir * far
			c.ch:PivotTo(CFrame.lookAt(there :: Vector3, (there :: Vector3) + dir))
		end
		c.say("swap", { at = pos, to = there, radius = ab.radius, k = if r then 1 else 0 })
		local seen: { [any]: boolean } = {}
		for i, p in { there :: Vector3, pos } do
			local list = H.monstersIn(p, ab.radius)
			for _, m in list do
				c.hit(m, if seen[m] then 0.4 else 0.75, p, i == 2)
				seen[m] = true
				if i == 2 and small(m) then
					H.stun(m, 0.8) -- (they were at you: now they are at something with more teeth)
				end
			end
			c.say("bones", { at = p, radius = ab.radius, k = i, targets = T.spotsOf(list) })
		end
	end
	function CORPSE.burst(c: any, ab: any)
		local to = aimed(c, c.aim, ab.range)
		local r = chosen(c, to, 60)
		local from = r and where(r) or c.root.Position + turn(T.facing(c), 0.7) * 4
		local big = if r then math.clamp(0.85 + (r.size or 1) * 0.12, 0.9, 1.4) else 0.9
		local radius = ab.radius * big
		c.say("run", { at = from, to = to, time = ab.delay, radius = radius, k = if r then 1 else 0 })
		if r then
			H.risen.sink(r, 4, "gone")
		end
		c.after(ab.delay, function()
			local list = H.monstersIn(to, radius)
			local heart = T.nearest(to, radius)
			for _, m in list do
				c.hit(m, if m == heart then 1 else 0.8, to)
			end
			toss(list, to)
			c.say("burst", { at = to, radius = radius, targets = T.spotsOf(list) })
			-- (and the splinters come down)
			c.after(0.5, function()
				local under = H.monstersIn(to, radius * 1.15)
				c.all(under, 0.2, to, true)
				c.say("rain", { at = to, radius = radius * 1.15 })
			end)
		end)
	end
	function CORPSE.drink(c: any, ab: any)
		local pos = c.root.Position
		local list = mine(c, 8)
		local given = 0
		for _, r in list do
			local share = 0.12
			if r.hum.Health > r.hum.MaxHealth * 0.2 then
				r.hum.Health -= r.hum.MaxHealth * share
				given += 1
			end
		end
		-- (what is still down there gives as well: nobody goes thirsty)
		local whole = ab.heal * (0.45 + math.min(0.55, given * 0.11))
		local near = friends(c, pos, ab.radius, true)
		for _, f in near do
			mend(c, f, if f.me then whole else whole * 0.6)
		end
		local foes = H.monstersIn(pos, ab.radius)
		c.all(foes, 0.55, pos, true)
		c.say("drink", { at = pos, radius = ab.radius, targets = spotsOf(list), healed = rootsOf(near), k = given })
		c.again(ab.duration, "GIVE BACK", function()
			-- (their life for their dead: they stand whole again, and hurry)
			if H.risen and #mine(c) > 0 then
				H.risen.hasten(c.player, 1.45, 6)
				for _, r in mine(c) do
					r.hum.Health = math.min(r.hum.MaxHealth, r.hum.Health + r.hum.MaxHealth * 0.4)
				end
			end
			local at = c.root.Position
			local there = H.monstersIn(at, ab.radius)
			c.all(there, 0.6, at)
			c.say("give", { at = at, radius = ab.radius, targets = spotsOf(mine(c, 8)) })
			return false
		end, 0.4)
	end

	-- ══ bones ═════════════════════════════════════════════════════════
	local BONES: { [string]: (any, any) -> () } = {}
	function R.bones(c, ab, form)
		BONES[form](c, ab)
	end
	function BONES.wall(c: any, ab: any)
		local pos, dir = c.root.Position, T.toward(c, c.aim)
		local d = math.max(4, H.clearDistance(pos, dir, 9) - 1)
		local at = pos + dir * math.min(d, 8)
		local side = V(-dir.Z, 0, dir.X)
		local half = ab.width + 5
		local over = false
		-- (whoever stands where it comes up is thrown back over it)
		local function on(m: any): boolean
			local mp = H.monsterPos(m)
			local off = mp and mp - at
			return off ~= nil and math.abs(off:Dot(side)) < half and math.abs(off:Dot(dir)) < 4 + (m.def.size or 1)
		end
		local first = {}
		for _, m in H.monstersIn(at, half + 3) do
			if on(m) then
				table.insert(first, m)
				c.hit(m, 0.3, pos)
				if small(m) and alive(m) then
					H.push(m, pos, { knock = 60, launch = true })
				end
			end
		end
		c.say("up", { at = at, dir = dir, width = half, k = ab.count, left = ab.duration, targets = T.spotsOf(first) })
		local function out(aim: any?)
			if over then
				return false
			end
			over = true
			c.stopWaiting()
			local way = if aim then T.toward(c, aim) else dir
			c.say("fly", { at = at, dir = way, width = half, radius = ab.range + 14, time = 0.35 })
			c.after(0.16, function()
				-- (they tear out of the floor on both sides of it: whoever slipped past to you is struck as well)
				local list = H.along(at - way * 7, way, ab.range + 19, half)
				for _, m in list do
					c.hit(m, 0.68, at)
					shove(m, at, 40)
				end
				c.say("land", { at = at + way * ab.range, dir = way, targets = T.spotsOf(list) })
			end)
			return false
		end
		-- (nothing small walks through ribs; a big one breaks its stride on them)
		c.run(ab.duration, 0.25, function(_left: number, e: any)
			e.k = (e.k or 0) + 1
			for _, m in H.monstersIn(at, half + 3) do
				if on(m) then
					if small(m) then
						local mp = H.monsterPos(m) :: Vector3
						local front = if (mp - at):Dot(dir) >= -1 then 1 else -1
						T.put(m, mp + dir * front * math.max(0, 5 - math.abs((mp - at):Dot(dir))))
						H.slow(m, 0.3, 0.6)
					else
						H.slow(m, 0.5, 0.6)
					end
					if e.k % 4 == 0 then
						quiet(c, c.hit, m, 0.02, at, true)
					end
				end
			end
			return not over
		end, function(ok: boolean)
			if ok and not over then
				out(nil)
			end
		end)
		c.again(ab.duration - 0.1, "BREAK", out, 0.35)
	end
	function BONES.hands(c: any, ab: any)
		local at = aimed(c, c.aim, ab.range)
		local held: { [any]: boolean } = {}
		local ticks, k = math.max(1, math.floor(ab.duration / 0.5 + 0.5)), 0
		local first = H.monstersIn(at, ab.radius)
		c.all(first, 0.3, at)
		c.say("reach", { at = at, radius = ab.radius, left = ab.duration, targets = T.spotsOf(first) })
		local function grip(m: any)
			held[m] = true
			if small(m) then
				H.stun(m, 0.65)
			else
				H.slow(m, 0.35, 0.8)
			end
		end
		for _, m in first do
			grip(m)
		end
		c.run(ab.duration, 0.5, function()
			k += 1
			local list = H.monstersIn(at, ab.radius)
			for _, m in list do
				-- (they squeeze: a little at first, hard at the end)
				quiet(c, c.hit, m, 0.8 * (0.4 + 1.2 * k / ticks) / ticks, at, true)
				if alive(m) then
					grip(m)
				end
			end
			if k % 2 == 0 then
				c.say("squeeze", { at = at, radius = ab.radius, k = k / ticks, targets = T.spotsOf(list) })
			end
			return true
		end, function()
			c.say("let", { at = at, radius = ab.radius })
		end)
	end
	function BONES.cage(c: any, ab: any)
		local at = aimed(c, c.aim, ab.range)
		local over = false
		c.say("close", { at = at, radius = ab.radius * 1.35, left = ab.duration })
		local function pull(k: number)
			for _, m in H.monstersIn(at, ab.radius * 1.35) do
				local mp = H.monsterPos(m)
				if mp and small(m) then
					local d = level(mp, at)
					if d > 3.5 then
						T.put(m, mp + flat(at - mp) * math.min(d - 3, 3.2 * k))
					end
					H.slow(m, 0.2, 0.5)
				else
					H.slow(m, 0.5, 0.6)
				end
			end
		end
		c.all(H.monstersIn(at, ab.radius * 1.35), 0.2, at)
		local function shut()
			if over then
				return false
			end
			over = true
			c.stopWaiting()
			local list = H.monstersIn(at, ab.radius)
			c.all(list, 0.78, at)
			for _, m in list do
				H.stun(m, if small(m) then 1.2 else 0.4)
			end
			c.say("shut", { at = at, radius = ab.radius, targets = T.spotsOf(list) })
			return false
		end
		c.run(ab.duration, 0.25, function(_left: number, e: any)
			e.k = (e.k or 0) + 1
			pull(1)
			if e.k % 3 == 0 then
				quiet(c, c.all, H.monstersIn(at, ab.radius), 0.03, at, true)
			end
			return not over
		end, function(ok: boolean)
			if ok then
				shut()
			end
		end)
		c.again(ab.duration - 0.1, "SHUT", shut, 0.5)
	end
	function BONES.coat(c: any, ab: any)
		local left = ab.count
		c.say("on", { at = c.root.Position, k = left, left = ab.duration })
		c.show({ pips = left, of = ab.count })
		local over = false
		local function finish()
			if not over then
				over = true
				c.stopWaiting()
				c.say("off", { at = c.root.Position })
			end
		end
		c.onStruck(ab.duration, function(m: any, amount: number): number
			if over or left <= 0 or amount <= 0 then
				return amount
			end
			left -= 1
			c.show({ pips = left, of = ab.count })
			local at = c.root.Position
			local mp = m and H.monsterPos(m)
			c.say("crack", { at = at, to = mp or at + T.facing(c) * 6, k = left })
			if m and mp then
				c.after(0.14, function()
					if alive(m) then
						quiet(c, c.hit, m, 0.3, at)
						shove(m, at, 34)
					end
				end)
			end
			if left <= 0 then
				finish()
			end
			return amount * 0.25
		end)
		-- (what is left of it at the end flies off by itself)
		c.after(ab.duration, function()
			if over then
				return
			end
			local at = c.root.Position
			local list = H.monstersIn(at, ab.radius)
			c.all(list, 0.12 * left, at)
			c.say("shed", { at = at, radius = ab.radius, k = left, targets = T.spotsOf(list) })
			finish()
		end)
	end
	function BONES.hand(c: any, ab: any)
		local at = aimed(c, c.aim, ab.range)
		local up, over, t0 = 0.55, false, os.clock()
		local caught: { any } = {}
		c.say("rise", { at = at, dir = T.toward(c, c.aim), radius = ab.radius, time = up, left = ab.duration })
		c.after(up * 0.6, function()
			caught = H.monstersIn(at, ab.radius)
			c.all(caught, 0.4, at)
			for _, m in caught do
				if small(m) and alive(m) then
					H.push(m, at, { launch = true })
					H.stun(m, ab.duration)
				else
					H.slow(m, 0.3, ab.duration)
				end
			end
			c.say("lift", { at = at, radius = ab.radius, targets = T.spotsOf(caught) })
		end)
		-- (it is highest at about four fifths of its time: that is the press)
		local best = ab.duration * 0.78
		local function slam()
			if over then
				return false
			end
			over = true
			c.stopWaiting()
			local off = math.abs(os.clock() - t0 - best)
			local good = off < 0.32
			local share = if good then 1.05 else math.max(0.72, 0.95 - off * 0.2)
			c.say("turn", { at = at, radius = ab.radius, time = 0.28, k = if good then 1 else 0 })
			c.after(0.28, function()
				local list = H.monstersIn(at, ab.radius)
				c.all(list, share, at)
				for _, m in list do
					H.stun(m, if small(m) then 1.6 else ab.stun or 1)
				end
				c.say("slam", { at = at, radius = ab.radius, k = if good then 1 else 0, targets = T.spotsOf(list) })
				if good then
					-- (and those it lay on are bones already: whoever of them falls gets up at once)
					c.after(0.6, function()
						if H.risen and H.walking[c.player] then
							H.risen.raise(c.player, { from = at, reach = ab.radius + 6 })
						end
					end)
				end
			end)
			return false
		end
		c.again(ab.duration, "SLAM", slam, 0.6)
		c.after(ab.duration, slam)
	end
	function BONES.gate(c: any, ab: any)
		local pos, dir = c.root.Position, T.toward(c, c.aim)
		local back = pos - dir * math.min(7, H.clearDistance(pos, -dir, 7))
		local n = 0
		local every = ab.duration / ab.count
		c.msg.steer = ab.duration
		c.say("open", { at = back, dir = dir, left = ab.duration + 1, width = ab.width })
		local function send()
			n += 1
			local k = n
			local to = aimNow(c, ab.range)
			local way = if level(to, back) > 3 then flat(to - back) else T.facing(c)
			local len = math.max(12, H.clearDistance(pos, way, ab.range))
			local time = len / 58
			c.say("runs", { at = back, dir = way, k = k, radius = len, time = time, width = ab.width })
			local met: { [any]: boolean } = {}
			local s = 0
			c.run(time + 0.05, 0.1, function()
				s += 0.1
				for _, m in H.along(back, way, (len + 7) * math.min(1, s / time), ab.width) do
					if not met[m] then
						met[m] = true
						quiet(c, c.hit, m, (if k == ab.count then 0.42 else 0.2), back, k < ab.count)
						if alive(m) then
							shove(m, back, 44)
						end
					end
				end
				return true
			end)
		end
		c.after(0.35, function()
			send()
			c.run(every * (ab.count - 1) + 0.05, every, function()
				send()
				return n < ab.count
			end, function()
				c.say("closed", { at = back, dir = dir })
			end)
		end)
	end

	-- ══ wake ══════════════════════════════════════════════════════════
	local WAKE: { [string]: (any, any) -> () } = {}
	function R.wake(c, ab, form)
		WAKE[form](c, ab)
	end
	-- (the same end for both: where they aim, everybody at once)
	local function rushes(c: any, ab: any, share: number)
		local token = 0
		c.again(ab.duration, "RUSH", function(aim)
			token += 1
			local to = aimed(c, aim, ab.range)
			local m = T.nearest(to, ab.radius)
			local list = mine(c, 10)
			c.say("rush", { at = to, radius = ab.radius * 0.7, targets = spotsOf(list), time = 0.35 })
			if #list > 0 then
				H.risen.gather(c.player, to, ab.radius * 0.6)
				if m then
					H.risen.order(c.player, m, 4, 1.3)
				end
			end
			c.after(0.4, function()
				local near = H.monstersIn(to, ab.radius * 0.7)
				c.all(near, share, to)
				toss(near, to)
				for i, r in list do
					local o = near[(i - 1) % math.max(1, #near) + 1]
					if o then
						H.risen.swing(r, o)
					end
				end
				c.say("hit", { at = to, radius = ab.radius * 0.7, targets = T.spotsOf(near) })
			end)
			return false
		end, 0.6)
	end
	function WAKE.all(c: any, ab: any)
		local pos = c.root.Position
		local list = H.monstersIn(pos, ab.radius)
		c.say("open", { at = pos, radius = ab.radius, time = 0.45 })
		c.after(0.45, function()
			c.all(list, 0.6, pos)
			toss(list, pos)
			local n = 0
			if H.risen and H.walking[c.player] then
				n = H.risen.raise(c.player, { reach = 80 })
				H.risen.call(c.player, ab.count, ab.duration)
				H.risen.hasten(c.player, 1.2, ab.duration)
			end
			c.say("up", { at = pos, radius = ab.radius, k = n, targets = T.spotsOf(list) })
		end)
		rushes(c, ab, 0.65)
	end
	function WAKE.stand(c: any, ab: any)
		local pos = c.root.Position
		local list = H.monstersIn(pos, ab.radius)
		c.say("open", { at = pos, radius = ab.radius, time = 0.5 })
		c.after(0.5, function()
			c.all(list, 0.6, pos)
			toss(list, pos)
			if H.risen and H.walking[c.player] then
				H.risen.raise(c.player, { reach = 80 })
				H.risen.whole(c.player, 1.5, ab.duration)
				if #mine(c) < 3 then
					H.risen.call(c.player, ab.count, ab.duration)
				end
			end
			c.say("up", { at = pos, radius = ab.radius, k = #mine(c), targets = T.spotsOf(list) })
		end)
		rushes(c, ab, 0.7)
	end
end
