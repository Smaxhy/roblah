--[[
	THE DEBT (Hunter/ReignsMore: bulwark). Part of what lands on them is owed, as a share of their
	Health: a heavy string or a move pays it back. Held full too long, it breaks on them (never dead).
]]
return function(T: any): any
	local H = T.H
	local K: any = { moves = {}, crown = {} }
	local PART = 0.25 -- (of a blow that goes in instead of through)
	local WORTH = 2.5 -- (and what it is worth in there)
	local CRACK, HURTS, FLOOR = 5, 0.08, 0.12

	function K.new(st: any)
		st.owed, st.fullAt = 0, nil
	end
	local function most(st: any): number
		return st.rule.hold[st.tier]
	end
	local function owe(st: any, amount: number)
		local _, h = T.body(st)
		if h then
			st.owed = math.min(most(st), st.owed + amount / math.max(1, h.MaxHealth))
			if st.owed >= most(st) - 1e-6 then
				st.fullAt = st.fullAt or os.clock()
			end
		end
	end
	local function spend(st: any, part: number): number
		local out = st.owed * part
		st.owed -= out
		if out > 0 then
			st.fullAt = nil
		end
		return out
	end
	local function fromFront(st: any, m: any): boolean
		local _, _, root = T.body(st)
		local mp = m and m.model and H.monsterPos(m)
		if not root or not mp then
			return false
		end
		return H.flat(root.CFrame.LookVector):Dot(H.flat(mp - root.Position)) > 0.1
	end

	function K.ender(st: any, m: any, amount: number, how: string)
		local _, _, root = T.body(st)
		if not root then
			return
		end
		if how == "heavy" then
			local had = spend(st, 1)
			if had > 0.01 then
				local mp = H.monsterPos(m)
				local look = H.flat(if mp and (mp - root.Position).Magnitude > 1 then mp - root.Position else root.CFrame.LookVector)
				T.say(st, "paid", { at = T.v3t(root.Position), dir = { look.X, 0, look.Z }, full = math.floor(had * 20) / 20 })
				for _, x in T.ahead(root.Position, look, 17, 0.1) do
					T.hurt(st, x, amount * math.min(1.4, had * 1.8))
				end
			end
		elseif st.tier >= 2 and st.owed > 0.06 then
			st.owed -= 0.05
			st.fullAt = nil
			H.addGuard(st.player, 0.8, 2.5)
			T.say(st, "steady", { at = T.v3t(root.Position) })
		end
	end
	function K.struck(st: any, _m: any, amount: number): number
		owe(st, amount * PART * WORTH)
		return amount * (1 - PART)
	end
	function K.step(st: any, now: number)
		local _, h = T.body(st)
		if st.fullAt and h and now - st.fullAt > CRACK then
			local part = math.max(0, math.min(h.MaxHealth * HURTS, h.Health - h.MaxHealth * FLOOR))
			h.Health -= part
			st.owed, st.fullAt = 0, nil
			T.say(st, "crack", {})
		end
	end
	function K.form(st: any, on: boolean)
		if on then
			st.owed = math.max(st.owed, most(st) * 0.5)
		end
	end
	function K.hud(st: any): any
		local pct = math.floor(st.owed / most(st) * 20 + 0.5) * 5
		return { n = pct, max = 100, hot = pct >= 60, word = if st.fullAt then "CRACKING" elseif pct >= 60 then "PAY IT BACK" else nil }
	end
	function K.clear(st: any)
		st.owed, st.fullAt = 0, nil
	end

	-- ══ the moves ══
	function K.moves.edge(c: any, ab: any, st: any)
		local pos, look = c.root.Position, c.look
		local had = spend(st, 0.4)
		c.all(T.ahead(pos, look, ab.range, ab.arc), 0.75 + math.min(0.35, had * 1.5), pos)
		c.say("edge", { at = pos, dir = look, radius = ab.range, full = had })
	end
	function K.moves.charge(c: any, ab: any, st: any)
		local pos, dest, dir = T.dash(c, ab.range, 0.2)
		c.say("charge", { at = pos, to = dest, dir = dir, left = ab.duration })
		for _, m in H.along(pos, dir, (dest - pos).Magnitude + 4, ab.width) do
			c.hit(m, 1, pos)
			H.push(m, pos, { knock = 30 })
		end
		c.onStruck(ab.duration, function(m: any, amount: number)
			if fromFront(st, m) then
				owe(st, amount)
				return 0
			end
			return amount
		end)
	end
	function K.moves.halo(c: any, ab: any, st: any)
		c.say("halo", { at = c.root.Position, left = ab.duration, radius = ab.radius })
		c.all(T.ahead(c.root.Position, c.look, ab.radius + 5, 0.2), 0.3, c.root.Position)
		c.onStruck(ab.duration, function(m: any, amount: number)
			if fromFront(st, m) then
				owe(st, amount * 1.2)
				T.say(st, "rang", {})
				return 0
			end
			return amount
		end)
		c.after(ab.duration, function()
			local pos, look = c.root.Position, H.flat(c.root.CFrame.LookVector)
			c.all(T.ahead(pos, look, 20, 0.3), 0.7, pos)
			c.say("push", { at = pos, dir = look, radius = 20 })
		end)
	end
	function K.moves.chains(c: any, ab: any, st: any)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		local tied = H.monstersIn(at, ab.radius)
		local pts = {}
		local on: { [any]: number } = {}
		for i, x in tied do
			if i <= 4 then
				c.hit(x, 0.5, at)
				on[x] = 0
				table.insert(pts, T.v3t(H.monsterPos(x) or at))
			end
		end
		c.say("chains", { at = at, radius = ab.radius, left = ab.duration, targets = pts })
		c.onStruck(ab.duration, function(x: any, amount: number)
			if on[x] and on[x] < 0.6 then
				on[x] += 0.15
				c.hit(x, 0.15, at, true)
			end
			return amount
		end)
		c.after(ab.duration, function()
			for x, had in on do
				if x.hum.Health > 0 and had < 0.6 then
					c.hit(x, (0.6 - had) * 0.6, at, true) -- (what it didn't owe for, it pays most of)
				end
			end
		end)
	end
	function K.moves.roof(c: any, ab: any, st: any)
		local at = c.root.Position
		c.say("roof", { at = at, left = ab.duration, radius = ab.radius })
		for _, p in H.playersIn(at, ab.radius) do
			c.onStruck(ab.duration, function(_m: any, amount: number)
				owe(st, amount * 0.5)
				return amount * 0.5
			end, p.player)
		end
		c.after(ab.duration, function()
			c.all(H.monstersIn(at, ab.radius), 1, at)
			c.say("fall", { at = at, radius = ab.radius })
		end)
	end
	function K.crown.city(c: any, ab: any, st: any)
		local at = c.root.Position
		c.say("coming", { at = at, radius = ab.radius, time = ab.delay })
		c.onStruck(ab.delay, function(_m: any, amount: number)
			owe(st, amount)
			return 0
		end)
		c.after(ab.delay, function()
			local full = math.min(1, spend(st, 1) / most(st))
			c.all(H.monstersIn(at, ab.radius), 0.7 + 0.35 * full, at)
			for _, p in H.playersIn(at, ab.radius) do
				H.healPlayer(p, 0.15 + 0.15 * full)
			end
			for _, a in H.npcAlliesIn(at, ab.radius) do
				H.healNpc(a, 0.2)
			end
			c.say("city", { at = at, radius = ab.radius, full = full })
		end)
	end
	return K
end
