--[[
	TWO CHARGES (Hunter/ReignsMore: tempest_weaver). A plus or a minus sits on a foe. Joined, every
	opposite pair is one bolt that hits both. One that fades alone comes home and stings its owner.
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local LIFE, FROM_STRING, STING, FLOOR = 9, 0.6, 0.025, 0.12
	local APART = 55 -- (further than this and they never meet)

	function K.new(st: any)
		st.on, st.order, st.sign = {}, {}, 1
	end
	local function off(st: any, m: any): any
		local e = st.on[m]
		if e then
			st.on[m] = nil
			table.remove(st.order, table.find(st.order, m) :: number)
		end
		return e
	end
	-- o: { fuel (what its half of a bolt is worth), c?, sign?, both? }
	local function charge(st: any, m: any, o: any)
		local mp = H.monsterPos(m)
		if not mp or m.hum.Health <= 0 then
			return
		end
		local sign = o.sign or st.sign
		if not o.sign then
			st.sign = -st.sign
		end
		local e = st.on[m]
		if e then
			if e.sign ~= sign then
				e.sign = sign
			end
			e.fuel, e.untilT, e.c = math.max(e.fuel, o.fuel), os.clock() + LIFE, o.c or e.c
		else
			if #st.order >= st.rule.max[st.tier] then
				local gone = off(st, st.order[1])
				T.say(st, "off", { ids = { gone.id } })
			end
			e = { id = T.id(), sign = sign, fuel = o.fuel, untilT = os.clock() + LIFE, c = o.c }
			st.on[m] = e
			table.insert(st.order, m)
		end
		T.say(st, "charge", { n = e.id, at = T.v3t(mp), sign = sign, size = m.def.size or 1, left = LIFE })
	end
	local function hit(st: any, m: any, e: any, part: number)
		if m.hum.Health <= 0 then
			return
		end
		if e.c then
			if e.c.fine() then
				e.c.hit(m, e.fuel * part / math.max(1, e.c.dmg), nil, true)
			end
		else
			T.hurt(st, m, e.fuel * part)
		end
	end
	-- every plus with every minus. keep: they aren't used up. within: { at, r }
	local function join(st: any, keep: boolean?, within: any?): number
		local plus, minus = {}, {}
		for _, m in st.order do
			local mp = H.monsterPos(m)
			if mp and (not within or V(mp.X - within.at.X, 0, mp.Z - within.at.Z).Magnitude <= within.r) then
				local e = st.on[m]
				table.insert(if e.sign > 0 then plus else minus, { m = m, e = e, at = mp })
			end
		end
		local lines, used, n = {}, {}, 0
		local pairsN = #plus * #minus
		for _, a in plus do
			for _, b in minus do
				if (a.at - b.at).Magnitude <= APART then
					n += 1
					if #lines < 12 then
						table.insert(lines, T.v3t(a.at))
						table.insert(lines, T.v3t(b.at))
					end
					-- (a charge spends itself once, however many it has to share it with, and a quarter more each)
					hit(st, a.m, a.e, (1 + 0.25 * (#minus - 1)) / #minus)
					hit(st, b.m, b.e, (1 + 0.25 * (#plus - 1)) / #plus)
					used[a.m], used[b.m] = true, true
				end
			end
		end
		local _ = pairsN
		if n > 0 then
			local ids = {}
			if not keep then
				for m in used do
					local e = off(st, m)
					if e then
						table.insert(ids, e.id)
					end
				end
			end
			T.say(st, "bolts", { targets = lines, ids = ids })
		end
		return n
	end

	function K.ender(st: any, m: any, amount: number, how: string)
		if how == "heavy" then
			join(st)
		else
			charge(st, m, { fuel = amount * FROM_STRING })
		end
	end
	function K.struck(_st: any, _m: any, amount: number): number
		return amount
	end
	function K.step(st: any, now: number)
		local _, h, root = T.body(st)
		local gone, stung = {}, false
		for i = #st.order, 1, -1 do
			local m = st.order[i]
			local e = st.on[m]
			if m.hum.Health <= 0 or not m.model.Parent then
				off(st, m)
				table.insert(gone, e.id)
			elseif now >= e.untilT then
				off(st, m)
				table.insert(gone, e.id)
				local other = false
				for _, x in st.on do
					other = other or x.sign ~= e.sign
				end
				if h and not other then
					h.Health -= math.min(h.MaxHealth * STING, math.max(0, h.Health - h.MaxHealth * FLOOR))
					stung = true
					st.stung = now
				end
			end
		end
		if #gone > 0 then
			T.say(st, "off", { ids = gone, back = stung or nil })
		end
		-- (small ones with opposite charges drift together)
		if st.tier >= 2 and root and #st.order >= 2 and now >= (st.dragT or 0) then
			st.dragT = now + 0.5
			for _, a in st.order do
				if T.small(a) then
					local ap = H.monsterPos(a)
					local best, bd = nil, 30
					for _, b in st.order do
						local bp = b ~= a and st.on[b].sign ~= st.on[a].sign and H.monsterPos(b)
						if ap and bp and (bp - ap).Magnitude < bd then
							best, bd = bp, (bp - ap).Magnitude
						end
					end
					if best and bd > 5 then
						H.lure(a, best, 0.8)
					end
				end
			end
		end
	end
	function K.form(st: any, on: boolean)
		local _, _, root = T.body(st)
		if on and root then
			for i, m in H.monstersIn(root.Position, 24) do
				if i <= st.rule.max[st.tier] then
					charge(st, m, { fuel = 0 })
				end
			end
		end
	end
	function K.hud(st: any): any
		local p, n = 0, 0
		for _, e in st.on do
			if e.sign > 0 then
				p += 1
			else
				n += 1
			end
		end
		return { n = p + n, max = st.rule.max[st.tier], hot = p > 0 and n > 0, word = if st.stung and os.clock() - st.stung < 1 then "IT CAME BACK" elseif p > 0 and n > 0 then string.format("JOIN THEM  +%d  -%d", p, n) elseif p + n > 0 then (if st.sign > 0 then "NEXT: PLUS" else "NEXT: MINUS") else nil }
	end
	function K.clear(st: any)
		local ids = {}
		for _, e in st.on do
			table.insert(ids, e.id)
		end
		st.on, st.order = {}, {}
		if #ids > 0 then
			T.say(st, "off", { ids = ids })
		end
	end

	function K.moves.spark(c: any, ab: any, st: any)
		local pos = c.root.Position
		local m = T.pick(c, ab.range)
		local at, seen, path = pos, {}, { T.v3t(pos) }
		for i = 1, ab.count do
			if not m then
				break
			end
			seen[m] = true
			at = H.monsterPos(m) or at
			table.insert(path, T.v3t(at))
			c.hit(m, 0.6, pos, i > 1)
			charge(st, m, { fuel = c.dmg * 0.5, c = c })
			m = T.nearest(at, 22, seen)
		end
		c.say("spark", { at = pos, path = path })
	end
	function K.moves.road(c: any, ab: any, st: any)
		local pos, dest, dir = T.dash(c, ab.range, 0.35)
		local side = V(-dir.Z, 0, dir.X)
		c.say("road", { at = pos, to = dest, dir = dir })
		for _, m in H.along(pos, dir, (dest - pos).Magnitude + 3, ab.width) do
			local mp = H.monsterPos(m)
			if mp then
				c.hit(m, 0.6, pos, true)
				charge(st, m, { fuel = c.dmg * 0.5, c = c, sign = if side:Dot(mp - pos) < 0 then 1 else -1 })
			end
		end
	end
	function K.moves.heads(c: any, ab: any, st: any)
		local at = c.smartAim(ab.range, ab.radius)
		c.say("clouds", { at = at, radius = ab.radius, left = ab.duration })
		c.run(ab.duration + 0.05, 1.5, function()
			local list = H.monstersIn(at, ab.radius)
			for i, m in list do
				c.hit(m, 0.2, at, true)
				if not st.on[m] and i <= 6 then
					charge(st, m, { fuel = c.dmg * 0.12, c = c })
				end
			end
			c.say("strike", { at = at, radius = ab.radius, targets = T.spots(list, 6) })
			join(st, true, { at = at, r = ab.radius })
			return true
		end)
	end
	function K.moves.pole(c: any, ab: any, st: any)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		c.say("pole", { at = at, radius = ab.radius, left = ab.duration })
		if not m then
			return
		end
		c.hit(m, 0.45, at)
		c.run(ab.duration, 1, function()
			local mp = H.monsterPos(m)
			if m.hum.Health <= 0 or not mp then
				return false
			end
			-- (each charge near it jumps over; alone, it draws a small one out of the air)
			local list, n = {}, 0
			for _, x in st.order do
				local xp = x ~= m and H.monsterPos(x)
				if xp and (xp - mp).Magnitude < 40 and n < 5 then
					n += 1
					table.insert(list, T.v3t(xp))
					table.insert(list, T.v3t(mp))
					c.hit(x, 0.06, mp, true)
				end
			end
			c.hit(m, math.min(0.12, 0.07 + 0.02 * n), mp, true)
			T.say(st, "bolts", { targets = list, at = T.v3t(mp) })
			return true
		end)
	end
	function K.moves.coil(c: any, ab: any, st: any)
		c.say("coil", { at = c.root.Position, left = ab.duration, radius = ab.radius })
		c.all(H.monstersIn(c.root.Position, ab.radius), 0.4, c.root.Position, true)
		local got: { [any]: number } = {}
		c.onBlow(ab.duration, function(m: any, _amount: number, basic: boolean)
			if basic and (got[m] or 0) < 4 then
				got[m] = (got[m] or 0) + 1
				charge(st, m, { fuel = c.dmg * 0.2, c = c })
				if got[m] % 2 == 0 then
					join(st)
				end
			end
			return true
		end)
		c.onStruck(ab.duration, function(m: any, amount: number)
			if m and m.hum then
				charge(st, m, { fuel = c.dmg * 0.2, c = c })
			end
			return amount * 0.8
		end)
	end
	function K.crown.sky(c: any, ab: any, st: any)
		local at = c.root.Position
		c.say("black", { at = at, radius = ab.radius, time = ab.delay })
		c.after(ab.delay, function()
			for k = 1, 2 do
				c.after((k - 1) * 0.55, function()
					local list = H.monstersIn(at, ab.radius)
					c.all(list, 0.5 + 0.03 * math.min(3, #list - 1), at, k == 2)
					c.say("break", { at = at, radius = ab.radius, targets = T.spots(list, 14), k = k })
				end)
			end
			c.after(0.6, function()
				-- (what is left standing keeps a charge for you)
				for i, m in H.monstersIn(at, 40) do
					if i <= 8 then
						charge(st, m, { fuel = c.dmg * 0.02, c = c })
					end
				end
			end)
		end)
	end
	return K
end
