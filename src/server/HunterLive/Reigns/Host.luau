--[[
	THE HOST (Hunter/ReignsMore: beastcaller). A company that stays: each guard is a place, how many
	blows it can take and how many it has landed (five make a veteran). What they deal comes out of one
	purse the owner's strings fill, so ten of them spend it faster, not for free.
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local PACE, SEES, REACH = 9, 42, 6 -- (PACE: studs each half second)
	local TAKES, VET, EMPTY = 2, 5, 8
	local FILL, EACH = 0.7, 0.09 -- (of a string's end, into the purse; of that end, one guard's blow)

	function K.new(st: any)
		st.men, st.purse, st.unit, st.tickT, st.emptyUntil = {}, 0, 0, 0, 0
	end
	local function off(st: any, g: any, ev: string)
		local i = table.find(st.men, g)
		if not i then
			return
		end
		table.remove(st.men, i)
		T.say(st, ev, { ids = { g.id } })
		if #st.men == 0 and ev == "fell" then
			st.emptyUntil = os.clock() + EMPTY
		end
	end
	local function post(at: Vector3, look: Vector3, i: number): Vector3
		-- (in ranks behind you, four abreast, each with room for a bear)
		local side = V(-look.Z, 0, look.X)
		local row = (i - 1) // 4
		return at - look * (6 + row * 6.5) + side * (((i - 1) % 4) - 1.5) * 5.5
	end
	local function call(st: any, at: Vector3, now: number, force: boolean?): any
		if #st.men >= st.rule.max[st.tier] or (now < st.emptyUntil and not force) then
			return nil
		end
		local _, _, root = T.body(st)
		if not root then
			return nil
		end
		local g = { id = T.id(), pos = V(at.X, root.Position.Y, at.Z), hp = TAKES, blows = 0, nextT = now + 0.4 }
		table.insert(st.men, g)
		T.say(st, "guard", { n = g.id, at = T.v3t(g.pos), k = #st.men, floor = T.floorAt(st) })
		return g
	end
	local function blow(st: any, g: any, m: any)
		local want = st.unit * EACH * (if g.vet then 1.35 else 1)
		local take = math.min(want, st.purse)
		if take <= 0 then
			return
		end
		st.purse -= take
		T.hurt(st, m, take)
		g.blows += 1
		if st.tier >= 2 and not g.vet and g.blows >= VET then
			g.vet = true
			g.hp += 2
			T.say(st, "vet", { n = g.id })
		end
	end
	function K.ender(st: any, m: any, amount: number, how: string)
		local _, _, root = T.body(st)
		local mp = H.monsterPos(m)
		if not root or not mp then
			return
		end
		st.unit = amount
		st.purse = math.min(amount * (1 + 0.25 * #st.men), st.purse + amount * FILL)
		if how == "heavy" then
			if #st.men > 0 then
				st.rush = { m = m, untilT = os.clock() + 2.5 }
				local ids = {}
				for _, g in st.men do
					table.insert(ids, g.id)
				end
				T.say(st, "sent", { ids = ids, to = T.v3t(mp) })
				-- (they arrive together, and spend half the purse at once)
				T.later(st, 0.35, function()
					local all = st.purse * 0.5
					st.purse -= all
					T.hurt(st, m, all)
				end)
			end
		else
			call(st, post(root.Position, H.flat(root.CFrame.LookVector), #st.men + 1), os.clock())
		end
	end
	function K.struck(st: any, m: any, amount: number): number
		if st.wallUntil and os.clock() < st.wallUntil then
			return amount
		end
		local mp = m and m.model and H.monsterPos(m)
		if not mp then
			return amount
		end
		local best, bd = nil, 9
		for _, g in st.men do
			local d = (g.pos - mp).Magnitude
			if d < bd then
				best, bd = g, d
			end
		end
		if not best then
			return amount
		end
		-- (whoever is in its face takes part of it)
		if not st.banner or os.clock() > st.banner.untilT or (best.pos - st.banner.at).Magnitude > st.banner.r then
			best.hp -= 1
			if best.hp <= 0 then
				off(st, best, "fell")
			else
				T.say(st, "hit", { n = best.id })
			end
		end
		return amount * 0.75
	end
	function K.step(st: any, now: number)
		local _, _, root = T.body(st)
		if not root or now < st.tickT then
			return
		end
		st.tickT = now + 0.5
		-- (the ranks turn only when you have really turned or gone on: they swung round with every look)
		local now_ = H.flat(root.CFrame.LookVector)
		if not st.look or st.look:Dot(now_) < 0.5 or not st.stood or (st.stood - root.Position).Magnitude > 6 then
			st.look, st.stood = now_, root.Position
		end
		local look, home = st.look, st.stood
		local list = H.monstersIn(root.Position, SEES)
		local moved, struck = {}, {}
		for i, g in st.men do
			local m = if st.rush and now < st.rush.untilT and st.rush.m.hum.Health > 0 then st.rush.m else list[(i - 1) % math.max(1, #list) + 1]
			if m and (m.hum.Health <= 0 or (st.wallUntil and now < st.wallUntil)) then
				m = nil
			end
			local mp = m and H.monsterPos(m)
			local stop = if mp then REACH - 2 + (m.def.size or 1) else 0.5
			local to = post(home, look, i)
			if mp then
				-- (each has a place of its own round it: they all ran to one spot and stood in each other)
				local a = i * 2.4
				to = mp + V(math.cos(a), 0, math.sin(a)) * stop
				stop = 0.5
			end
			local d = V(to.X - g.pos.X, 0, to.Z - g.pos.Z)
			if (g.pos - root.Position).Magnitude > 90 then
				g.pos = post(root.Position, look, i)
				table.insert(moved, { g.id, math.floor(g.pos.X * 10) / 10, math.floor(g.pos.Z * 10) / 10 })
			elseif d.Magnitude > stop then
				local far = if mp and st.rush and now < st.rush.untilT then PACE * 2 else PACE
				g.pos += d.Unit * math.min(d.Magnitude - stop, far)
				table.insert(moved, { g.id, math.floor(g.pos.X * 10) / 10, math.floor(g.pos.Z * 10) / 10 })
			end
			if mp and now >= g.nextT and (g.pos - mp).Magnitude < REACH + 3 + (m.def.size or 1) and st.purse > 0 then
				local quick = st.banner and now < st.banner.untilT and (g.pos - st.banner.at).Magnitude <= st.banner.r
				g.nextT = now + (if quick then 0.5 else 1)
				blow(st, g, m)
				table.insert(struck, { g.id, math.floor(mp.X * 10) / 10, math.floor(mp.Z * 10) / 10 })
			end
		end
		if #moved > 0 then
			T.say(st, "walk", { to = moved })
		end
		if #struck > 0 then
			T.say(st, "strike", { to = struck })
		end
	end
	function K.form(st: any, on: boolean)
		local _, _, root = T.body(st)
		if on and root then
			st.emptyUntil = 0
			for _ = 1, 2 + st.tier do
				call(st, post(root.Position, H.flat(root.CFrame.LookVector), #st.men + 1), os.clock(), true)
			end
		end
	end
	function K.hud(st: any): any
		local now = os.clock()
		local vets = 0
		for _, g in st.men do
			vets += if g.vet then 1 else 0
		end
		return { n = #st.men, max = st.rule.max[st.tier], hot = vets >= 3, word = if #st.men == 0 and now < st.emptyUntil then "NOBODY COMES" elseif vets > 0 then vets .. (if vets == 1 then " VETERAN" else " VETERANS") else nil }
	end
	function K.clear(st: any)
		local ids = {}
		for _, g in st.men do
			table.insert(ids, g.id)
		end
		st.men, st.purse, st.rush, st.banner, st.wallUntil = {}, 0, nil, nil, nil
		if #ids > 0 then
			T.say(st, "gone", { ids = ids })
		end
	end

	-- a move's own blow fills their purse too, a little
	local function pay(st: any, c: any, share: number)
		st.unit = math.max(st.unit, c.dmg * 0.6)
		st.purse = math.min(st.unit * (1 + 0.25 * #st.men), st.purse + c.dmg * share)
	end
	function K.moves.call(c: any, ab: any, st: any)
		local pos, look = c.root.Position, T.toward(c, ab.range + 6)
		local side = V(-look.Z, 0, look.X)
		for i = 1, ab.count do
			local at = pos + look * 5 + side * (if i == 1 then -3 else 3)
			call(st, at, os.clock(), true)
			c.after((i - 1) * 0.18, function()
				c.all(T.ahead(pos, look, ab.range, 0), 0.45, pos, i > 1)
				c.say("step", { at = at, dir = look, radius = ab.range, k = i })
			end)
		end
		pay(st, c, 0.2)
	end
	function K.moves.charge(c: any, ab: any, st: any)
		local pos, look = c.root.Position, T.toward(c, ab.range)
		local n = #st.men
		local list = H.along(pos, look, ab.range, ab.width)
		c.say("charge", { at = pos, to = pos + look * ab.range, dir = look, count = math.min(n, 6) })
		c.all(list, 0.65, pos)
		for i = 1, math.min(3, n // 2) do
			c.after(i * 0.14, function()
				c.all(list, 0.12, pos, true)
			end)
		end
		for i, g in st.men do
			g.pos = pos + look * (ab.range * 0.7) + V(-look.Z, 0, look.X) * ((i % 5) - 2) * 3
		end
	end
	function K.moves.horn(c: any, ab: any, st: any)
		local at = T.at(c, ab.range, ab.radius)
		c.say("horn", { at = c.root.Position, to = at, radius = ab.radius, time = 0.7 })
		for i = 1, 3 do
			local a = i / 3 * math.pi * 2
			call(st, at + V(math.cos(a), 0, math.sin(a)) * ab.radius, os.clock(), true)
		end
		c.after(0.7, function()
			c.all(H.monstersIn(at, ab.radius), 0.8 + 0.03 * #st.men, at)
			c.say("fall", { at = at, radius = ab.radius })
			for i, g in st.men do
				local a = i * 2.4
				g.pos = V(at.X, c.root.Position.Y, at.Z) + V(math.cos(a), 0, math.sin(a)) * 5
			end
		end)
		pay(st, c, 0.2)
	end
	function K.moves.line(c: any, ab: any, st: any)
		while #st.men < 3 do
			if not call(st, post(c.root.Position, c.look, #st.men + 1), os.clock(), true) then
				break
			end
		end
		st.wallUntil = os.clock() + ab.duration
		c.say("line", { at = c.root.Position, left = ab.duration, count = math.min(8, #st.men) })
		c.all(H.monstersIn(c.root.Position, 10), 0.5, c.root.Position)
		local each = {}
		c.onStruck(ab.duration, function(_m: any, amount: number)
			-- (each guard takes one whole blow; after that they share it)
			for _, g in st.men do
				if not each[g] then
					each[g] = true
					T.say(st, "hit", { n = g.id })
					return 0
				end
			end
			return amount * 0.8
		end)
	end
	function K.moves.banner(c: any, ab: any, st: any)
		local at = c.root.Position
		st.banner = { at = at, r = ab.radius, untilT = os.clock() + ab.duration }
		c.say("banner", { at = at, radius = ab.radius, left = ab.duration })
		c.all(H.monstersIn(at, ab.radius), 0.4, at)
		call(st, at + c.look * 5, os.clock(), true)
		pay(st, c, 0.5)
		H.addBuff(c.player, { speed = 1.15 }, ab.duration)
	end
	function K.crown.banners(c: any, ab: any, st: any)
		local at = c.root.Position
		c.say("raise", { at = at, radius = ab.radius, time = ab.delay })
		c.after(ab.delay, function()
			for k = 1, 3 do
				c.after((k - 1) * 0.35, function()
					c.all(H.monstersIn(at, ab.radius), 0.36, at, k > 1)
					c.say("through", { at = at, radius = ab.radius, k = k })
				end)
			end
			c.after(1.2, function()
				st.emptyUntil = 0
				for i = #st.men + 1, st.rule.max[st.tier] do
					call(st, post(c.root.Position, H.flat(c.root.CFrame.LookVector), i), os.clock(), true)
				end
				pay(st, c, 0.1)
			end)
		end)
	end
	return K
end
