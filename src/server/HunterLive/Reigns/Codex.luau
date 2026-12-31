--[[
	A SHAPE OF STARS (Hunter/ReignsMore: arcanist). Stars are places. Three or more make a shape (the
	outline round them all); closing it burns what stands inside, the more the more stars. Lines cut.
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local LIFE, WORTH, CUT = 16, 0.5, 0.12

	function K.new(st: any)
		st.stars, st.cutT, st.sureUntil = {}, {}, 0
	end
	local function out(st: any, list: { any }, ev: string, d: any?)
		local ids = {}
		for _, s in list do
			local i = table.find(st.stars, s)
			if i then
				table.remove(st.stars, i)
				table.insert(ids, s.id)
			end
		end
		if #ids > 0 then
			local m = d or {}
			m.ids = ids
			T.say(st, ev, m)
		end
	end
	-- the outline round them all, in order (a line round points: the lowest first, always turning left)
	local function shape(st: any): { any }
		local p = table.clone(st.stars)
		if #p < 3 then
			return p
		end
		table.sort(p, function(a, b)
			return if a.pos.X == b.pos.X then a.pos.Z < b.pos.Z else a.pos.X < b.pos.X
		end)
		local function turn(a: any, b: any, c: any): number
			return (b.pos.X - a.pos.X) * (c.pos.Z - a.pos.Z) - (b.pos.Z - a.pos.Z) * (c.pos.X - a.pos.X)
		end
		local hull: { any } = {}
		for pass = 1, 2 do
			local from = #hull
			local a, b, by = 1, #p, 1
			if pass == 2 then
				a, b, by = #p, 1, -1
			end
			for i = a, b, by do
				while #hull >= from + 2 and turn(hull[#hull - 1], hull[#hull], p[i]) <= 0 do
					table.remove(hull)
				end
				table.insert(hull, p[i])
			end
			table.remove(hull)
		end
		return hull
	end
	local function inside(hull: { any }, at: Vector3, slack: number): boolean
		if #hull < 3 then
			return false
		end
		for i, a in hull do
			local b = hull[i % #hull + 1]
			local ex, ez = b.pos.X - a.pos.X, b.pos.Z - a.pos.Z
			local len = math.max(0.1, math.sqrt(ex * ex + ez * ez))
			if (ex * (at.Z - a.pos.Z) - ez * (at.X - a.pos.X)) / len < -slack then
				return false
			end
		end
		return true
	end
	local function draw(st: any)
		-- (the outline, for the lines the client draws between them)
		local ids = {}
		for _, s in shape(st) do
			table.insert(ids, s.id)
		end
		T.say(st, "shape", { ids = ids })
	end
	local function set(st: any, at: Vector3, quiet: boolean?)
		local _, _, root = T.body(st)
		if not root then
			return
		end
		while #st.stars >= st.rule.max[st.tier] do
			out(st, { st.stars[1] }, "gone")
		end
		local s = { id = T.id(), pos = V(at.X, root.Position.Y, at.Z), untilT = os.clock() + LIFE }
		table.insert(st.stars, s)
		T.say(st, "star", { n = s.id, at = T.v3t(s.pos), left = LIFE, floor = T.floorAt(st) })
		if not quiet and #st.stars >= 2 then
			draw(st)
		end
	end
	-- foes near enough for a shape of this Hunter's to hold them
	local function around(st: any, hull: { any }, slack: number): { any }
		local mid, r = V(0, 0, 0), 0
		for _, s in hull do
			mid += s.pos / #hull
		end
		for _, s in hull do
			r = math.max(r, (s.pos - mid).Magnitude)
		end
		local list = {}
		for _, m in H.monstersIn(mid, r + slack) do
			local mp = H.monsterPos(m)
			if mp and inside(hull, mp, slack + (m.def.size or 1)) then
				table.insert(list, m)
			end
		end
		return list
	end
	-- fn(m) for each foe inside
	local function close(st: any, fn: (any) -> ()): number
		local hull = shape(st)
		if #hull < 3 then
			return 0
		end
		local list = around(st, hull, 2.5)
		local pts = {}
		for _, s in hull do
			table.insert(pts, T.v3t(s.pos))
		end
		out(st, table.clone(st.stars), "closed", { targets = pts })
		for _, m in list do
			fn(m)
		end
		return #list
	end
	function K.ender(st: any, m: any, amount: number, how: string)
		local mp = H.monsterPos(m)
		if not mp then
			return
		end
		st.unit = amount
		if how == "heavy" then
			local n = #st.stars
			if n >= 3 then
				close(st, function(x)
					T.hurt(st, x, amount * (WORTH + 0.22 * (n - 2)))
				end)
			end
			return
		end
		-- (a little off to one side, each in turn, so three strings on one foe make a shape round it)
		local a = #st.stars * 2.1
		set(st, mp + V(math.cos(a), 0, math.sin(a)) * (6 + (m.def.size or 1)))
	end
	function K.struck(st: any, _m: any, amount: number): number
		if #st.stars > 0 and os.clock() >= st.sureUntil then
			out(st, { st.stars[#st.stars] }, "blot")
			draw(st)
		end
		return amount
	end
	function K.step(st: any, now: number)
		local old = {}
		for _, s in st.stars do
			if now >= s.untilT then
				table.insert(old, s)
			end
		end
		if #old > 0 then
			out(st, old, "gone")
			draw(st)
		end
		if st.tier < 2 or #st.stars < 2 or not st.unit then
			return
		end
		local hull = shape(st)
		for i, a in hull do
			local b = hull[i % #hull + 1]
			local off = b.pos - a.pos
			if off.Magnitude > 1 and off.Magnitude < 70 then
				for _, m in H.along(a.pos, off.Unit, off.Magnitude, 1.6) do
					if now >= (st.cutT[m] or 0) then
						st.cutT[m] = now + 1
						T.hurt(st, m, st.unit * CUT)
						local mp = H.monsterPos(m)
						if mp then
							T.say(st, "cut", { at = T.v3t(mp) })
						end
					end
				end
			end
		end
		if now > (st.sweepT or 0) then
			st.sweepT = now + 20
			st.cutT = {}
		end
	end
	function K.form(st: any, on: boolean)
		local _, _, root = T.body(st)
		if on and root then
			st.sureUntil = os.clock() + 12
			for i = 1, st.tier + 1 do
				local a = i / (st.tier + 1) * math.pi * 2
				set(st, root.Position + V(math.cos(a), 0, math.sin(a)) * 13, i < st.tier + 1)
			end
		end
	end
	function K.hud(st: any): any
		local n = #st.stars
		return { n = n, max = st.rule.max[st.tier], hot = n >= 3, word = if n >= 3 then "CLOSE IT" elseif n > 0 then string.format("%d MORE", 3 - n) else nil }
	end
	function K.clear(st: any)
		out(st, table.clone(st.stars), "gone")
	end

	function K.moves.line(c: any, ab: any, st: any)
		local pos = c.root.Position
		local dir = T.toward(c, ab.range)
		c.all(H.along(pos, dir, ab.range, ab.width), 1, pos)
		local at = T.at(c, ab.range, 4)
		c.say("line", { at = pos, to = pos + dir * ab.range, dir = dir })
		set(st, at + dir * 5)
	end
	function K.moves.turn(c: any, ab: any, st: any)
		local pos, dest = T.dash(c, ab.range, 0.35, true)
		c.say("turn", { at = pos, to = dest, radius = ab.radius })
		-- (as much as the other crowns' step moves: at 0.8 an S+ Arcanist lost by it; over 1.35 it is worth more than a move may be: tests/move_play_check, tests/form_check 11)
		c.all(H.monstersIn(dest, ab.radius), 1.3, dest)
		set(st, pos, true)
		set(st, dest)
	end
	function K.moves.volley(c: any, ab: any, st: any)
		local from = {}
		for _, s in st.stars do
			table.insert(from, s.pos)
		end
		if #from == 0 then
			local look = c.look
			for i = 1, ab.count do
				table.insert(from, c.root.Position - look * 3 + V(-look.Z, 0, look.X) * (i - 2.5) * 4)
			end
		end
		local each = (0.95 + 0.05 * #from) / (#from * 2)
		for k = 0, 1 do
			for i, at in from do
				c.after(0.12 + k * 0.45 + i * 0.05, function()
					local m = T.nearest(at, ab.range, nil)
					local mp = m and H.monsterPos(m)
					if m and mp then
						c.hit(m, each, at, true)
						c.say("beam", { at = at, to = mp, k = i })
					end
				end)
			end
		end
	end
	function K.moves.seal(c: any, ab: any, st: any)
		local at = T.at(c, ab.range, ab.radius)
		c.say("seal", { at = at, radius = ab.radius })
		c.all(H.monstersIn(at, ab.radius), 0.45, at)
		out(st, table.clone(st.stars), "gone")
		for i = 1, 3 do
			local a = i / 3 * math.pi * 2
			set(st, at + V(math.cos(a), 0, math.sin(a)) * ab.radius, i < 3)
		end
		c.after(1, function()
			close(st, function(m)
				c.hit(m, 0.75, at, true)
			end)
		end)
	end
	function K.moves.margin(c: any, ab: any, st: any)
		local at = c.root.Position
		out(st, table.clone(st.stars), "gone")
		st.sureUntil = os.clock() + ab.duration
		for i = 1, 4 do
			local a = i / 4 * math.pi * 2
			set(st, at + V(math.cos(a), 0, math.sin(a)) * ab.radius, i < 4)
		end
		c.say("margin", { at = at, radius = ab.radius, left = ab.duration })
		c.all(H.monstersIn(at, ab.radius), 0.5, at)
		c.onStruck(ab.duration, function(_m: any, amount: number)
			return if inside(shape(st), c.root.Position, 1) then amount * 0.6 else amount
		end)
	end
	function K.crown.page(c: any, ab: any, st: any)
		local at = c.root.Position
		local had = #st.stars
		out(st, table.clone(st.stars), "gone")
		c.say("write", { at = at, radius = ab.radius, time = ab.delay })
		c.after(ab.delay, function()
			-- (with all six stars up it's 0.97 of the move: 520,000 at the very top, and no more)
			c.all(H.monstersIn(at, ab.radius), 0.8 + 0.028 * had, at)
			c.say("page", { at = at, radius = ab.radius })
			for i = 1, 3 do
				local a = i / 3 * math.pi * 2
				set(st, c.root.Position + V(math.cos(a), 0, math.sin(a)) * 14, i < 3)
			end
		end)
	end
	return K
end
