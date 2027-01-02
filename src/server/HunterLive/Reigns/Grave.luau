--[[
	THE VIGIL (Hunter/ReignsMore: gravecaller). A row of candles: one for each foe that falls near, one for
	each light string's end. A heavy string's end blows them all out, and for each one somebody they raised
	strikes the foe at once. While two burn, nobody they raised stays down (server/HunterLive/Risen asks
	`again`). Whoever was raised is Risen's; with nobody there a cold flame does it, for less.
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local EACH, COLD = 0.17, 0.1 -- of the string's end, for each candle: by one of theirs, or by the flame alone
	local QUIET, GOES = 10, 2.5
	local function up(): any
		return T.risen
	end
	local function mine(st: any, n: number?): { any }
		local U = up()
		return if U then U.list(st.player, n) else {}
	end
	local function light(st: any, n: number, from: Vector3?)
		local most = st.rule.max[st.tier]
		local was = st.n
		st.n = math.min(most, st.n + n)
		st.lastAt = os.clock()
		if st.n > was then
			T.say(st, "lit", { n = st.n, max = most, at = if from then T.v3t(from) else nil })
		end
	end
	function K.new(st: any)
		st.n, st.lastAt, st.goT = 0, os.clock(), 0
		st.light = function(n: number, from: Vector3?)
			light(st, n, from)
		end
		st.again = function(): boolean
			return st.tier >= 2 and st.n >= 2
		end
	end
	-- `k` of them (one a candle) strike that foe, each for `each`
	local function together(st: any, m: any, k: number, each: number, cold: number)
		local list = mine(st)
		local mp = H.monsterPos(m)
		if not mp then
			return
		end
		local from = {}
		for i = 1, k do
			local r = list[(i - 1) % math.max(1, #list) + 1]
			local p = r and up().posOf(r)
			if i <= 8 then
				table.insert(from, T.v3t(p or (mp + V(math.cos(i * 2.4) * 8, 4, math.sin(i * 2.4) * 8))))
			end
			T.later(st, 0.05 * i, function()
				if r and i <= #list then
					up().swing(r, m)
				end
				if m.hum.Health > 0 then
					T.hurt(st, m, if r then each else cold)
				end
			end)
		end
		T.say(st, "blown", { from = from, to = T.v3t(mp), n = k })
	end
	function K.ender(st: any, m: any, amount: number, how: string)
		st.lastAt = os.clock()
		if how == "heavy" then
			local k = st.n
			if k > 0 then
				st.n = 0
				together(st, m, k, amount * EACH, amount * COLD)
			end
		else
			light(st, 1, H.monsterPos(m))
		end
	end
	function K.struck(st: any, m: any, amount: number): number
		-- (the Shroud: Risen's own part of it is taken after this)
		if not st.shroudTill or os.clock() > st.shroudTill or not m then
			return amount
		end
		local r = mine(st, 1)[1]
		local _, _, root = T.body(st)
		if r then
			local p = up().posOf(r)
			up().struck(r, amount * 0.5, m)
			T.say(st, "taken", { at = if p then T.v3t(p) else nil })
			return amount * 0.12
		elseif st.n > 0 then
			st.n -= 1
			T.say(st, "taken", { at = root and T.v3t(root.Position), n = st.n })
			return amount * 0.2
		end
		return amount
	end
	function K.step(st: any, now: number)
		if st.form then
			st.lastAt = now -- (nothing burns down while the form is on)
		elseif st.n > 0 and now - st.lastAt > QUIET and now >= st.goT then
			st.goT = now + GOES
			st.n -= 1
			T.say(st, "out", { n = st.n })
		end
	end
	function K.form(st: any, on: boolean)
		if on then
			light(st, st.rule.max[st.tier])
			if up() then
				up().whole(st.player, 1.25, 12)
			end
		end
	end
	function K.hud(st: any): any
		local most = st.rule.max[st.tier]
		return { n = st.n, max = most, hot = st.n >= most, word = if st.n >= most then "BLOW THEM OUT" else nil }
	end
	function K.clear(st: any)
		if st.n > 0 then
			T.say(st, "out", { n = 0 })
		end
		st.n, st.shroudTill = 0, nil
	end

	-- the lantern, swung wide
	function K.moves.swing(c: any, ab: any, st: any)
		local pos, look = c.root.Position, T.toward(c, ab.range)
		local list = T.ahead(pos, look, ab.range, ab.arc or -0.1)
		c.all(list, 0.72, pos)
		c.say("swing", { at = pos, dir = look, radius = ab.range, targets = T.spots(list, 8) })
		light(st, 1)
		local m = T.pick(c, ab.range) or list[1]
		local near = mine(st, 5)
		if m and #near > 0 then
			c.after(0.18, function()
				local froms = {}
				for _, r in near do
					local p = up().posOf(r)
					if p and (p - pos).Magnitude < 30 then
						up().swing(r, m)
						c.hit(m, 0.08, p, true)
						table.insert(froms, T.v3t(p))
					end
				end
				c.say("along", { to = H.monsterPos(m), targets = froms })
			end)
		end
	end
	-- down into the ground, and up in the middle of them with everybody
	function K.moves.road(c: any, ab: any, _st: any)
		local pos, dest, dir = T.dash(c, ab.range, 0.55, true)
		c.say("down", { at = pos, to = dest, dir = dir, time = 0.25 })
		c.after(0.25, function()
			local at = c.root.Position
			local list = H.monstersIn(at, ab.radius)
			c.all(list, 0.85, at)
			for _, m in list do
				if T.small(m) and m.hum.Health > 0 then
					H.push(m, at, { launch = true })
				end
			end
			local came = if up() then up().gather(c.player, at, ab.radius * 0.8) else {}
			c.say("up", { at = at, radius = ab.radius, k = #came, targets = T.spots(list, 8) })
			for i, r in came do
				local m = T.nearest(up().posOf(r) or at, 14)
				if m and i <= 6 then
					c.after(0.4 + i * 0.04, function()
						up().swing(r, m)
						c.hit(m, 0.07, at, true)
					end)
				end
			end
		end)
	end
	-- two rows of them, walking where they point
	function K.moves.procession(c: any, ab: any, st: any)
		local pos, look = c.root.Position, T.toward(c, ab.range)
		local ticks, k = math.floor(ab.duration / 0.3 + 0.5), 0
		local p, dir = pos + look * 3, look
		local met: { [any]: number } = {}
		c.msg.steer = ab.duration
		c.say("walk", { at = p, dir = dir, time = ab.duration, width = ab.width, radius = ab.range, k = #mine(st) })
		if up() then
			up().hasten(c.player, 1.3, ab.duration + 3)
		end
		c.run(ab.duration, 0.3, function()
			k += 1
			-- (they bend toward where you point now)
			local to = T.F.aimed(c, ab.range + 10)
			local want = V(to.X - p.X, 0, to.Z - p.Z)
			if want.Magnitude > 6 then
				local w = dir:Lerp(want.Unit, 0.22)
				dir = if w.Magnitude > 0.1 then w.Unit else dir
			end
			local go = H.clearDistance(p, dir, ab.range / ticks)
			local was = p
			p += dir * go
			for _, m in H.along(was, dir, go + 5, ab.width) do
				met[m] = (met[m] or 0) + 1
				if met[m] <= 5 then
					c.hit(m, if met[m] == 1 then 0.5 else 0.16, was, met[m] > 1)
					if met[m] == 1 and T.small(m) and m.hum.Health > 0 then
						H.stun(m, 0.8)
					end
				end
			end
			c.say("step", { at = p, dir = dir, k = k })
			return go > 0.5
		end, function()
			c.say("halt", { at = p, dir = dir })
		end)
	end
	-- a bell of bone: once, and once more for each candle
	function K.moves.knell(c: any, ab: any, st: any)
		local n, k = 1 + st.n, 0
		local every = math.min(0.36, ab.duration / n)
		local share = 1.15 / (n + 1.2)
		c.say("bell", { at = c.root.Position, radius = ab.radius, k = n, time = every * n })
		local function ring()
			k += 1
			local at = c.root.Position
			c.all(H.monstersIn(at, ab.radius), share * (if k == 1 then 1.5 else 1), at, k > 1)
			if k > 1 then
				st.n = math.max(0, st.n - 1)
			end
			local spots = {}
			for _, r in mine(st, 4) do
				local p = up().posOf(r)
				if p and (p - at).Magnitude > ab.radius * 0.6 then
					for _, m in H.monstersIn(p, 8) do
						c.hit(m, share * 0.3, p, true)
					end
					table.insert(spots, T.v3t(p))
				end
			end
			c.say("ring", { at = at, radius = ab.radius, k = k, targets = spots })
		end
		c.after(0.3, function()
			ring()
			if n > 1 then
				c.run(every * (n - 1) + 0.05, every, function()
					ring()
					return k < n
				end)
			end
		end)
	end
	function K.moves.shroud(c: any, ab: any, st: any)
		st.shroudTill = os.clock() + ab.duration
		local at = c.root.Position
		local list = H.monstersIn(at, ab.radius)
		c.all(list, 0.5, at)
		for _, m in list do
			if T.small(m) and m.hum.Health > 0 then
				H.push(m, at, {})
			end
		end
		c.say("shroud", { at = at, radius = ab.radius, time = ab.duration, targets = T.spots(list, 6) })
		c.run(ab.duration, 0.5, function()
			return st.shroudTill ~= nil
		end, function()
			c.say("fall", { at = c.root.Position })
		end)
	end
	-- the last one: everything that ever fell here
	function K.crown.field(c: any, ab: any, st: any)
		local at = c.root.Position
		c.say("open", { at = at, radius = ab.radius, time = ab.delay })
		c.run(ab.delay - 0.1, 0.4, function()
			for _, m in H.monstersIn(c.root.Position, ab.radius) do
				if T.small(m) then
					H.stun(m, 0.6)
				else
					H.slow(m, 0.4, 0.8)
				end
			end
			return true
		end)
		c.after(ab.delay, function()
			if up() then
				up().raise(c.player, { reach = 90 })
				up().whole(c.player, 1.5, 12)
			end
			st.n = st.rule.max[st.tier]
			st.lastAt = os.clock()
			for k = 1, 3 do
				c.after((k - 1) * 0.4, function()
					local here = c.root.Position
					local list = H.monstersIn(here, ab.radius)
					c.all(list, 0.35, here, k < 3)
					for _, m in list do
						H.stun(m, if T.small(m) then ab.stun or 2 else 0.4)
					end
					c.say("strike", { at = here, radius = ab.radius, k = k, targets = T.spots(list, 12) })
				end)
			end
		end)
	end
	-- (only in the form: Hunter/Forms) two hands as big as houses, and everybody climbs out between them
	function K.awake(c: any, ab: any, st: any)
		local at = T.at(c, ab.range, ab.radius)
		at = V(at.X, c.root.Position.Y, at.Z)
		local ticks, k, over = math.floor(ab.duration / 0.5 + 0.5), 0, false
		local run: any = nil
		c.say("hands", { at = at, radius = ab.radius, time = ab.duration, dir = c.look })
		if up() then
			up().whole(c.player, 1.6, ab.duration + 4)
			c.after(0.5, function()
				up().gather(c.player, at, ab.radius)
			end)
		end
		local function shut()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("shut", { at = at, radius = ab.radius, time = 0.35 })
			c.after(0.35, function()
				c.all(H.monstersIn(at, ab.radius * 1.1), 0.55 + 0.35 * (1 - k / ticks), at)
				c.say("clap", { at = at, radius = ab.radius })
			end)
			if run then
				run.stop()
			end
		end
		run = c.run(ab.duration, 0.5, function()
			k += 1
			local list = H.monstersIn(at, ab.radius)
			for i, r in mine(st, 8) do
				if list[1] then
					up().swing(r, list[(i - 1) % #list + 1])
				end
			end
			for _, m in list do
				c.hit(m, 0.5 / ticks, at, true)
				if T.small(m) then
					H.slow(m, 0.25, 0.7)
				end
			end
			c.say("tear", { at = at, k = k, targets = T.spots(list, 5) })
			return not over
		end, function(ok: boolean)
			if ok and not over then
				H.as(c.player, shut)
			elseif not ok and not over then
				over = true
				c.say("sink", { at = at }) -- (beaten in the middle of it: nobody is left to shut them)
			end
		end)
		c.again(ab.duration, "CLAP", shut, 0.6)
	end
	return K
end
