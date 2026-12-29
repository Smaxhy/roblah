--[[
	STANDING STONES (Hunter/ReignsMore: sentinel). A stone is a place with a little Health of its own.
	One that stands on the line between them and a foe takes the blow. Kicked, it lands on somebody.
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local LIFE, HOLDS, FROM_STRING, NEAR, BARE = 22, 3, 0.6, 26, 1.1

	function K.new(st: any)
		st.stones = {}
	end
	local function gone(st: any, list: { any }, ev: string, d: any?)
		local ids = {}
		for _, s in list do
			local i = table.find(st.stones, s)
			if i then
				table.remove(st.stones, i)
				table.insert(ids, s.id)
			end
		end
		if #ids > 0 then
			local m = d or {}
			m.ids = ids
			T.say(st, ev, m)
		end
	end
	-- o: { fuel, c? }
	local function raise(st: any, at: Vector3, o: any): any
		local _, h, root = T.body(st)
		if not root then
			return nil
		end
		if #st.stones >= st.rule.max[st.tier] then
			gone(st, { st.stones[1] }, "fell")
		end
		local s = { id = T.id(), pos = V(at.X, root.Position.Y, at.Z), hp = HOLDS, fuel = o.fuel, c = o.c, untilT = os.clock() + LIFE }
		table.insert(st.stones, s)
		T.say(st, "stone", { n = s.id, at = T.v3t(s.pos), left = LIFE, floor = T.floor(root, h) })
		return s
	end
	local function land(st: any, s: any, m: any)
		if m.hum.Health <= 0 then
			return
		end
		if s.c then
			if s.c.fine() then
				s.c.hit(m, s.fuel / math.max(1, s.c.dmg), s.pos, true)
			end
		else
			T.hurt(st, m, s.fuel)
		end
	end
	local function throw(st: any, list: { any }, m: any)
		local mp = H.monsterPos(m)
		if not mp or #list == 0 then
			return
		end
		gone(st, list, "thrown", { to = T.v3t(mp) })
		T.later(st, 0.28, function()
			for _, s in list do
				land(st, s, m)
				for _, x in H.monstersIn(mp, 6) do
					if x ~= m then
						land(st, { fuel = s.fuel * 0.4, c = s.c, pos = s.pos }, x)
					end
				end
			end
		end)
	end
	local function near(st: any, at: Vector3, most: number, range: number): { any }
		local list = {}
		for _, s in st.stones do
			if (s.pos - at).Magnitude <= range then
				table.insert(list, s)
			end
		end
		table.sort(list, function(a, b)
			return (a.pos - at).Magnitude < (b.pos - at).Magnitude
		end)
		while #list > most do
			table.remove(list)
		end
		return list
	end

	function K.ender(st: any, m: any, amount: number, how: string)
		local _, _, root = T.body(st)
		local mp = H.monsterPos(m)
		if not root or not mp then
			return
		end
		if how == "heavy" then
			throw(st, near(st, mp, st.tier + 1, 40), m)
			return
		end
		-- (beside it, on the side that leaves room to step behind)
		local dir = H.flat(mp - root.Position)
		local side = V(-dir.Z, 0, dir.X) * (if #st.stones % 2 == 0 then 1 else -1)
		raise(st, mp - dir * 2 + side * (5 + (m.def.size or 1)), { fuel = amount * FROM_STRING })
	end
	-- the stone on the way from a foe to them, if there is one
	local function between(st: any, from: Vector3, to: Vector3): any
		local off = V(to.X - from.X, 0, to.Z - from.Z)
		local len = off.Magnitude
		if len < 1 then
			return nil
		end
		local dir = off / len
		for _, s in st.stones do
			local r = V(s.pos.X - from.X, 0, s.pos.Z - from.Z)
			local along = r:Dot(dir)
			if along > -1 and along < len + 1 and (r - dir * along).Magnitude < 3.6 then
				return s
			end
		end
		return nil
	end
	function K.struck(st: any, m: any, amount: number): number
		local _, _, root = T.body(st)
		local mp = m and m.model and H.monsterPos(m)
		if not root then
			return amount
		end
		if st.tier >= 2 and mp then
			local s = between(st, mp, root.Position)
			if s then
				s.hp -= 1
				if s.hp <= 0 then
					gone(st, { s }, "broke")
				else
					T.say(st, "chip", { n = s.id, at = T.v3t(s.pos) })
				end
				return 0
			end
		end
		if #near(st, root.Position, 1, NEAR) == 0 then
			return amount * BARE
		end
		return amount
	end
	function K.step(st: any, now: number)
		local _, _, root = T.body(st)
		local list = {}
		for _, s in st.stones do
			if now >= s.untilT or (root and (s.pos - root.Position).Magnitude > 140) then
				table.insert(list, s)
			end
		end
		gone(st, list, "fell")
		st.bare = root ~= nil and #near(st, root.Position, 1, NEAR) == 0
	end
	function K.form(st: any, on: boolean)
		local _, _, root = T.body(st)
		if on and root then
			local n = math.min(st.tier, st.rule.max[st.tier] - #st.stones)
			for i = 1, n do
				local a = i / n * math.pi * 2
				raise(st, root.Position + V(math.cos(a), 0, math.sin(a)) * 8, { fuel = 0 })
			end
		end
	end
	function K.hud(st: any): any
		local n = #st.stones
		return { n = n, max = st.rule.max[st.tier], hot = n >= st.rule.max[st.tier], word = if n >= st.rule.max[st.tier] then "THROW THEM" elseif st.bare and n > 0 then "TOO FAR FROM STONE" else nil }
	end
	function K.clear(st: any)
		gone(st, table.clone(st.stones), "fell")
	end

	function K.moves.fist(c: any, ab: any, st: any)
		local at = T.at(c, ab.range, ab.radius)
		c.say("mark", { at = at, radius = ab.radius, time = 0.25 })
		c.after(0.25, function()
			c.all(H.monstersIn(at, ab.radius), 0.75, at)
			c.say("fist", { at = at, radius = ab.radius })
			raise(st, at, { fuel = c.dmg * 0.35, c = c })
		end)
	end
	function K.moves.cliff(c: any, ab: any, st: any)
		local pos, look = c.root.Position, c.look
		local at = pos + look * 9
		local side = V(-look.Z, 0, look.X)
		c.all(H.monstersIn(at + look * 3, ab.radius), 0.85, pos)
		c.say("cliff", { at = at, dir = look, radius = ab.radius })
		for _, s in { -1, 1 } do
			raise(st, at + side * s * 3.2, { fuel = c.dmg * 0.25, c = c })
		end
	end
	function K.moves.range(c: any, ab: any, st: any)
		local pos, look = c.root.Position, c.look
		c.say("range", { at = pos, to = pos + look * ab.range, dir = look })
		c.all(H.along(pos, look, ab.range, ab.width), 0.8, pos)
		local list = {}
		for _, s in st.stones do
			local r = V(s.pos.X - pos.X, 0, s.pos.Z - pos.Z)
			local along = r:Dot(look)
			if along > 0 and along < ab.range and (r - look * along).Magnitude < ab.width + 3 then
				table.insert(list, s)
			end
		end
		gone(st, list, "broke")
		for _, s in list do
			for _, m in H.monstersIn(s.pos, 11) do
				land(st, s, m)
				c.hit(m, 0.12, s.pos, true)
			end
		end
	end
	function K.moves.shackles(c: any, ab: any, st: any)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		c.say("shackles", { at = at, radius = ab.radius, left = ab.duration })
		if not m then
			return
		end
		c.hit(m, 0.55, at)
		local spent = 0
		c.run(ab.duration, 0.6, function()
			if m.hum.Health <= 0 then
				return false
			end
			local s = near(st, H.monsterPos(m) or at, 1, 60)[1]
			if s then
				throw(st, { s }, m)
			elseif spent < 0.55 then
				spent += 0.14
				c.hit(m, 0.14, at, true) -- (with none left to roll in, what holds it squeezes)
			end
			return true
		end)
	end
	function K.moves.throne(c: any, ab: any, st: any)
		local at = c.root.Position
		local mine = {}
		c.say("throne", { at = at, radius = ab.radius, left = ab.duration })
		for i = 1, 3 do
			local a = i / 3 * math.pi * 2
			table.insert(mine, raise(st, at + V(math.cos(a), 0, math.sin(a)) * 6.5, { fuel = c.dmg * 0.25, c = c }))
		end
		c.all(H.monstersIn(at, ab.radius), 0.4, at)
		c.onStruck(ab.duration, function(_m: any, amount: number)
			-- (any of the three takes it, wherever it comes from)
			for _, s in mine do
				if table.find(st.stones, s) then
					s.hp -= 1
					if s.hp <= 0 then
						gone(st, { s }, "broke")
					else
						T.say(st, "chip", { n = s.id, at = T.v3t(s.pos) })
					end
					return 0
				end
			end
			return amount
		end)
		c.after(ab.duration, function()
			for _, s in mine do
				if table.find(st.stones, s) then
					local m = T.nearest(s.pos, 40, nil)
					if m then
						throw(st, { s }, m)
					end
				end
			end
		end)
	end
	function K.crown.peak(c: any, ab: any, st: any)
		local at = c.root.Position
		c.say("shake", { at = at, radius = ab.radius, time = ab.delay })
		gone(st, table.clone(st.stones), "fell")
		c.after(ab.delay, function()
			c.all(H.monstersIn(at, ab.radius), 0.45, at)
			c.say("peaks", { at = at, radius = ab.radius })
		end)
		c.after(ab.delay + 1, function()
			c.all(H.monstersIn(at, ab.radius), 0.6, at)
			c.say("down", { at = at, radius = ab.radius })
			for i = 1, 3 do
				local a = i / 3 * math.pi * 2
				raise(st, c.root.Position + V(math.cos(a), 0, math.sin(a)) * 9, { fuel = c.dmg * 0.02, c = c })
			end
		end)
	end
	-- (only in the form: Hunter/Forms) a ring of peaks that walks in, and falls on what it gathered
	function K.awake(c: any, ab: any, st: any)
		local at = c.root.Position
		T.safe(c, 0.5)
		c.say("ring", { at = at, radius = ab.radius, time = ab.delay })
		local n = 0
		c.run(ab.delay + 0.1, ab.delay / 6, function()
			n += 1
			for _, m in H.monstersIn(at, ab.radius) do
				local mp = H.monsterPos(m)
				if mp and T.small(m) and V(mp.X - at.X, 0, mp.Z - at.Z).Magnitude > 9 then
					H.push(m, at, { pull = true })
				end
			end
			return n < 5
		end)
		c.after(ab.delay, function()
			for _, m in H.monstersIn(at, ab.radius) do
				local mp = H.monsterPos(m)
				local close = mp ~= nil and V(mp.X - at.X, 0, mp.Z - at.Z).Magnitude < 15
				c.hit(m, if close then 1 else 0.6, at)
			end
			c.say("fall", { at = at, radius = ab.radius })
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2
				raise(st, at + V(math.cos(a), 0, math.sin(a)) * 9, { fuel = c.dmg * 0.03, c = c })
			end
		end)
	end
	return K
end
