--[[
	WALKING FIRES (Hunter/ReignsMore: emberwright). A fire is a place, a size and what it has left to
	burn. It walks to the nearest foe, and two that meet are one, as big as both. Their owner burns in
	them like anybody (never the last of their Health).
]]
return function(T: any): any
	local H, P = T.H, T.P
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local LIFE, TICKS, PACE, SEES = 9, 14, 6, 45
	local BIGGEST = 4
	local FROM_STRING = 0.85
	local FLOOR = 0.12
	local REACH = { 4, 5.5, 7, 9 }

	local function nearest(at: Vector3, range: number): any
		local best, bd = nil, range
		for _, m in H.monstersIn(at, range) do
			local mp = H.monsterPos(m)
			local d = mp and V(mp.X - at.X, 0, mp.Z - at.Z).Magnitude or range
			if d < bd then
				best, bd = m, d
			end
		end
		return best
	end
	function K.new(st: any)
		st.fires, st.tickT, st.heartUntil, st.rush = {}, 0, 0, nil
	end
	local function lay(st: any, at: Vector3, o: any): any
		local _, _, root = T.body(st)
		if not root then
			return nil
		end
		if #st.fires >= st.rule.max[st.tier] then
			-- (one too many: it goes into the nearest)
			local best, bd = nil, math.huge
			for _, f in st.fires do
				local d = (f.pos - at).Magnitude
				if d < bd then
					best, bd = f, d
				end
			end
			best.size = math.min(BIGGEST, best.size + 1)
			best.fuel += o.fuel
			best.untilT = os.clock() + LIFE
			T.say(st, "grow", { n = best.id, size = best.size })
			return best
		end
		local f = { id = T.id(), pos = V(at.X, root.Position.Y, at.Z), size = o.size or 1, fuel = o.fuel, untilT = os.clock() + LIFE }
		table.insert(st.fires, f)
		T.say(st, "fire", { n = f.id, at = T.v3t(f.pos), size = f.size, left = LIFE + 10, floor = T.floorAt(st) })
		return f
	end
	local function drop(st: any, f: any)
		local i = table.find(st.fires, f)
		if i then
			table.remove(st.fires, i)
		end
	end
	local function singe(st: any, share: number)
		local _, h = T.body(st)
		if h then
			local took = math.min(h.MaxHealth * share, math.max(0, h.Health - h.MaxHealth * FLOOR))
			h.Health -= took
			st.burnt = os.clock()
		end
	end
	-- a fire spent all at once where it stands, or on one foe
	local function burst(st: any, f: any, at: Vector3)
		drop(st, f)
		for _, m in H.monstersIn(at, REACH[f.size] + 2) do
			T.hurt(st, m, f.fuel)
		end
	end

	function K.ender(st: any, m: any, amount: number, how: string)
		local mp = H.monsterPos(m)
		if not mp then
			return
		end
		if how ~= "heavy" then
			lay(st, mp, { fuel = amount * FROM_STRING })
			return
		end
		local ids, list = {}, {}
		for _, f in st.fires do
			if (f.pos - mp).Magnitude < 80 then
				table.insert(ids, f.id)
				table.insert(list, f)
			end
		end
		if #list > 0 then
			T.say(st, "called", { ids = ids, to = T.v3t(mp) })
			T.later(st, 0.22, function()
				for _, f in list do
					burst(st, f, H.monsterPos(m) or mp)
				end
			end)
		end
	end
	function K.blow(st: any, m: any)
		if st.tier >= 2 and m.hum.Health <= 0 and not m.reignBurnt then
			local mp = H.monsterPos(m)
			for _, f in st.fires do
				if mp and (f.pos - mp).Magnitude < REACH[f.size] + 3 then
					m.reignBurnt = true
					lay(st, mp, { fuel = f.fuel * 0.6 })
					return
				end
			end
		end
	end
	function K.struck(_st: any, _m: any, amount: number): number
		return amount
	end
	function K.step(st: any, now: number)
		local _, _, root = T.body(st)
		if not root or now < st.tickT then
			return
		end
		st.tickT = now + 0.5
		local gone, moved = {}, {}
		-- they walk
		for _, f in st.fires do
			local to = nil
			local pace = PACE
			if st.rush and now < st.rush.untilT and st.rush.m.hum.Health > 0 then
				to, pace = H.monsterPos(st.rush.m), PACE * 5
			else
				local m = nearest(f.pos, SEES)
				to = m and H.monsterPos(m)
			end
			if to then
				local d = V(to.X - f.pos.X, 0, to.Z - f.pos.Z)
				if d.Magnitude > 1.5 then
					f.pos += d.Unit * math.min(d.Magnitude, pace * 0.5)
					table.insert(moved, { f.id, math.floor(f.pos.X * 10) / 10, math.floor(f.pos.Z * 10) / 10 })
				end
			end
		end
		-- they meet
		for i = #st.fires, 2, -1 do
			local a = st.fires[i]
			for j = i - 1, 1, -1 do
				local b = st.fires[j]
				if (a.pos - b.pos).Magnitude < 4 and b.size < BIGGEST then
					b.size = math.min(BIGGEST, b.size + a.size)
					b.fuel += a.fuel
					b.untilT = now + LIFE
					table.remove(st.fires, i)
					table.insert(gone, a.id)
					T.say(st, "grow", { n = b.id, size = b.size })
					break
				end
			end
		end
		-- they burn
		for i = #st.fires, 1, -1 do
			local f = st.fires[i]
			local bite = f.fuel / math.max(1, (f.untilT - now) / 0.5)
			local fed = false
			for _, m in H.monstersIn(f.pos, REACH[f.size]) do
				T.hurt(st, m, bite)
				K.blow(st, m)
				fed = true
			end
			if fed then
				f.fuel -= bite
			end
			if now > st.heartUntil and V(root.Position.X - f.pos.X, 0, root.Position.Z - f.pos.Z).Magnitude < REACH[f.size] * 0.7 then
				singe(st, 0.018 + 0.007 * f.size)
			end
			if now >= f.untilT or f.fuel <= 0 then
				table.remove(st.fires, i)
				table.insert(gone, f.id)
			end
		end
		if #moved > 0 then
			T.say(st, "walk", { to = moved })
		end
		if #gone > 0 then
			T.say(st, "out", { ids = gone })
		end
	end
	function K.form(st: any, on: boolean)
		-- (while it lasts your own fires know you)
		st.heartUntil = if on then os.clock() + 60 else 0
	end
	function K.hud(st: any): any
		local now = os.clock()
		local big = 0
		for _, f in st.fires do
			big = math.max(big, f.size)
		end
		return { n = #st.fires, max = st.rule.max[st.tier], hot = big >= 3, word = if st.burnt and now - st.burnt < 0.8 then "YOU'RE BURNING" elseif big >= 3 then "CALL THEM" else nil }
	end
	function K.clear(st: any)
		local ids = {}
		for _, f in st.fires do
			table.insert(ids, f.id)
		end
		st.fires = {}
		if #ids > 0 then
			T.say(st, "out", { ids = ids })
		end
	end

	-- ══ the moves ══
	function K.moves.needle(c: any, ab: any, st: any)
		local pos, look = c.root.Position, c.look
		local m = T.pick(c, ab.range)
		local mp = m and H.monsterPos(m)
		if mp then
			look = H.flat(mp - pos)
		end
		c.all(H.along(pos, look, ab.range, ab.width), 0.5, pos)
		local stop = mp or pos + look * H.clearDistance(pos, look, ab.range)
		c.say("needle", { at = pos, to = pos + look * ab.range, dir = look })
		lay(st, stop, { fuel = c.dmg * 0.7 })
	end
	function K.moves.wings(c: any, ab: any, st: any)
		local here = c.root.Position
		local ids, fuel, size = {}, 0, 0
		for _, f in table.clone(st.fires) do
			if (f.pos - here).Magnitude < 18 then
				fuel += f.fuel
				size += f.size
				table.insert(ids, f.id)
				drop(st, f)
			end
		end
		if #ids > 0 then
			T.say(st, "out", { ids = ids })
		end
		local pos, dest, dir = T.dash(c, ab.range, 0.5, true)
		c.say("wings", { at = pos, to = dest, dir = dir, radius = ab.radius, size = size })
		c.after(0.15, function()
			c.all(H.monstersIn(dest, ab.radius), 0.55, dest)
			lay(st, dest + dir * 7, { fuel = c.dmg * 0.55 + fuel, size = math.clamp(size + 1, 1, BIGGEST) })
		end)
	end
	function K.moves.embers(c: any, ab: any, st: any)
		local at = c.smartAim(ab.range, ab.radius)
		c.say("mark", { at = at, radius = ab.radius, time = 0.5 })
		for i = 1, ab.count do
			c.after(0.35 + i * 0.18, function()
				local a = i / ab.count * math.pi * 2
				local p = at + V(math.cos(a), 0, math.sin(a)) * math.min(ab.radius * 0.55, 13)
				c.say("ember", { at = p, k = i })
				c.all(H.monstersIn(p, 6), 0.17, p, true)
				lay(st, p, { fuel = c.dmg * 0.34 })
			end)
		end
	end
	function K.moves.cage(c: any, ab: any, st: any)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		c.say("cage", { at = at, radius = ab.radius, left = ab.duration * 0.6 })
		c.all(H.monstersIn(at, ab.radius), 0.35, at)
		lay(st, at, { fuel = c.dmg * 0.75 })
		if m then
			st.rush = { m = m, untilT = os.clock() + ab.duration }
		end
	end
	function K.moves.heart(c: any, ab: any, st: any)
		local here = c.root.Position
		local ids, size = {}, 0
		for _, f in table.clone(st.fires) do
			if (f.pos - here).Magnitude < ab.radius then
				size += f.size
				table.insert(ids, f.id)
				drop(st, f)
			end
		end
		T.say(st, "called", { ids = ids, to = T.v3t(here) })
		st.heartUntil = math.max(st.heartUntil, os.clock() + ab.duration)
		c.mend(math.min(0.16, 0.03 * size))
		c.say("swallow", { at = here, left = ab.duration, size = size })
		local out = false
		local function breathe()
			if out then
				return false
			end
			out = true
			c.stopWaiting()
			local pos, look = c.root.Position, P.facing(c)
			local share = 0.55 + 0.45 * math.min(1, size / 4)
			c.all(T.ahead(pos, look, ab.range, 0.45), share, pos)
			c.say("breath", { at = pos, dir = look, radius = ab.range, size = size })
			return false
		end
		c.again(ab.duration, "BREATHE", breathe)
	end
	function K.crown.furnace(c: any, ab: any, st: any)
		local at = c.root.Position + c.look * 24
		local ids, size = {}, 0
		for _, f in table.clone(st.fires) do
			size += f.size
			table.insert(ids, f.id)
			drop(st, f)
		end
		T.say(st, "called", { ids = ids, to = T.v3t(at) })
		c.say("open", { at = at, radius = ab.radius, left = ab.duration, size = size })
		local t0 = os.clock()
		local ticks = ab.duration / 0.5
		c.run(ab.duration, 0.5, function()
			local k = math.clamp((os.clock() - t0) / ab.duration, 0, 1)
			local r = 14 + (ab.radius - 14) * k
			for _, m in H.monstersIn(at, r) do
				c.hit(m, 0.55 / ticks, at, true)
			end
			local _, _, root = T.body(st)
			if root and os.clock() > st.heartUntil and (root.Position - at).Magnitude < math.min(r, 22) then
				singe(st, 0.02)
			end
			return true
		end, function()
			c.all(H.monstersIn(at, ab.radius), 0.4 + 0.1 * math.min(1, size / 8), at)
			c.say("burst", { at = at, radius = ab.radius })
		end)
	end
	-- (only in the form: Hunter/Forms) a small sun over your head, till you throw it
	function K.awake(c: any, ab: any, st: any)
		local ticks = math.max(1, math.floor(ab.duration / ab.tick + 0.5))
		local k, over = 0, false
		local run: any = nil
		c.msg.steer = ab.duration
		c.say("sunup", { at = c.root.Position, radius = ab.radius, time = ab.duration })
		local function throw(aim: any)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local pos = c.root.Position
			local m = aim and P.picked(c, aim, ab.range)
			local at = if aim then (m and H.monsterPos(m)) or H.aimPoint(aim, pos, P.facing(c), ab.range) else pos
			at = V(at.X, pos.Y, at.Z)
			local time = math.clamp((at - pos).Magnitude / 90, 0.12, 0.6)
			c.say("throw", { at = pos, to = at, time = time, radius = ab.radius * 1.3 })
			c.after(time, function()
				-- (what it hadn't burnt yet goes with it)
				c.all(H.monstersIn(at, ab.radius * 1.3), 0.5 + 0.35 * (1 - k / ticks), at)
				for i = 1, 3 do
					local a = i / 3 * math.pi * 2
					lay(st, at + V(math.cos(a), 0, math.sin(a)) * ab.radius * 0.7, { fuel = c.dmg * 0.02, size = 2 })
				end
			end)
			if run then
				run.stop()
			end
		end
		run = c.run(ab.duration, ab.tick, function()
			k += 1
			c.all(H.monstersIn(c.root.Position, ab.radius), 0.5 / ticks, c.root.Position, true)
			return not over
		end, function(ok: boolean)
			if ok and not over then
				H.as(c.player, throw, nil)
			end
		end)
		c.again(ab.duration, "THROW", throw)
	end
	return K
end
