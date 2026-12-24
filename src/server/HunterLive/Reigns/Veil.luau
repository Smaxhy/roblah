--[[
	UNHEARD (Hunter/ReignsMore: phantom). Noise, 0 to 100: blows make it, stillness of the hands lets it
	fade. Under QUIET foes lose you and your next blow cuts twice; over LOUD blows hurt more.
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local QUIET, LOUD = 25, 70
	local BASIC, SKILL, STRUCK = 8, 14, 10
	local FADE, REST = 7, 0.9 -- (each quarter second, once your hands have been still this long)
	local TWICE = 0.6 -- (the second cut, of the first)

	function K.new(st: any)
		st.noise, st.last, st.hushUntil, st.lureT = 0, 0, 0, 0
		st.heard = nil
	end
	local function quiet(st: any): boolean
		return st.noise <= QUIET
	end
	local function hushed(st: any): boolean
		return os.clock() < st.hushUntil
	end
	local function noise(st: any, n: number)
		if hushed(st) then
			return
		end
		st.noise = math.clamp(st.noise + n, 0, 100)
		local _, _, root = T.body(st)
		st.heard = root and root.Position
	end
	-- foes go for where they last heard you
	local function lose(st: any, at: Vector3, seconds: number, range: number)
		for _, m in H.monstersIn(at, range) do
			if T.small(m) or m.elite then
				H.lure(m, at, seconds)
			end
		end
	end

	function K.ender(_st: any, _m: any, _amount: number, _how: string) end
	function K.blow(st: any, m: any, amount: number, basic: boolean)
		st.last = os.clock()
		if quiet(st) and not st.within then
			st.within = true
			local mp = H.monsterPos(m)
			T.hurt(st, m, amount * TWICE)
			st.within = false
			if mp then
				T.say(st, "twice", { at = T.v3t(mp) })
			end
			if st.tier >= 3 and m.hum.Health <= 0 then
				return
			end
			noise(st, 30)
			return
		end
		if st.tier >= 3 and m.hum.Health <= 0 then
			return -- (dead before it could make a sound)
		end
		noise(st, if basic then BASIC else SKILL)
	end
	function K.dodge(st: any)
		local _, _, root = T.body(st)
		if root and st.tier >= 2 and quiet(st) then
			local at = st.was or root.Position
			lose(st, at, 2.2, 22)
			T.say(st, "echo", { at = T.v3t(at), floor = T.floorAt(st), left = 2.2 })
		end
	end
	function K.struck(st: any, _m: any, amount: number): number
		noise(st, STRUCK)
		return if st.noise >= LOUD then amount * 1.15 else amount
	end
	function K.step(st: any, now: number)
		local _, _, root = T.body(st)
		if not root then
			return
		end
		st.was = root.Position
		if hushed(st) then
			st.noise = math.max(0, st.noise - FADE * 2)
		elseif now - st.last > REST then
			st.noise = math.max(0, st.noise - FADE)
		end
		if quiet(st) and st.heard and now >= st.lureT then
			st.lureT = now + 1
			lose(st, st.heard, 1.4, 34)
		end
	end
	function K.form(st: any, on: boolean)
		if on then
			st.noise = 0
		end
	end
	function K.hud(st: any): any
		return { n = math.floor(st.noise / 5 + 0.5) * 5, max = 100, hot = quiet(st), word = if quiet(st) then "UNHEARD" elseif st.noise >= LOUD then "TOO LOUD" else nil }
	end
	function K.clear(st: any)
		st.noise, st.heard = 0, nil
	end

	-- ══ the moves ══
	-- (a move of theirs says its own noise: `within` keeps blow() out of it)
	local function still(st: any, fn: any)
		st.within = true
		local before = st.noise
		fn()
		st.noise = before
		st.within = false
	end
	function K.moves.cut(c: any, ab: any, st: any)
		local was = quiet(st)
		local m = T.pick(c, ab.range)
		local pos = c.root.Position
		local mp = m and H.monsterPos(m)
		if not mp then
			c.say("cut", { at = pos, to = pos + c.look * 6, dir = c.look })
			return
		end
		local dir = H.flat(mp - pos)
		local behind = mp + dir * ((m.def.size or 1) * 2 + 2)
		local len = H.clearDistance(pos, dir, (behind - pos).Magnitude)
		local dest = pos + dir * len
		c.ch:PivotTo(CFrame.lookAt(dest, dest - dir))
		T.safe(c, 0.35)
		c.say("cut", { at = pos, to = dest, dir = dir, full = was })
		c.after(0.12, function()
			still(st, function()
				c.hit(m, if was then 1.15 else 0.75, pos)
			end)
		end)
	end
	function K.moves.through(c: any, ab: any, st: any)
		local was = quiet(st)
		local pos, dest, dir = T.dash(c, ab.range, 0.35, true)
		lose(st, pos, 2.5, 26)
		T.say(st, "echo", { at = T.v3t(pos), floor = T.floorAt(st), left = 2.5 })
		c.say("through", { at = pos, to = dest, dir = dir, radius = ab.radius })
		still(st, function()
			c.all(H.monstersIn(dest, ab.radius), 0.7, dest)
		end)
		if was then
			c.after(0.2, function()
				still(st, function()
					c.all(H.monstersIn(dest, ab.radius), 0.4, dest, true)
				end)
				c.say("twice", { at = dest })
			end)
		end
	end
	function K.moves.hush(c: any, ab: any, st: any)
		local at = c.smartAim(ab.range, ab.radius)
		c.say("hush", { at = at, radius = ab.radius, left = ab.duration })
		local ticks = ab.duration / 0.5
		c.run(ab.duration, 0.5, function()
			local _, _, root = T.body(st)
			if root and V(root.Position.X - at.X, 0, root.Position.Z - at.Z).Magnitude < ab.radius then
				st.hushUntil = os.clock() + 0.7
			end
			still(st, function()
				for _, m in H.monstersIn(at, ab.radius) do
					c.hit(m, 1.05 / ticks, at, true)
				end
			end)
			return true
		end)
	end
	function K.moves.gag(c: any, ab: any, st: any)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		c.say("gag", { at = at, radius = ab.radius, left = ab.duration })
		if not m then
			return
		end
		still(st, function()
			c.hit(m, 0.5, at)
		end)
		local more = 0
		c.onBlow(ab.duration, function(x: any, amount: number)
			if x == m then
				st.noise = math.max(0, st.noise - BASIC)
				if more < 0.65 then
					local add = math.min(0.65 - more, amount * 0.4 / math.max(1, c.dmg))
					more += add
					still(st, function()
						c.hit(m, add, at, true)
					end)
				end
			end
			return true
		end)
	end
	function K.moves.unseen(c: any, ab: any, st: any)
		local over = false
		st.noise = 0
		st.hushUntil = os.clock() + ab.duration
		lose(st, c.root.Position, 2.5, 40)
		c.say("unseen", { at = c.root.Position, left = ab.duration })
		c.onStruck(ab.duration, function(_m: any, amount: number)
			return if over then amount else amount * 0.35
		end)
		local function first(m: any)
			if over then
				return
			end
			over = true
			st.hushUntil = 0
			local mp = H.monsterPos(m) or c.root.Position
			c.say("first", { at = mp, dir = H.flat(mp - c.root.Position) })
			still(st, function()
				c.hit(m, 1.1, mp)
			end)
		end
		c.onBlow(ab.duration, function(m: any)
			first(m)
			return false
		end)
		c.after(ab.duration, function()
			-- (nobody struck: it lets go round you instead, a little of it)
			if not over then
				over = true
				c.all(H.monstersIn(c.root.Position, ab.radius), 0.6, c.root.Position)
				c.say("last", { at = c.root.Position, radius = ab.radius })
			end
		end)
	end
	function K.crown.night(c: any, ab: any, st: any)
		local at = c.root.Position
		local was = quiet(st)
		st.hushUntil = os.clock() + ab.delay + 1
		T.safe(c, ab.delay + 0.3)
		lose(st, at, ab.delay, ab.radius)
		c.say("dark", { at = at, radius = ab.radius, time = ab.delay })
		c.after(ab.delay, function()
			local pts = {}
			still(st, function()
				for i, m in H.monstersIn(at, ab.radius) do
					local mp = H.monsterPos(m)
					if mp and i <= 14 then
						table.insert(pts, T.v3t(mp))
					end
					c.hit(m, if was then 1.05 else 0.8, at)
				end
			end)
			c.say("night", { at = at, radius = ab.radius, targets = pts })
		end)
	end
	return K
end
