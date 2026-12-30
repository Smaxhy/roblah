--[[
	PLAYS OF SHOT AND SPELL, ON THE SERVER: the second part (BitLeveling, ORIGINAL). Hunter/PlaysMagic2 says
	what each is. Installed by server/HunterLive/PlaysMagic with what that one made for all of them (M).

		prelude    your next skill is another: free, wider, or it goes off twice
		poles      two of them; what is between them comes together, burns, or is caught
		figure     stars set a press each; the shape they make burns
		halves     this time one half, next time the other; whoever has both bursts
		glide      off the floor, and down on them from there
		triad      three over your head, used one a press, each another
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, P, flat, turn = T.H, T.P, T.flat, T.turn
	local V = Vector3.new
	local level, friends, mend, cover, self, quiet, open, spots = M.level, M.friends, M.mend, M.cover, M.self, M.quiet, M.open, M.spots

	-- what stands between two points, `w` to each side
	local function between(a: Vector3, b: Vector3, w: number): { any }
		local off = V(b.X - a.X, 0, b.Z - a.Z)
		if off.Magnitude < 1 then
			return H.monstersIn(a, w + 2)
		end
		return H.along(a, off.Unit, off.Magnitude, w)
	end
	-- how far a point is from the line between two others
	local function off(p: Vector3, a: Vector3, b: Vector3): number
		local ab, ap = V(b.X - a.X, 0, b.Z - a.Z), V(p.X - a.X, 0, p.Z - a.Z)
		local k = math.clamp(ap:Dot(ab) / math.max(0.01, ab:Dot(ab)), 0, 1)
		return (ap - ab * k).Magnitude
	end
	local function aimed(c: any, aim: any, range: number): Vector3
		local pos = c.root.Position
		if aim == nil then
			local m = H.nearestAhead(pos, T.facing(c), range, 0.1)
			local mp = m and H.monsterPos(m)
			if mp then
				return mp
			end
		end
		return H.aimPoint(aim, pos, T.toward(c, aim), range)
	end
	M.between, M.off, M.aimed = between, off, aimed

	-- ══ prelude: your next skill is another ══════════════════════════════════
	local echoing: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	-- a skill they used, by itself once more from where they stand now, `k` as strong (was: its own cast)
	local function replay(c: any, was: any, k: number, aim: any?)
		local e = table.clone(was)
		e.encore = true
		e.msg = table.clone(was.msg)
		e.ab = table.clone(was.ab)
		e.dmg = was.dmg * k
		for _, key in { "heal" } do
			if type(e.ab[key]) == "number" then
				e.ab[key] *= k
			end
		end
		e.pos, e.look, e.link = c.root.Position, T.facing(c), nil
		if aim then
			e.aim = aim
		end
		echoing[c.player] = true
		local ok, err = pcall(P.run, e)
		echoing[c.player] = nil
		if not ok then
			error(err, 0)
		end
	end
	M.replay = replay
	-- the skill they have just used, once more, `k` as strong
	local function onceMore(c: any, slot: string, k: number, after: number)
		c.after(0.05, function()
			local l = T.last(c.player)
			if not l or l.slot ~= slot then
				return
			end
			c.after(after, function()
				replay(c, l.c, k)
			end)
		end)
	end
	M.onceMore = onceMore
	function R.prelude(c, ab, form)
		local pos, look = c.root.Position, c.look
		local gave = false
		if form == "twice" then
			c.say("wake", { at = pos, dir = look, left = ab.duration, radius = ab.radius })
			c.all(H.monstersIn(pos, ab.radius), 0.8, pos)
		else
			local way = -look
			if form == "wide" then
				-- (a roll goes where you were going; standing, to one side)
				local how, v = P.stepOf(c)
				way = if how == "still" then turn(look, if c.n % 2 == 0 then 1.4 else -1.4) else v
			end
			local dest = T.go(c, pos + way * ab.range, look)
			c.say("skip", { at = pos, to = dest, dir = look, left = ab.duration, radius = ab.radius })
			c.after(0.2, function()
				c.all(H.monstersIn(pos, ab.radius), 0.95, pos)
			end)
		end
		c.onCast(ab.duration, function(move: any, slot: string, x: any)
			if gave then
				return false
			elseif echoing[c.player] or slot == c.slot or (form == "twice" and slot == "E") then
				return true
			end
			gave = true
			if form == "free" then
				local mana = H.mana(c.player)
				local n = move.mana or 0
				if mana and n > 0 then
					mana.cur = math.min(mana.max, mana.cur + n)
					H.showMana(c.player)
				end
				x.dmg = (x.dmg or 1) * 1.1
			elseif form == "wide" then
				x.size = (x.size or 1) * 1.5
				x.dmg = (x.dmg or 1) * 1.1
			else
				onceMore(c, slot, if slot == "G" then 0.3 else 0.45, 0.5)
			end
			c.say("spend", { at = c.root.Position, dir = T.facing(c), radius = ab.radius })
			return false
		end)
		c.after(ab.duration, function()
			if not gave then
				gave = true
				c.say("gone", { at = pos })
			end
		end)
	end

	-- ══ poles: what is between them ══════════════════════════════════════════
	-- dragged to the middle: the more of them, the harder they knock together
	local function gather(c: any, ab: any, a: Vector3, b: Vector3, share: number, r: number)
		local mid = V((a.X + b.X) / 2, a.Y, (a.Z + b.Z) / 2)
		local list = between(a, b, r)
		local s = math.min(1.25, share + 0.14 * math.max(0, #list - 1))
		for i, m in list do
			if T.small(m) then
				T.put(m, mid + V(math.cos(i * 2.4), 0, math.sin(i * 2.4)) * (1 + m.def.size))
				H.slow(m, 0.4, 1.2)
				c.hit(m, s, mid)
			else
				-- (what can't be dragged is torn at from both sides)
				c.hit(m, math.max(s, 1), mid)
				open(m, 1.15, 4)
			end
		end
		c.say("snap", { at = a, to = b, targets = T.spotsOf(list), radius = r, k = #list })
	end
	function R.poles(c, ab, form)
		local pos, look = c.root.Position, c.look
		if form == "fold" then
			-- (past them, not up to them: what you step through is what folds)
			local to = c.smartAim(ab.range, 4)
			local d = level(to, pos)
			local dest = T.go(c, if d > 3 then pos + flat(to - pos) * math.min(ab.range, d + 6) else pos + look * P.through(pos, look, ab.range * 0.7, ab.width), look)
			c.say("fold", { at = pos, to = dest, dir = flat(dest - pos), radius = ab.width })
			c.after(0.22, function()
				gather(c, ab, pos, dest, 0.8, ab.width)
			end)
			return
		end
		local a = aimed(c, c.aim, ab.range)
		local b: Vector3? = nil
		local t0 = os.clock()
		c.say("pole", { at = a, k = 1, left = ab.duration, radius = ab.radius })
		c.again(ab.duration, "JOIN", function(aim)
			local p = aimed(c, aim, ab.range)
			local d = level(p, a)
			if d > ab.span then
				p = a + flat(p - a) * ab.span
			elseif d < 5 then
				p = a + turn(T.facing(c), 1.57) * 8 -- (on top of the first: a line has to have two ends)
			end
			b = p
			t0 = os.clock()
			c.say("pole", { at = p, to = a, k = 2, left = ab.stays or 0.6, radius = ab.width })
			if form == "iron" then
				c.after(0.25, function()
					gather(c, ab, a, p, 0.95, ab.width)
				end)
			end
			return false
		end)
		if form == "iron" then
			c.after(ab.duration, function()
				if not b then
					c.all(H.monstersIn(a, ab.radius), 0.62, a)
					c.say("snap", { at = a, to = a, radius = ab.radius, k = 0 })
				end
			end)
			return
		end
		-- a line that stays: it burns whoever is in it (alone, a pole reaches a little way round it)
		c.run(ab.duration + ab.stays, ab.tick, function()
			local over = os.clock() - t0
			local list
			if b then
				if over > ab.stays then
					return false
				end
				list = between(a, b, ab.width)
				c.all(list, 1.2 / (ab.stays / ab.tick), nil, true)
				if form == "silk" then
					for _, f in friends(c, V((a.X + b.X) / 2, a.Y, (a.Z + b.Z) / 2), level(a, b) / 2 + 3, true) do
						if f.p and off(f.root.Position, a, b) < ab.width + 2 then
							H.addBuff(f.p.player, { speed = 1.3 }, 1)
						end
					end
				end
			else
				if over > ab.duration then
					return false
				end
				local m = T.nearest(a, ab.radius)
				list = { m }
				if m then
					c.hit(m, 0.62 / (ab.duration / ab.tick), a, true)
				end
			end
			for _, m in list do
				H.slow(m, ab.slow, ab.tick + 0.15)
			end
			if #list > 0 then
				c.say("bite", { at = a, to = b, targets = T.spotsOf(list) })
			end
			return true
		end, function()
			c.say("gone", { at = a })
		end)
	end

	-- ══ figure: the shape you set ════════════════════════════════════════════
	local function inside(list: { Vector3 }, p: Vector3): boolean
		local yes = false
		local j = #list
		for i = 1, #list do
			local a, b = list[i], list[j]
			if (a.Z > p.Z) ~= (b.Z > p.Z) and p.X < (b.X - a.X) * (p.Z - a.Z) / (b.Z - a.Z) + a.X then
				yes = not yes
			end
			j = i
		end
		return yes
	end
	function R.figure(c, ab, form)
		local stars: { Vector3 } = {}
		local over = false
		local function add(aim: any)
			local at = aimed(c, aim, ab.range)
			-- (two in one place make no line: tapped on one spot, they go round it)
			local last = stars[#stars]
			if last and level(last, at) < 4 then
				at = last + turn(c.look, 0.8 + #stars * 1.57) * 8
			end
			table.insert(stars, at)
			c.say("star", { at = at, to = last, k = #stars, left = ab.duration + 0.6, radius = ab.radius })
		end
		-- who is on its lines, and who is in it
		local function caught(): ({ any }, { any })
			local mid, wide = Vector3.zero, 0
			for _, p in stars do
				mid += p / #stars
			end
			for _, p in stars do
				wide = math.max(wide, level(p, mid))
			end
			local on, within = {}, {}
			for _, m in H.monstersIn(mid, wide + ab.radius + 2) do
				local mp = H.monsterPos(m)
				if not mp then
					continue
				end
				local near = math.huge
				for i, p in stars do
					near = math.min(near, off(mp, p, stars[i % #stars + 1]))
				end
				if #stars > 2 and inside(stars, mp) then
					table.insert(within, m)
				elseif near < (if #stars == 1 then ab.radius else ab.width) + m.def.size then
					table.insert(on, m)
				end
			end
			return on, within
		end
		local function done()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local n = #stars
			local mid = Vector3.zero
			for _, p in stars do
				mid += p / n
			end
			if form == "lines" then
				c.say("burn", { at = mid, targets = spots(stars), radius = if n == 1 then ab.radius else ab.width, k = n })
				c.after(0.15, function()
					local on, within = caught()
					c.all(on, 0.62 + 0.09 * (n - 1), mid)
					c.all(within, 0.62, mid)
				end)
				if n > 2 then
					c.after(0.5, function()
						local _, within = caught()
						c.all(within, 0.62, mid)
						c.say("fill", { at = mid, targets = spots(stars), radius = ab.radius })
					end)
				end
				return
			end
			-- fall: it comes down on all of it, wave after wave
			local waves = 6
			c.say("burn", { at = mid, targets = spots(stars), radius = if n == 1 then ab.radius else ab.width, k = n, left = waves * 0.28 })
			for i = 1, waves do
				c.after(0.25 + i * 0.26, function()
					local on, within = caught()
					c.all(on, (0.62 + 0.09 * (n - 1)) / waves, mid, i > 1)
					c.all(within, 1.25 / waves, mid, i > 1)
				end)
			end
		end
		-- (the slot counts them out: STAR 1/4, STAR 2/4: more presses do something)
		local function word(k: number): string
			return string.format("%s %d/%d", if form == "lines" then "STAR" else "MARK", k, ab.count)
		end
		add(c.aim)
		c.again(ab.duration, word(1), function(aim)
			add(aim)
			if #stars >= ab.count then
				done()
				return false
			end
			c.show({ word = word(#stars), pips = #stars, of = ab.count })
			return true
		end)
		c.show({ word = word(1), pips = 1, of = ab.count })
		c.after(ab.duration, done)
	end

	-- ══ halves: this time one, next time the other ═══════════════════════════
	local turns: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
	local KEEPS = 12 -- (a half waits this long for the other)
	local function mine(c: any, ab: any): any
		local t = turns[c.player] or {}
		turns[c.player] = t
		local s = t[ab.id]
		if not s or os.clock() - s.t > KEEPS then
			s = { k = 2, t = 0, got = {} }
			t[ab.id] = s
		end
		return s
	end
	-- a foe takes this half. true: it has both now, and they are used up
	local function takes(s: any, m: any): boolean
		local g = s.got[m]
		if g and g.k ~= s.k and os.clock() - g.t < KEEPS then
			s.got[m] = nil
			return true
		end
		s.got[m] = { k = s.k, t = os.clock() }
		return false
	end
	function R.halves(c, ab, form)
		local pos, look = c.root.Position, c.look
		local s = mine(c, ab)
		s.k = 3 - s.k
		s.t = os.clock()
		if form == "seed" and s.k == 2 then
			-- (nothing planted that still stands: it plants again)
			local any = false
			for m in s.got do
				any = any or m.hum.Health > 0
			end
			if not any then
				s.k = 1
			end
		end
		local k = s.k
		local function land(list: { any }, share: number, from: Vector3)
			local burst = {}
			for _, m in list do
				c.hit(m, share, from)
				if takes(s, m) then
					table.insert(burst, m)
				end
			end
			if #burst > 0 then
				c.say("both", { at = from, targets = T.spotsOf(burst), radius = ab.splash })
				c.after(0.18, function()
					local done: { [any]: boolean } = {}
					for _, m in burst do
						done[m] = true
						c.hit(m, 0.62, from)
					end
					-- (and what stands by them has some of it)
					for _, m in burst do
						local mp = H.monsterPos(m)
						for _, o in if mp then H.monstersIn(mp, ab.splash) else {} do
							if not done[o] then
								done[o] = true
								c.hit(o, 0.25, mp, true)
							end
						end
					end
				end)
			end
		end
		if form == "sunmoon" then
			if k == 1 then
				local at = c.smartAim(ab.range, ab.radius)
				c.say("first", { at = at, dir = look, radius = ab.radius, left = KEEPS })
				c.after(0.3, function()
					land(H.monstersIn(at, ab.radius), 0.64, at)
				end)
			else
				c.say("second", { at = pos, to = pos + look * ab.range, dir = look, radius = ab.width, left = KEEPS })
				c.after(0.12, function()
					land(H.along(pos, look, ab.range, ab.width), 0.64, pos)
				end)
			end
		elseif form == "tide" then
			local r = ab.radius
			c.say(if k == 1 then "first" else "second", { at = pos, dir = look, radius = r, left = KEEPS })
			c.after(if k == 1 then 0.1 else 0.22, function()
				local here = c.root.Position
				local list = H.monstersIn(here, r)
				land(list, 0.64, here)
				for _, m in list do
					if k == 1 then
						H.push(m, here, { knock = 44 })
					else
						local mp = H.monsterPos(m)
						if mp then
							T.put(m, here + flat(mp - here) * (3.5 + m.def.size))
						end
						H.slow(m, 0.6, 1.5)
					end
				end
				-- (going out it carries you and yours along, coming in it washes you clean of some hurt)
				for _, f in friends(c, here, r, true) do
					if k == 1 and f.p then
						H.addBuff(f.p.player, { speed = 1.25 }, 3)
					elseif k == 2 and ab.heal then
						mend(c, f, ab.heal)
					end
				end
			end)
		else
			if k == 1 then
				local list = T.cone(pos, look, ab.range, 0.55)
				table.sort(list, function(x, y)
					return level(H.monsterPos(x) or pos, pos) < level(H.monsterPos(y) or pos, pos)
				end)
				while #list > ab.count do
					table.remove(list)
				end
				c.say("first", { at = pos, dir = look, targets = T.spotsOf(list), left = KEEPS, radius = 5 })
				c.after(0.25, function()
					land(list, 0.64, pos)
				end)
			else
				local list, at = {}, {}
				for m, g in s.got do
					local mp = m.hum.Health > 0 and H.monsterPos(m)
					if mp and level(mp, pos) < 90 then
						table.insert(list, m)
						table.insert(at, mp)
					end
				end
				c.say("second", { at = pos, dir = look, targets = spots(at), radius = ab.splash })
				land(list, 0.64, pos)
				if ab.heal then
					-- (each flower gives you a little of what it was)
					mend(c, self(c), ab.heal * math.min(1, 0.5 + 0.17 * #list))
				end
			end
		end
	end

	-- ══ glide: down on them from above ═══════════════════════════════════════
	function R.glide(c, ab, form)
		local pos, look = c.root.Position, c.look
		c.say("up", { at = pos, dir = look, left = ab.duration, radius = ab.radius })
		c.all(H.monstersIn(pos, ab.radius), if form == "kite" then 0.3 else 0.28, pos)
		local over = false
		if form == "kite" then
			local shots = ab.count
			local function shoot(at: Vector3, share: number)
				shots -= 1
				local from = c.root.Position
				c.say("shot", { at = from, to = at, dir = flat(at - from), radius = ab.splash, k = ab.count - shots })
				c.after(0.14, function()
					c.all(H.monstersIn(at, ab.splash), share, at)
				end)
			end
			c.again(ab.duration, "SHOOT", function(aim)
				shoot(aimed(c, aim, ab.range), 0.28)
				c.show({ pips = shots, of = ab.count })
				return shots > 0
			end)
			c.show({ pips = shots, of = ab.count })
			c.after(ab.duration, function()
				-- (what you never threw goes by itself, as you come down)
				local m = T.nearest(c.root.Position, ab.range)
				local mp = m and H.monsterPos(m)
				local n = shots
				if mp and n > 0 then
					c.say("shot", { at = c.root.Position, to = mp, dir = flat(mp - c.root.Position), radius = ab.splash, k = 3 })
					c.after(0.14, function()
						c.all(H.monstersIn(mp, ab.splash), 0.09 * n, mp)
					end)
				end
				c.say("gone", { at = c.root.Position })
			end)
			return
		end
		-- wings: whatever you fly over
		local ticks = ab.duration / ab.tick
		local function fold(share: number)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local here = c.root.Position
			c.all(H.monstersIn(here, ab.radius), share, here)
			c.say("fold", { at = here, radius = ab.radius })
		end
		c.again(ab.duration, "DIVE", function()
			H.tell(c.player, { fx = "playMove", kind = "dive", dir = T.v3t(T.facing(c)) })
			c.after(0.3, function()
				fold(0.42)
			end)
		end)
		c.run(ab.duration, ab.tick, function()
			if over then
				return false
			end
			local here = c.root.Position
			local list, healed = H.monstersIn(here, ab.radius), {}
			c.all(list, 0.42 / ticks, here, true)
			if ab.heal then
				for _, f in friends(c, here, ab.radius + 1, true) do
					mend(c, f, ab.heal * (if f.me then 0.6 else 1))
					if not f.me then
						table.insert(healed, T.v3t(f.root.Position))
					end
				end
			end
			c.say("feathers", { at = here, targets = T.spotsOf(list), healed = healed, radius = ab.radius })
			return true
		end, function(ok: boolean)
			if ok then
				fold(0.14)
			end
			c.say("gone", { at = c.root.Position })
		end)
	end

	-- ══ triad: three over your head ══════════════════════════════════════════
	local WORDS = { songs = { "MEND", "GUARD", "STRIKE" }, elements = { "FIRE", "FROST", "BOLT" } }
	function R.triad(c, ab, form)
		local order = WORDS[form] or WORDS.songs
		local used = 0
		local took: { [any]: number } = {}
		c.say("three", { at = c.root.Position, dir = c.look, left = ab.duration, radius = ab.radius })
		local function use(aim: any, k: number)
			used += 1
			local n = used
			local here = c.root.Position
			local look = T.toward(c, aim)
			if form == "songs" then
				local healed = {}
				for _, f in friends(c, here, ab.radius + 3, true) do
					table.insert(healed, T.v3t(f.root.Position))
					if n == 1 then
						mend(c, f, ab.heal * k)
					elseif n == 2 then
						cover(f, if k == 1 then 0.7 else 0.82, 4)
					elseif f.p then
						H.addBuff(f.p.player, { dmg = 1.12 }, 5)
					else
						H.buffNpc(f.n, { dmg = 1.12 }, 5)
					end
				end
				local list = if n == 3 then H.monstersIn(here, ab.radius) else {}
				c.all(list, 1.1 * k, here)
				c.say("use", { at = here, dir = look, k = n, healed = healed, targets = T.spotsOf(list), radius = ab.radius })
				return
			end
			local at = aimed(c, aim, ab.range)
			c.say("use", { at = here, to = at, dir = look, k = n, radius = ab.splash })
			c.after(0.18, function()
				local list
				if n == 3 then
					-- (it jumps: to three of them, the nearest first)
					list = {}
					local skip: { [any]: boolean } = {}
					local from = at
					for _ = 1, 3 do
						local m = T.nearest(from, 13, skip)
						local mp = m and H.monsterPos(m)
						if not mp then
							break
						end
						skip[m] = true
						table.insert(list, m)
						from = mp
					end
				else
					list = H.monstersIn(at, ab.splash)
				end
				local all = {}
				for _, m in list do
					took[m] = (took[m] or 0) + 1
					c.hit(m, 0.36 * k, at)
					if n == 2 then
						H.slow(m, 0.5, 2.5)
					end
					if took[m] == 3 and k == 1 then
						-- (all three of them on one)
						c.hit(m, 0.22, at)
						table.insert(all, m)
					end
				end
				if n == 3 then
					c.say("arc", { at = at, targets = T.spotsOf(list), k = #all })
				end
			end)
		end
		c.again(ab.duration, order[1], function(aim)
			use(aim, 1)
			if used < 3 then
				c.show({ word = order[used + 1], pips = 3 - used, of = 3 })
				return true
			end
			c.after(0.6, function()
				c.say("gone", { at = c.root.Position })
			end)
			return false
		end)
		c.show({ word = order[1], pips = 3, of = 3 })
		c.after(ab.duration, function()
			if used >= 3 then
				return
			end
			-- (what you kept too long goes by itself, and weaker)
			while used < 3 do
				use(nil, 0.58)
			end
			c.say("gone", { at = c.root.Position })
		end)
	end
end
