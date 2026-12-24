--[[
	LIVING ROOTS (Hunter/Reign: lifebinder). A patch of roots hurts what stands in it and feeds its
	owner. Health past full becomes bark, a second bar that takes blows first. The crown's moves cost
	Health: never the last of it (FLOOR), and what can't be paid makes the move weaker, not deadlier.
]]
return function(T: any): any
	local H = T.H
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local TICK = 0.5
	local NEAR = 60 -- (how far from their roots they still drink)
	local MOST_DRUNK = 0.022 -- (of their Health, each half second, however many foes stand in them)
	local BIG = 3 -- (a boss or a rival feeds them like three)
	local FLOOR = 0.12
	local WILTED = 0.6
	local FROM_STRING = 0.5 -- (of the blow that planted it, over its whole life)

	function K.new(st: any)
		st.roots, st.bark, st.tickT = {}, 0, 0
	end
	local function mostBark(st: any, h: any): number
		return h.MaxHealth * st.rule.bark[st.tier]
	end
	-- Health back; what doesn't fit grows bark
	local function drink(st: any, h: any, amount: number)
		local room = h.MaxHealth - h.Health
		h.Health = math.min(h.MaxHealth, h.Health + amount)
		if amount > room then
			local most = mostBark(st, h)
			if st.bark < most then
				st.bark = math.min(most, st.bark + amount - math.max(0, room))
			end
		end
	end
	-- the blood a move costs. How strong the move is for what could be paid: 0.6 to 1
	local function pay(st: any, c: any, share: number): number
		if st.form then
			return 1 -- (in the form the roots pay)
		end
		local want = c.h.MaxHealth * share
		local took = math.clamp(c.h.Health - c.h.MaxHealth * FLOOR, 0, want)
		if took > 0 then
			c.h.Health -= took
		end
		T.say(st, "blood", { share = took / c.h.MaxHealth })
		return WILTED + (1 - WILTED) * (if want > 0 then took / want else 1)
	end
	-- o: { r, left, amount (each tick, each foe) | c + share (of the move, over its life), mends?, line? }
	local function plant(st: any, at: Vector3, o: any): any
		local _, h, root = T.body(st)
		if not root then
			return nil
		end
		while #st.roots >= st.rule.max[st.tier] do
			local old = table.remove(st.roots, 1)
			T.say(st, "gone", { ids = { old.id } })
		end
		local r: any = { id = T.id(), pos = V(at.X, root.Position.Y, at.Z), r = o.r, untilT = os.clock() + o.left, c = o.c, share = o.share, amount = o.amount, ticks = math.max(1, math.floor(o.left / TICK)), done = 0, mends = o.mends, to = o.to, follow = o.follow, onGone = o.onGone }
		table.insert(st.roots, r)
		T.say(st, "roots", { n = r.id, at = T.v3t(r.pos), to = r.to and T.v3t(r.to) or nil, radius = r.r, left = o.left, floor = T.floor(root, h), follow = o.follow })
		return r
	end
	local function inside(r: any): { any }
		if r.to then
			local off = V(r.to.X - r.pos.X, 0, r.to.Z - r.pos.Z)
			return H.along(r.pos, if off.Magnitude > 0.5 then off.Unit else V(0, 0, -1), off.Magnitude, r.r)
		end
		return H.monstersIn(r.pos, r.r)
	end
	local function bite(st: any, r: any, m: any, ticks: number)
		if r.c then
			if r.c.fine() then
				r.c.hit(m, r.share * ticks / r.ticks, r.pos, true)
			end
		elseif r.amount and r.amount > 0 then
			T.hurt(st, m, r.amount * ticks)
		end
	end

	function K.ender(st: any, m: any, amount: number, _how: string)
		local mp = H.monsterPos(m)
		if mp then
			plant(st, mp, { r = 7 + st.tier, left = 5, amount = amount * FROM_STRING / 10 })
		end
	end
	function K.struck(st: any, _m: any, amount: number): number
		if st.bark <= 0 then
			return amount
		end
		local took = math.min(st.bark, amount)
		st.bark -= took
		T.say(st, "barkHit", { gone = st.bark <= 0 })
		return amount - took
	end
	function K.step(st: any, now: number)
		local _, h, root = T.body(st)
		if not root or now < st.tickT then
			return
		end
		st.tickT = now + TICK
		local gone, held = {}, 0
		for i = #st.roots, 1, -1 do
			local r = st.roots[i]
			if r.follow then
				r.pos = root.Position
			end
			if now >= r.untilT or (r.c and not r.c.fine()) then
				table.remove(st.roots, i)
				table.insert(gone, r.id)
				if r.onGone and r.c.fine() then
					r.onGone()
				end
			else
				local near = (r.pos - root.Position).Magnitude < NEAR
				local ticks = if r.done < r.ticks then 1 else 0
				r.done += 1
				for _, m in inside(r) do
					if m.hum.Health > 0 then
						if near then
							held += if T.small(m) then 1 else BIG
						end
						bite(st, r, m, ticks)
						if m.hum.Health <= 0 and near then
							drink(st, h, h.MaxHealth * 0.03) -- (what dies in them feeds them once more)
						end
					end
				end
				if r.mends then
					for _, p in H.playersIn(r.pos, r.r) do
						if p.player ~= st.player then
							H.healPlayer(p, 0.012)
						end
					end
					for _, a in H.npcAlliesIn(r.pos, r.r) do
						H.healNpc(a, 0.012)
					end
				end
			end
		end
		if #gone > 0 then
			T.say(st, "gone", { ids = gone })
		end
		if held > 0 then
			drink(st, h, h.MaxHealth * math.min(MOST_DRUNK, held * st.rule.drink[st.tier]))
		elseif st.bark > 0 then
			st.bark = math.max(0, st.bark - h.MaxHealth * 0.004) -- (with nothing to drink it dries, slowly)
		end
		st.held = held
		st.barkMax = mostBark(st, h)
		st.low = h.Health < h.MaxHealth * (FLOOR + 0.1)
	end
	function K.form(st: any, on: boolean)
		local _, _, root = T.body(st)
		if on and root then
			-- (a patch that walks with them; and their moves cost no blood while it lasts)
			plant(st, root.Position, { r = 9 + st.tier, left = 30, amount = 0, mends = true, follow = true })
		elseif not on then
			for _, r in st.roots do
				if r.follow then
					r.untilT = 0
				end
			end
		end
	end
	function K.hud(st: any): any
		local most = st.barkMax or 0
		local pct = if most > 0 then math.floor(st.bark / most * 20 + 0.5) * 5 else 0
		return { n = pct, max = if most > 0 then 100 else 0, count = #st.roots, hot = (st.held or 0) > 0, word = if st.low and st.tier >= 3 then "TOO LITTLE BLOOD" elseif (st.held or 0) > 0 then "DRINKING" else nil }
	end
	function K.clear(st: any)
		local ids = {}
		for _, r in st.roots do
			table.insert(ids, r.id)
		end
		st.roots = {}
		if #ids > 0 then
			T.say(st, "gone", { ids = ids })
		end
	end

	-- ══ the moves ══
	local function dear(st: any, c: any, ab: any)
		c.dmg *= pay(st, c, ab.blood)
	end
	function K.moves.seed(c: any, ab: any, st: any)
		dear(st, c, ab)
		local pos = c.root.Position
		local m = H.nearestAhead(pos, c.look, ab.range, 0.3)
		local at = c.smartAim(ab.range, ab.radius)
		local mp = m and H.monsterPos(m)
		if mp and V(mp.X - at.X, 0, mp.Z - at.Z).Magnitude < 7 then
			at = mp
		end
		c.say("seed", { at = pos, to = at })
		c.after(0.18, function()
			c.all(H.monstersIn(at, ab.radius * 0.7), 0.35, at)
			plant(st, at, { r = ab.radius, left = ab.duration, c = c, share = 0.65 })
			c.say("sprout", { at = at, radius = ab.radius })
		end)
	end
	function K.moves.road(c: any, ab: any, st: any)
		dear(st, c, ab)
		local pos, look = c.root.Position, c.look
		local len = H.clearDistance(pos, look, ab.range)
		local dest = pos + look * len
		c.ch:PivotTo(CFrame.lookAt(dest, dest + look))
		local w = H.walking[c.player]
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 0.3)
		end
		c.all(H.along(pos, look, len, ab.width), 0.3, pos, true)
		plant(st, pos, { r = ab.width, left = ab.duration, c = c, share = 0.7, to = dest, mends = true })
		c.say("road", { at = pos, to = dest, dir = look })
	end
	function K.moves.grove(c: any, ab: any, st: any)
		dear(st, c, ab)
		local at = c.smartAim(ab.range, ab.radius)
		local r = plant(st, at, { r = ab.radius, left = ab.duration, c = c, share = 1, mends = true })
		c.say("grove", { at = at, radius = ab.radius })
		c.again(ab.duration, "REAP", function()
			local i = r and table.find(st.roots, r)
			if not i then
				return false
			end
			table.remove(st.roots, i)
			local ticks = math.max(0, r.ticks - r.done)
			local n = 0
			for _, m in inside(r) do
				bite(st, r, m, ticks * 0.8)
				n += if T.small(m) then 1 else BIG
			end
			T.say(st, "gone", { ids = { r.id } })
			c.say("reap", { at = at, radius = ab.radius })
			local _, h = T.body(st)
			if h and n > 0 then
				drink(st, h, h.MaxHealth * math.min(0.16, n * 0.03) * ticks / r.ticks)
			end
			return false
		end)
	end
	function K.moves.bound(c: any, ab: any, st: any)
		dear(st, c, ab)
		local at = c.smartAim(ab.range, ab.radius)
		local list = H.monstersIn(at, ab.radius)
		while #list > 4 do
			table.remove(list)
		end
		local pts = {}
		local tied: { [any]: number } = {}
		for _, m in list do
			local mp = H.monsterPos(m)
			if mp then
				table.insert(pts, T.v3t(mp))
			end
			tied[m] = 0
			c.hit(m, 0.4, at)
		end
		plant(st, at, { r = ab.radius, left = ab.duration, c = c, share = 0.3 })
		c.say("bound", { at = at, radius = ab.radius, targets = pts, left = ab.duration })
		if #list < 2 then
			-- (nobody to share it with: the last of it lands on the one that is there)
			c.after(ab.duration * 0.5, function()
				if list[1] then
					c.hit(list[1], 0.3, at, true)
				end
			end)
			return
		end
		-- (each of them feels a quarter of what the others take, up to the move's own last share)
		c.onBlow(ab.duration, function(m: any, amount: number)
			if tied[m] == nil then
				return true
			end
			for o, had in tied do
				local room = c.dmg * 0.3 - had
				if o ~= m and o.hum.Health > 0 and room > 0 then
					local felt = math.min(room, amount * 0.25)
					tied[o] = had + felt
					c.hit(o, felt / math.max(1, c.dmg), at, true)
				end
			end
			return true
		end)
	end
	function K.moves.bark(c: any, ab: any, st: any)
		local before = c.h.Health
		local strong = pay(st, c, ab.blood)
		local paid = math.max(before - c.h.Health, if st.form then c.h.MaxHealth * ab.blood else 0)
		local most = mostBark(st, c.h)
		st.bark = math.min(most, st.bark + paid * 2)
		st.barkMax = most
		c.say("bark", { at = c.root.Position, left = ab.duration })
		local burst = false
		local function pop()
			if burst then
				return false
			end
			burst = true
			c.stopWaiting()
			local at = c.root.Position
			c.all(H.monstersIn(at, ab.radius), strong, at)
			local back = math.min(0.25, st.bark / math.max(1, c.h.MaxHealth) * 0.8)
			st.bark = 0
			for _, p in H.playersIn(at, ab.radius * 1.6) do
				H.healPlayer(p, back)
			end
			for _, a in H.npcAlliesIn(at, ab.radius * 1.6) do
				H.healNpc(a, back)
			end
			c.say("burst", { at = at, radius = ab.radius })
			return false
		end
		c.again(ab.duration, "BURST", pop)
	end
	function K.crown.city(c: any, ab: any, st: any)
		dear(st, c, ab)
		local at = c.root.Position
		local pts = {}
		local list = H.monstersIn(at, ab.radius)
		for i, m in list do
			c.hit(m, 0.15, at)
			local mp = H.monsterPos(m)
			if mp and i <= 12 then
				table.insert(pts, T.v3t(mp))
			end
		end
		-- (one patch as wide as the district: it bites and drinks as every other does, and flowers when it goes)
		plant(st, at, { r = ab.radius, left = ab.duration, c = c, share = 0.45, mends = true, onGone = function()
			c.all(H.monstersIn(at, ab.radius), 0.4, at, true)
			c.say("flower", { at = at, radius = ab.radius })
		end })
		c.say("city", { at = at, radius = ab.radius, targets = pts, left = ab.duration })
	end
	return K
end
