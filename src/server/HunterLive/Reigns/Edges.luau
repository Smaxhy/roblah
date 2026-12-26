--[[
	STANDING BLADES (Hunter/Reign: blade_master). A blade is a place and a share of damage: it does
	its work once, when it comes home, is stepped to, or breaks for its owner. Never more than ten.
]]
return function(T: any): any
	local H = T.H
	local flat = H.flat
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local LIFE, FAR = 25, 130
	local OPEN = 0.02 -- (how much more each one standing lets through)
	local FROM_STRING = { 0.45, 0.7, 0.7 } -- (of the blow that left it; from SS+ they are longer and cut deeper)
	local WIDTH = 3.5

	local function most(st: any): number
		return st.rule.max[st.tier]
	end
	function K.new(st: any)
		st.blades = {}
		st.emptyUntil, st.guardUntil, st.throwAt = 0, 0, 0
	end
	-- what one blade does to one foe: its move's own hit, or a share of the blow that left it
	local function cut(st: any, b: any, m: any)
		if b.c then
			if b.c.fine() then
				b.c.hit(m, b.share, b.pos, true)
			end
		else
			T.hurt(st, m, b.amount)
		end
	end
	-- these come home at once: each cuts whatever stands between it and them
	local function home(st: any, list: { any }, why: string?)
		local _, h, root = T.body(st)
		if not root or #list == 0 then
			return
		end
		local to = root.Position
		local ids = {}
		for _, b in list do
			local at = table.find(st.blades, b)
			if at then
				table.remove(st.blades, at)
			end
			table.insert(ids, b.id)
		end
		T.say(st, "home", { ids = ids, to = T.v3t(to), why = why, floor = T.floor(root, h) })
		T.later(st, 0.14, function()
			for _, b in list do
				local off = V(to.X - b.pos.X, 0, to.Z - b.pos.Z)
				local len = off.Magnitude
				for _, m in H.along(b.pos, if len > 0.5 then off.Unit else V(0, 0, -1), len, WIDTH) do
					cut(st, b, m)
				end
			end
		end)
	end
	local function leave(st: any, at: Vector3, o: any): any
		local _, h, root = T.body(st)
		if not root or os.clock() < st.emptyUntil then
			return nil
		end
		if #st.blades >= most(st) then
			home(st, { st.blades[1] }, "full")
		end
		local b: any = { id = T.id(), pos = V(at.X, root.Position.Y, at.Z), t = os.clock(), c = o.c, share = o.share, amount = o.amount }
		table.insert(st.blades, b)
		T.say(st, "blade", { n = b.id, at = T.v3t(b.pos), floor = T.floor(root, h), left = LIFE })
		return b
	end

	function K.ender(st: any, m: any, amount: number, how: string)
		local _, _, root = T.body(st)
		local mp = H.monsterPos(m)
		if not root or not mp then
			return
		end
		if how == "heavy" then
			home(st, table.clone(st.blades), "called")
			return
		end
		local out = V(mp.X - root.Position.X, 0, mp.Z - root.Position.Z)
		local dir = if out.Magnitude > 0.5 then out.Unit else flat(root.CFrame.LookVector)
		local side = V(-dir.Z, 0, dir.X)
		local behind = mp + dir * (4 + m.def.size)
		if st.form then
			leave(st, behind + side * 3, { amount = amount * FROM_STRING[st.tier] / 2 })
			leave(st, behind - side * 3, { amount = amount * FROM_STRING[st.tier] / 2 })
		else
			leave(st, behind, { amount = amount * FROM_STRING[st.tier] })
		end
	end
	function K.dodge(st: any)
		local _, _, root = T.body(st)
		local now = os.clock()
		if not root or st.tier < 2 or now < st.throwAt then
			return
		end
		for _, b in st.blades do
			local off = V(b.pos.X - root.Position.X, 0, b.pos.Z - root.Position.Z)
			if off.Magnitude < 9 then
				local best, bd = nil, 45
				for _, m in H.monstersIn(b.pos, 45) do
					local mp = H.monsterPos(m)
					local d = mp and (mp - b.pos).Magnitude or 99
					if d < bd then
						best, bd = m, d
					end
				end
				local w = H.walking[st.player]
				if best and w then
					st.throwAt = now + 3
					table.remove(st.blades, table.find(st.blades, b) :: number)
					T.say(st, "thrown", { ids = { b.id }, to = T.v3t(H.monsterPos(best)) })
					cut(st, b, best)
					w.dodges = math.min(w.dodgeMax or 2, (w.dodges or 0) + 1)
					local ch = st.player.Character
					if ch then
						ch:SetAttribute("Dodges", w.dodges)
						ch:SetAttribute("DodgeRefund", (ch:GetAttribute("DodgeRefund") or 0) + 1)
					end
				end
				return
			end
		end
	end
	function K.struck(st: any, m: any, amount: number): number
		local now = os.clock()
		if now < st.guardUntil and #st.blades > 0 then
			-- (one blade for one blow)
			local b = st.blades[#st.blades]
			table.remove(st.blades)
			local mp = H.monsterPos(m)
			T.say(st, "broke", { ids = { b.id }, to = mp and T.v3t(mp) or nil })
			if mp then
				H.as(st.player, cut, st, b, m)
			end
			return 0
		end
		return amount * (1 + OPEN * #st.blades)
	end
	function K.step(st: any, now: number)
		local _, _, root = T.body(st)
		local gone = {}
		for i = #st.blades, 1, -1 do
			local b = st.blades[i]
			if not root or now - b.t > LIFE or (b.pos - root.Position).Magnitude > FAR or (b.c and not b.c.fine()) then
				table.insert(gone, b.id)
				table.remove(st.blades, i)
			end
		end
		if #gone > 0 then
			T.say(st, "gone", { ids = gone })
		end
	end
	function K.form(st: any, on: boolean)
		local _, _, root = T.body(st)
		if not on or not root then
			return
		end
		-- (five of them fall round you, and light strings leave two)
		local n = math.min(({ 1, 3, 5 })[st.tier], most(st) - #st.blades)
		for i = 1, n do
			local a = i / n * math.pi * 2
			leave(st, root.Position + V(math.cos(a), 0, math.sin(a)) * 7, { amount = 0 })
		end
	end
	function K.hud(st: any): any
		local now = os.clock()
		local n = #st.blades
		return { n = n, max = most(st), hot = n >= most(st), word = if now < st.emptyUntil then "EMPTY HANDS" elseif now < st.guardUntil and n > 0 then "GUARDED" elseif n >= most(st) then "CALL THEM HOME" else nil }
	end
	function K.clear(st: any)
		local ids = {}
		for _, b in st.blades do
			table.insert(ids, b.id)
		end
		st.blades = {}
		if #ids > 0 then
			T.say(st, "gone", { ids = ids })
		end
	end

	-- ══ the moves ══
	function K.moves.cuts(c: any, ab: any, st: any)
		local pos, look = c.root.Position, c.look
		local side = V(-look.Z, 0, look.X)
		for i = 1, 3 do
			c.after((i - 1) * 0.12, function()
				local at = c.root.Position
				for _, m in H.monstersIn(at, ab.range) do
					local mp = H.monsterPos(m)
					if mp and ((mp - at).Magnitude < 4 or look:Dot(flat(mp - at)) > ab.arc) then
						c.hit(m, 0.2, at, i < 3)
					end
				end
				c.say("cut", { at = at, dir = look, k = i, radius = ab.range })
			end)
		end
		c.after(0.3, function()
			for _, s in { -1, 1 } do
				leave(st, pos + look * (ab.range + 2) + side * s * 3, { c = c, share = 0.2 })
			end
		end)
	end
	function K.moves.steps(c: any, ab: any, st: any)
		local left = ab.presses
		local function hop(aim: any)
			left -= 1
			local pos = c.root.Position
			local look = c.look
			if type(aim) == "table" then
				local p = H.aimPoint(aim, pos, look, ab.range)
				local off = V(p.X - pos.X, 0, p.Z - pos.Z)
				if off.Magnitude > 1.5 then
					look = off.Unit
				end
			end
			local want = H.aimPoint(aim, pos, look, ab.range)
			local best, bd = nil, math.huge
			for _, b in st.blades do
				local off = V(b.pos.X - pos.X, 0, b.pos.Z - pos.Z)
				local d = (V(b.pos.X - want.X, 0, b.pos.Z - want.Z)).Magnitude
				if off.Magnitude > 3 and off.Magnitude <= ab.range * 1.4 and look:Dot(off.Unit) > 0 and d < bd then
					best, bd = b, d
				end
			end
			local far = 20
			if not best then
				-- (no blade that way: a few steps past the last foe in it, not a street past the fight)
				local last = nil
				for _, m in H.along(pos, look, far, 6) do
					local mp = H.monsterPos(m)
					last = math.max(last or 0, if mp then (mp - pos):Dot(look) else 0)
				end
				far = math.min(far, (last or far) + T.PAST)
			end
			local dest = if best then best.pos else pos + look * far
			local off = V(dest.X - pos.X, 0, dest.Z - pos.Z)
			local dir = if off.Magnitude > 0.5 then off.Unit else look
			local len = H.clearDistance(pos, dir, off.Magnitude)
			dest = pos + dir * len
			c.ch:PivotTo(CFrame.lookAt(dest, dest + dir))
			local w = H.walking[c.player]
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 0.25)
			end
			for _, m in H.along(pos, dir, len + 3, ab.width) do
				c.hit(m, 0.8 / ab.presses, pos, true)
			end
			if best then
				-- (taken back: it cuts once more round where you land)
				table.remove(st.blades, table.find(st.blades, best) :: number)
				T.say(st, "taken", { ids = { best.id }, to = T.v3t(dest) })
				for _, m in H.monstersIn(dest, 8) do
					cut(st, best, m)
				end
			else
				leave(st, pos, { c = c, share = 0.1 })
			end
			c.say("step", { at = pos, to = dest, dir = dir, k = ab.presses - left })
			if left > 0 then
				c.again(ab.window, "NEXT BLADE", hop)
			end
		end
		hop(c.aim)
	end
	function K.moves.prison(c: any, ab: any, st: any)
		local m = H.nearestAhead(c.root.Position, c.look, ab.range, 0.3)
		local at = c.smartAim(ab.range, ab.radius)
		local mp = m and H.monsterPos(m)
		if mp and (V(mp.X - at.X, 0, mp.Z - at.Z)).Magnitude < 6 then
			at = mp
		end
		c.say("mark", { at = at, radius = ab.radius, time = 0.4 })
		c.after(0.4, function()
			for _, x in H.monstersIn(at, ab.radius) do
				c.hit(x, 0.5, at)
			end
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				leave(st, at + V(math.cos(a), 0, math.sin(a)) * ab.radius, { c = c, share = 0.1 })
			end
			c.say("shut", { at = at, radius = ab.radius })
		end)
	end
	function K.moves.bow(c: any, ab: any, st: any)
		local side = V(-c.look.Z, 0, c.look.X)
		st.emptyUntil = math.min(st.emptyUntil, os.clock())
		for _, s in { -1, 1 } do
			leave(st, c.root.Position + side * s * 4, { c = c, share = 0.5 })
		end
		st.guardUntil = os.clock() + ab.duration
		c.say("bow", { at = c.root.Position, left = ab.duration })
	end
	function K.moves.line(c: any, ab: any, st: any)
		local pos, look = c.root.Position, c.look
		c.all(H.along(pos, look, ab.range, ab.width), 0.6, pos)
		c.say("line", { at = pos, to = pos + look * ab.range, dir = look })
		if #st.blades < 2 then
			return
		end
		c.after(0.22, function()
			local seen: { [any]: boolean } = {}
			local path = {}
			for i, b in st.blades do
				table.insert(path, T.v3t(b.pos))
				local nextB = st.blades[i + 1]
				if nextB then
					local off = V(nextB.pos.X - b.pos.X, 0, nextB.pos.Z - b.pos.Z)
					for _, m in H.along(b.pos, if off.Magnitude > 0.5 then off.Unit else look, off.Magnitude, ab.width) do
						if not seen[m] then
							seen[m] = true
							c.hit(m, 0.4, b.pos, true)
						end
					end
				end
			end
			c.say("lattice", { at = pos, path = path })
		end)
	end
	-- (0.25 for each of three falls when seven or more were standing; 0.15 with none; the last
	-- quarter is their coming home)
	function K.crown.verdict(c: any, ab: any, st: any)
		local at = c.root.Position
		local had = math.min(7, #st.blades)
		local ids = {}
		for _, b in st.blades do
			table.insert(ids, b.id)
		end
		st.blades = {}
		T.say(st, "rise", { ids = ids })
		st.emptyUntil = os.clock() + ab.delay + 1.4 + 6
		c.say("rise", { at = at, radius = ab.radius, time = ab.delay, had = had })
		for k = 1, 3 do
			c.after(ab.delay + (k - 1) * 0.3, function()
				c.all(H.monstersIn(at, ab.radius), 0.15 + had * 0.1 / 7, at, k > 1)
				c.say("fall", { at = at, radius = ab.radius, k = k, had = had })
			end)
		end
		c.after(ab.delay + 1.2, function()
			c.all(H.monstersIn(at, ab.radius), 0.25, at, true)
			c.say("home", { at = at, to = c.root.Position, radius = ab.radius, had = had })
		end)
	end
	-- (only in the form: Hunter/Forms) every blade standing is one sword, and ten new ones stand along its cut
	function K.awake(c: any, ab: any, st: any)
		local pos, dir = c.root.Position, T.toward(c, ab.range)
		local ids = {}
		for _, b in st.blades do
			table.insert(ids, b.id)
		end
		local had = math.min(10, #ids)
		st.blades = {}
		st.emptyUntil = 0
		T.say(st, "rise", { ids = ids })
		T.safe(c, ab.delay + 0.2)
		c.say("one", { at = pos, to = pos + dir * ab.range, dir = dir, time = ab.delay, had = had, radius = ab.width })
		c.after(ab.delay, function()
			c.all(H.along(pos, dir, ab.range, ab.width), 0.6 + 0.4 * had / 10, pos)
			c.say("fall", { at = pos, to = pos + dir * ab.range, dir = dir, had = had, radius = ab.width })
			local side = V(-dir.Z, 0, dir.X)
			for i = 1, 10 do
				leave(st, pos + dir * (ab.range * (i - 0.3) / 10) + side * (if i % 2 == 0 then 3 else -3), { c = c, share = 0.05 })
			end
		end)
	end
	return K
end
