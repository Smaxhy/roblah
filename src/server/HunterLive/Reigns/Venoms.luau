--[[
	THE MIX (Hunter/ReignsMore: venom_dancer). A foe holds one venom at a time: wilt, numb or scald.
	A different one on top mixes with it (three mixes, each its own), the same one washes both off.
]]
return function(T: any): any
	local H = T.H
	local K: any = { moves = {}, crown = {} }
	local LIFE, WORTH = 10, 0.55
	local NAMES = { "wilt", "numb", "scald" }

	function K.new(st: any)
		st.sick, st.scald, st.mixes = {}, false, 0
	end
	local function clean(st: any, m: any, ev: string?, d: any?)
		local s = st.sick[m]
		if s then
			st.sick[m] = nil
			local t = d or {}
			t.ids = { s.id }
			T.say(st, ev or "off", t)
		end
	end
	-- worth: a full blow's points for this pour. c: the cast it belongs to
	local pour: any
	local function hurt(c: any, st: any, m: any, worth: number)
		if c then
			if c.fine() then
				c.hit(m, worth / math.max(1, c.dmg), nil, true)
			end
		else
			T.hurt(st, m, worth)
		end
	end
	function pour(st: any, m: any, kind: string, worth: number, c: any?)
		local mp = H.monsterPos(m)
		if not mp or m.hum.Health <= 0 then
			return
		end
		local s = st.sick[m]
		if s and s.kind == kind then
			-- (the same again: it runs off)
			clean(st, m, "waste", { at = T.v3t(mp) })
			return
		end
		if not s then
			s = { id = T.id(), kind = kind, untilT = os.clock() + LIFE, worth = worth }
			st.sick[m] = s
			T.say(st, "sick", { n = s.id, at = T.v3t(mp), kind = kind, left = LIFE, size = m.def.size or 1 })
			if kind == "numb" then
				H.slow(m, 0.75, 3)
			end
			return
		end
		local a, b = s.kind, kind
		local full = (s.worth + worth) * WORTH
		local mix = if a ~= "scald" and b ~= "scald" then "out" elseif a == "wilt" or b == "wilt" then "burst" else "melt"
		clean(st, m, "mix", { at = T.v3t(mp), kind = mix })
		st.mixes += 1
		st.mixT = os.clock()
		if mix == "out" then
			H.stun(m, 1.6)
			hurt(c, st, m, full)
		elseif mix == "burst" then
			hurt(c, st, m, full * 0.8)
			local n = 0
			for _, x in H.monstersIn(mp, 12) do
				if x ~= m and n < 4 then
					n += 1
					hurt(c, st, x, full * 0.45)
					if not st.sick[x] then
						pour(st, x, "wilt", worth * 0.5, c)
					end
				end
			end
		else
			hurt(c, st, m, full * 1.25)
		end
	end
	-- the venom this foe should have next (never what it has)
	local function right(st: any, m: any): string
		local s = st.sick[m]
		if not s then
			return "wilt"
		end
		return if s.kind == "wilt" then "numb" elseif s.kind == "numb" then "scald" else "numb"
	end
	function K.ender(st: any, m: any, amount: number, how: string)
		local kind = if how == "heavy" then "numb" else "wilt"
		if st.scald then
			st.scald = false
			kind = "scald"
		end
		pour(st, m, kind, amount)
	end
	function K.dodge(st: any)
		if st.tier >= 2 then
			st.scald = true
		end
	end
	function K.struck(_st: any, _m: any, amount: number): number
		return amount
	end
	function K.step(st: any, now: number)
		for m, s in st.sick do
			if m.gone or now >= s.untilT or not H.monsterPos(m) or m.hum.Health <= 0 then
				clean(st, m)
			end
		end
	end
	function K.form(st: any, on: boolean)
		st.hands = on
	end
	function K.blow(st: any, m: any, amount: number, basic: boolean)
		if basic and (st.hands or os.clock() < (st.bloodUntil or 0)) and not st.pouring then
			st.count = (st.count or 0) + 1
			if st.count % 3 == 0 then
				st.pouring = true
				pour(st, m, right(st, m), amount * 0.6)
				st.pouring = false
			end
		end
	end
	function K.hud(st: any): any
		local n, one = 0, nil
		for _, s in st.sick do
			n += 1
			one = s.kind
		end
		return { n = if st.scald then 3 elseif one == "wilt" then 1 elseif one == "numb" then 2 elseif one then 3 else 0, max = st.rule.max[st.tier], hot = n > 0, word = if st.mixT and os.clock() - st.mixT < 0.8 then "MIXED" elseif st.scald then "NEXT: SCALD" elseif one == "wilt" then "WILT: ADD NUMB" elseif one == "numb" then "NUMB: ADD WILT" elseif one then "SCALD: ADD NUMB" else nil }
	end
	function K.clear(st: any)
		local ids = {}
		for _, s in st.sick do
			table.insert(ids, s.id)
		end
		st.sick, st.scald, st.bloodUntil, st.hands = {}, false, 0, false
		if #ids > 0 then
			T.say(st, "off", { ids = ids })
		end
	end

	function K.moves.stings(c: any, ab: any, st: any)
		for i = 1, ab.count do
			c.after((i - 1) * 0.07, function()
				local m = T.pick(c, ab.range) or T.nearest(c.root.Position, ab.range, nil)
				local mp = m and H.monsterPos(m)
				if m and mp then
					c.hit(m, 0.8 / ab.count, nil, i > 1)
					c.say("sting", { at = c.root.Position, to = mp, k = i })
					if i == ab.count then
						pour(st, m, right(st, m), c.dmg * 0.35, c)
					end
				end
			end)
		end
	end
	function K.moves.waltz(c: any, ab: any, st: any)
		local pos, dest, dir = T.dash(c, ab.range, 0.35)
		c.say("waltz", { at = pos, to = dest, dir = dir })
		for _, m in H.along(pos, dir, (dest - pos).Magnitude + 3, ab.width) do
			c.hit(m, 0.65, pos)
			local s = st.sick[m]
			pour(st, m, if s and s.kind == "numb" then "wilt" else "numb", c.dmg * 0.35, c)
		end
	end
	function K.moves.garden(c: any, ab: any, st: any)
		local at = c.smartAim(ab.range, ab.radius)
		c.say("garden", { at = at, radius = ab.radius, left = ab.duration })
		local n = 0
		c.run(ab.duration, 1.3, function()
			n += 1
			local kind = NAMES[(n - 1) % 3 + 1]
			c.say("open", { at = at, radius = ab.radius, kind = kind })
			for i, m in H.monstersIn(at, ab.radius) do
				c.hit(m, 0.1, at, true)
				if i <= 8 then
					pour(st, m, kind, c.dmg * 0.12, c)
				end
			end
			return n < 5
		end)
	end
	function K.moves.coils(c: any, ab: any, st: any)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		c.say("coils", { at = at, radius = ab.radius })
		if m then
			c.hit(m, 0.45, at)
			clean(st, m)
			pour(st, m, "wilt", c.dmg * 0.45, c)
			c.after(0.35, function()
				pour(st, m, "scald", c.dmg * 0.45, c)
			end)
		end
	end
	function K.moves.blood(c: any, ab: any, st: any)
		st.bloodUntil = os.clock() + ab.duration
		c.say("blood", { at = c.root.Position, left = ab.duration })
		c.all(H.monstersIn(c.root.Position, 11), 0.5, c.root.Position)
	end
	function K.crown.wither(c: any, ab: any, st: any)
		local at = c.root.Position
		c.say("mist", { at = at, radius = ab.radius, time = ab.delay })
		K.clear(st)
		c.after(ab.delay, function()
			for k = 1, 3 do
				c.after((k - 1) * 0.6, function()
					local list = H.monstersIn(at, ab.radius)
					c.say("fall", { at = at, radius = ab.radius, kind = NAMES[k], k = k, targets = T.spots(list, 8) })
					c.all(list, if k == 3 then 0.4 else 0.3, at, k < 3)
					if k == 3 then
						-- (and the last vial stays on them)
						for i, m in list do
							if i <= 8 then
								pour(st, m, "wilt", c.dmg * 0.02, c)
							end
						end
					end
				end)
			end
		end)
	end
	return K
end
