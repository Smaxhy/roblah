--[[
	ON THE BEAT (Hunter/ReignsMore: choirwarden). A beat every BEAT seconds. A press is judged when it
	reached the server; what they saw was already half a trip old, so late counts further than early
	and 150 ms of delay still lands. Everything is shown (a ring closing on their feet), nothing only heard.
]]
return function(T: any): any
	local H = T.H
	local K: any = { moves = {}, crown = {} }
	local BEAT, EARLY, LATE, SILENT = 0.9, 0.17, 0.33, 7

	function K.new(st: any)
		st.voices, st.from, st.sangT, st.sureUntil, st.mendT = 0, os.clock(), os.clock(), 0, 0
	end
	local function on(st: any, t: number): boolean
		if os.clock() < st.sureUntil then
			return true
		end
		local off = (t - st.from) % BEAT
		return off <= LATE or off >= BEAT - EARLY
	end
	local function voice(st: any, n: number)
		local was = st.voices
		st.voices = math.clamp(st.voices + n, 0, st.rule.max[st.tier])
		if n > 0 then
			st.sangT = os.clock()
		end
		if was ~= st.voices then
			T.say(st, "voices", { count = st.voices, up = n > 0 })
		end
	end
	local function next_(st: any): number
		return BEAT - (os.clock() - st.from) % BEAT
	end
	-- a cast is judged on its own press
	local function judged(st: any): boolean
		local ok = on(st, os.clock())
		st.said_ = if ok then "ON THE BEAT" else "OFF"
		st.saidT = os.clock()
		if ok then
			voice(st, 1)
		else
			voice(st, -1)
		end
		return ok
	end
	function K.ender(st: any, m: any, amount: number, how: string)
		local w = H.walking[st.player]
		local mp = H.monsterPos(m)
		local ok = on(st, w and w.lastAttack or os.clock())
		st.said_ = if ok then "ON THE BEAT" else "OFF"
		st.saidT = os.clock()
		if how == "heavy" then
			local n = st.voices
			if n > 0 and mp then
				T.say(st, "sing", { at = T.v3t(mp), count = n, radius = 9 + n })
				for _, x in H.monstersIn(mp, 9 + n) do
					T.hurt(st, x, amount * 0.22 * n * (if ok then 1 else 0.6))
				end
				voice(st, if ok then 1 - n else -n)
			end
			return
		end
		if ok then
			voice(st, 1)
			if os.clock() < st.sureUntil then
				local _, _, root = T.body(st)
				if root then
					for _, p in H.playersIn(root.Position, 24) do
						H.healPlayer(p, 0.02)
					end
				end
			end
		else
			voice(st, -1)
		end
	end
	function K.struck(_st: any, _m: any, amount: number): number
		return amount
	end
	function K.step(st: any, now: number)
		local _, h, root = T.body(st)
		if now >= (st.tellT or 0) then
			-- (when the next beat falls, seconds from now: the client counts on from there)
			st.tellT = now + 6
			T.say(st, "beat", { every = BEAT, next = math.floor(next_(st) * 1000) / 1000 })
		end
		if st.voices > 0 and now - st.sangT > SILENT then
			st.sangT = now - SILENT + 1.2
			voice(st, -1)
		end
		if st.tier >= 2 and root and st.voices > 0 and now >= st.mendT then
			st.mendT = now + 1
			local gives = 0.0025 * st.voices
			h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * gives)
			for _, p in H.playersIn(root.Position, 24) do
				if p.player ~= st.player then
					H.healPlayer(p, gives)
				end
			end
			for _, a in H.npcAlliesIn(root.Position, 24) do
				H.healNpc(a, gives)
			end
		end
	end
	function K.form(st: any, on_: boolean)
		if on_ then
			voice(st, 9)
			st.sureUntil = os.clock() + 6
		end
	end
	function K.hud(st: any): any
		local now = os.clock()
		return { n = st.voices, max = st.rule.max[st.tier], hot = st.voices >= st.rule.max[st.tier], word = if st.saidT and now - st.saidT < 0.6 then st.said_ elseif st.voices >= st.rule.max[st.tier] then "SING" else nil }
	end
	function K.clear(st: any)
		st.voices, st.sureUntil = 0, 0
		T.say(st, "hush", {})
	end

	function K.moves.note(c: any, ab: any, st: any)
		local at = T.at(c, ab.range, ab.radius)
		local ok = judged(st)
		for k = 1, if ok then 2 else 1 do
			c.after(0.16 + (k - 1) * 0.3, function()
				c.all(H.monstersIn(at, ab.radius), if k == 1 then 0.85 else 0.35, at, k > 1)
				c.say("note", { at = c.root.Position, to = at, radius = ab.radius, k = k })
			end)
		end
	end
	function K.moves.step(c: any, ab: any, st: any)
		local pos, dest = T.dash(c, ab.range, 0.35, true)
		local ok = judged(st)
		c.say("step", { at = pos, to = dest, radius = ab.radius, full = ok })
		c.all(H.monstersIn(dest, ab.radius), if ok then 1.05 else 0.75, dest)
		if ok then
			c.mend(0.07)
		end
	end
	function K.moves.chorus(c: any, ab: any, st: any)
		local ok = judged(st)
		local rings = 1 + st.voices // 2
		local at = c.root.Position
		for i = 1, rings do
			c.after((i - 1) * 0.3, function()
				local r = ab.radius * (0.7 + 0.2 * i)
				c.all(H.monstersIn(at, r), if i == 1 then (if ok then 0.75 else 0.6) else 0.15, at, i > 1)
				c.say("ring", { at = at, radius = r, k = i })
			end)
		end
	end
	function K.moves.chord(c: any, ab: any, st: any)
		judged(st)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		c.say("chord", { at = at, radius = ab.radius, left = ab.duration })
		if not m then
			return
		end
		c.hit(m, 0.5, at)
		for i = 1, 4 do
			c.after(next_(st) + (i - 1) * BEAT, function()
				local mp = H.monsterPos(m)
				if mp and m.hum.Health > 0 then
					c.hit(m, 0.09 + 0.02 * st.voices, nil, true)
					c.say("again", { at = mp, k = i })
				end
			end)
		end
	end
	function K.moves.heroes(c: any, ab: any, st: any)
		st.sureUntil = os.clock() + ab.duration
		voice(st, 2)
		c.say("heroes", { at = c.root.Position, radius = ab.radius, left = ab.duration })
		c.all(H.monstersIn(c.root.Position, 11), 0.55, c.root.Position)
		for _, p in H.playersIn(c.root.Position, ab.radius) do
			H.healPlayer(p, 0.05)
		end
	end
	function K.crown.all(c: any, ab: any, st: any)
		local at = c.root.Position
		local had = st.voices
		local first = next_(st)
		c.say("rise", { at = at, radius = ab.radius, time = first + 4 * BEAT })
		T.safe(c, 0.8)
		for i = 1, 4 do
			c.after(first + (i - 1) * BEAT, function()
				c.all(H.monstersIn(at, ab.radius), 0.09, at, true)
				voice(st, 1)
				c.say("join", { at = at, radius = ab.radius, k = i })
			end)
		end
		c.after(first + 4 * BEAT, function()
			c.all(H.monstersIn(at, ab.radius), 0.65 + 0.03 * had, at)
			c.say("last", { at = at, radius = ab.radius })
			for _, p in H.playersIn(at, ab.radius) do
				H.healPlayer(p, 0.2)
			end
		end)
	end
	return K
end
