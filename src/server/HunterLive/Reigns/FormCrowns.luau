--[[
	TWELVE CROWNS' ULTIMATES THAT ONLY EXIST IN THE FORM (BitLeveling, ORIGINAL; Hunter/Forms says what
	they are; the other six are beside their Monarchs' own moves). Each puts awake(c, ab, st) on its
	Monarch's kind: a play like any other, every blow through c.hit, so through Hunter/Scaling.
	client/FormCrownFx draws each `say`.
		require(FormCrowns)(T, kinds, fn() -> server/HunterLive/Forms)
]]
return function(T: any, kinds: { [string]: any }, forms: () -> any)
	local H, P = T.H, T.P
	local V = Vector3.new
	local flat = H.flat

	-- where they aim right now, while a move goes on
	local function aimed(c: any, range: number): Vector3
		local F = forms()
		return if F and F.aimed then F.aimed(c, range) else c.root.Position + P.facing(c) * math.min(range, 24)
	end
	local function live(list: { any }): { any }
		local out = {}
		for _, m in list do
			if m.hum.Health > 0 then
				table.insert(out, m)
			end
		end
		return out
	end

	-- ── ANVIL: an anvil falls where you aim, and the hammer three times on it ──
	function kinds.anvil.awake(c: any, ab: any, st: any)
		local at = T.at(c, ab.range, ab.radius)
		local done, token = 0, 0
		c.say("anvil", { at = at, radius = ab.radius, time = ab.window * 3 })
		c.after(0.35, function()
			c.all(H.monstersIn(at, ab.radius * 0.7), 0.1, at)
			c.say("set", { at = at, radius = ab.radius * 0.7 })
		end)
		local blow: () -> ()
		blow = function()
			done += 1
			token += 1
			local k, mine = done, token
			st.heat = math.min(90, math.max(st.heat or 0, 50) + 10)
			c.say("raise", { at = at, k = k })
			c.after(0.3, function()
				for _, m in H.monstersIn(at, ab.radius * 1.3) do
					local mp = H.monsterPos(m)
					if T.small(m) and mp and V(mp.X - at.X, 0, mp.Z - at.Z).Magnitude > 6 then
						H.push(m, at, { pull = true })
					end
				end
				c.all(H.monstersIn(at, ab.radius * (0.8 + k * 0.2)), 0.12 + k * 0.09, at)
				c.say("strike", { at = at, radius = ab.radius * (0.8 + k * 0.2), k = k })
			end)
			if k < 3 then
				c.again(ab.window, "STRIKE", function()
					if token == mine then
						blow()
					end
				end)
				c.after(ab.window + 0.05, function()
					if token == mine and done < 3 then
						blow()
					end
				end)
			else
				c.stopWaiting()
			end
		end
		c.after(0.5, blow)
	end

	-- ── WILDS: five herds go by, one behind the other, wherever you point ──
	function kinds.wilds.awake(c: any, ab: any, st: any)
		st.fed = 100
		local n = math.floor(ab.duration / ab.tick + 0.5)
		local k = 0
		c.msg.steer = ab.duration
		local function herd()
			k += 1
			local pos = c.root.Position
			local dir = flat(aimed(c, ab.range) - pos)
			local from = pos - dir * 14
			c.say("herd", { at = from, to = pos + dir * ab.range, dir = dir, radius = ab.width, k = k, time = 0.7 })
			local list = H.along(from, dir, ab.range + 14, ab.width)
			for _, m in list do
				local mp = H.monsterPos(m)
				if mp then
					local far = V(mp.X - from.X, 0, mp.Z - from.Z).Magnitude
					c.after(0.7 * far / (ab.range + 14), function()
						c.hit(m, 1.05 / n, from, k > 1 and k < n)
						if T.small(m) and m.hum.Health > 0 then
							H.push(m, from, { knock = 26 })
						end
					end)
				end
			end
		end
		herd()
		c.run(ab.duration + 0.1, ab.tick, function()
			herd()
			return k < n
		end)
	end

	-- ── CODEX: seven stars, the lines between them, and then the page shuts ──
	function kinds.codex.awake(c: any, ab: any, _st: any)
		local at = T.at(c, ab.range, ab.radius)
		local n = ab.count
		local pts = {}
		for i = 1, n do
			-- (a star of seven points: each line crosses the middle)
			local a = (i - 1) * 3 / n * math.pi * 2
			pts[i] = at + V(math.cos(a), 0, math.sin(a)) * ab.radius
		end
		local cut: { [any]: number } = {}
		c.say("write", { at = at, radius = ab.radius, time = n * ab.tick + 0.5, k = n })
		local k = 0
		c.run(n * ab.tick + 0.3, ab.tick, function()
			k += 1
			local a, b = pts[k], pts[k % n + 1]
			local off = b - a
			-- (who stands where the lines cross is cut twice, not by all seven)
			for _, m in H.along(a, off.Unit, off.Magnitude, 7) do
				cut[m] = (cut[m] or 0) + 1
				if cut[m] <= 2 then
					c.hit(m, 0.12, at, k > 1)
				end
			end
			c.say("line", { at = a, to = b, k = k })
			return k < n
		end, function(ok: boolean)
			if ok then
				c.after(0.35, function()
					c.all(H.monstersIn(at, ab.radius), 0.95, at)
					c.say("shut", { at = at, radius = ab.radius })
				end)
			end
		end)
	end

	-- ── STORM: you are its eye. It takes the far ones first ──
	function kinds.storm.awake(c: any, ab: any, _st: any)
		local n = math.floor(ab.duration / ab.tick + 0.5)
		c.say("eye", { at = c.root.Position, radius = ab.radius, time = ab.duration })
		local k = 0
		c.run(ab.duration + 0.2, ab.tick, function()
			k += 1
			local pos = c.root.Position
			local list = live(H.monstersIn(pos, ab.radius))
			table.sort(list, function(a, b)
				local x, y = H.monsterPos(a), H.monsterPos(b)
				return x ~= nil and y ~= nil and (x - pos).Magnitude > (y - pos).Magnitude
			end)
			local m = list[(k - 1) % math.max(1, math.min(3, #list)) + 1]
			local mp = m and H.monsterPos(m)
			if mp then
				c.hit(m, 0.7 / n, pos, k > 1)
				local next = T.nearest(mp, 22, { [m] = true })
				local np = next and H.monsterPos(next)
				if next then
					c.hit(next, 0.5 / n, mp, true)
				end
				c.say("strike", { at = mp, to = np or nil, k = k })
			end
			return k < n
		end, function(ok: boolean)
			if ok then
				local pos = c.root.Position
				local list = H.monstersIn(pos, ab.radius)
				c.all(list, 0.35, pos)
				c.say("break", { at = pos, radius = ab.radius, spots = T.spots(list, 6) })
			end
		end)
	end

	-- ── VEIL: the lights go out. Every one you pass is already cut ──
	function kinds.veil.awake(c: any, ab: any, st: any)
		local marks: { [any]: number } = {}
		local over = false
		st.noise = 0
		T.safe(c, 1)
		c.say("dark", { at = c.root.Position, radius = ab.radius, time = ab.duration })
		local w = H.walking[c.player]
		if w then
			w.boost, w.boostEnd = math.max(1.4, if (w.boostEnd or 0) > os.clock() then w.boost or 1 else 1), os.clock() + ab.duration
		end
		local function mark(m: any, n: number)
			if m.hum.Health > 0 and (marks[m] or 0) < 5 then
				marks[m] = math.min(5, (marks[m] or 0) + n)
				local mp = H.monsterPos(m)
				if mp then
					c.say("mark", { at = mp, k = marks[m] })
				end
			end
		end
		c.onBlow(ab.duration, function(m: any)
			mark(m, 1)
			return not over
		end)
		local function cut()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local list = {}
			for m, n in marks do
				if m.hum.Health > 0 then
					table.insert(list, m)
					c.hit(m, 0.35 + 0.11 * n, c.root.Position)
				end
			end
			c.say("cutall", { at = c.root.Position, radius = ab.radius, spots = T.spots(list, 8), n = #list })
		end
		c.run(ab.duration, 0.25, function()
			-- (nobody finds you in it, and whoever you walk by carries your mark)
			T.safe(c, 0.3)
			for _, m in H.monstersIn(c.root.Position, 11) do
				if not marks[m] then
					mark(m, 2)
				end
			end
			return not over
		end, function()
			cut()
		end)
		c.again(ab.duration, "ALL AT ONCE", cut)
	end

	-- ── VENOMS: three cups poured into one. The longer they stand in it, the worse ──
	function kinds.venoms.awake(c: any, ab: any, _st: any)
		local at = T.at(c, ab.range, ab.radius)
		local n = math.floor(ab.duration / ab.tick + 0.5)
		local stood: { [any]: number } = {}
		c.say("pour", { at = at, radius = ab.radius, time = ab.duration })
		local k = 0
		-- (it all comes to 0.6 for one who never leaves)
		local whole = n * (n + 1) / 2
		c.run(ab.duration + 0.2, ab.tick, function()
			k += 1
			local r = ab.radius * (0.4 + 0.6 * k / n)
			for _, m in H.monstersIn(at, r) do
				stood[m] = (stood[m] or 0) + 1
				c.hit(m, 0.6 * stood[m] / whole, at, true)
				if T.small(m) then
					H.slow(m, 0.6, 1)
				end
			end
			if k % 2 == 0 then
				c.say("rise", { at = at, radius = r, k = k })
			end
			return k < n
		end, function(ok: boolean)
			if ok then
				for m, times in stood do
					local mp = H.monsterPos(m)
					if mp and m.hum.Health > 0 and (mp - at).Magnitude < ab.radius * 1.4 then
						c.hit(m, 0.15 + 0.3 * times / n, at)
					end
				end
				c.say("bloomout", { at = at, radius = ab.radius })
			end
		end)
	end

	-- ── BASTION: a city's gate stands in front of you. Then you push it ──
	function kinds.bastion.awake(c: any, ab: any, st: any)
		local pos = c.root.Position
		local dir = flat(T.at(c, ab.range, 4) - pos)
		local kept, full = 0, c.h.MaxHealth * 0.4
		local over = false
		c.say("gate", { at = pos + dir * 7, dir = dir, radius = ab.width, time = ab.duration })
		c.onStruck(ab.duration, function(m: any, amount: number): number
			if over then
				return amount
			end
			kept = math.min(full, kept + amount)
			st.owed = st.owed or 0
			c.say("held", { at = H.monsterPos(m) or pos, k = math.floor(kept / full * 5) })
			return amount * 0.15
		end)
		for _, p in H.playersIn(pos, ab.radius) do
			H.addGuard(p.player, 0.4, ab.duration)
		end
		local function go()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local from = c.root.Position + dir * 5
			local look = flat(aimed(c, ab.range) - c.root.Position)
			local back = kept / full
			local time = ab.range / 60
			c.say("push", { at = from, to = from + look * ab.range, dir = look, radius = ab.width, time = time, k = math.floor(1 + back * 4) })
			for _, m in H.along(from - look * 4, look, ab.range + 4, ab.width) do
				local mp = H.monsterPos(m)
				if mp then
					c.after(time * V(mp.X - from.X, 0, mp.Z - from.Z).Magnitude / ab.range, function()
						c.hit(m, 0.75 + 0.35 * back, from)
						if T.small(m) and m.hum.Health > 0 then
							H.push(m, from, { knock = 60 })
							H.stun(m, 1)
						end
					end)
				end
			end
			c.after(time, function()
				c.all(H.monstersIn(from + look * ab.range, ab.width * 1.4), 0.2, from)
				c.say("ram", { at = from + look * ab.range, dir = look, radius = ab.width * 1.4 })
			end)
		end
		c.again(ab.duration, "PUSH", go)
		c.after(ab.duration, go)
	end

	-- ── TIDE: the sea goes out, and then it comes back. Twice ──
	function kinds.tide.awake(c: any, ab: any, st: any)
		local pos = c.root.Position
		local dir = T.toward(c, ab.range)
		st.water = 100
		T.safe(c, 0.6)
		c.say("ebb", { at = pos, dir = dir, radius = ab.width, to = pos + dir * ab.range, time = ab.delay })
		c.run(ab.delay, 0.2, function()
			for _, m in H.along(pos, dir, ab.range, ab.width) do
				local mp = H.monsterPos(m)
				if T.small(m) and mp and (mp - pos).Magnitude > 12 then
					H.push(m, pos, { pull = true })
				end
			end
			return true
		end)
		local function wall(from: Vector3, way: Vector3, share: number, back: boolean?)
			local time = ab.range / 58
			c.say("wall", { at = from, to = from + way * ab.range, dir = way, radius = ab.width, time = time, k = if back then 2 else 1 })
			for _, m in H.along(from, way, ab.range, ab.width) do
				local mp = H.monsterPos(m)
				if mp then
					c.after(time * V(mp.X - from.X, 0, mp.Z - from.Z).Magnitude / ab.range, function()
						c.hit(m, share, from)
						if T.small(m) and m.hum.Health > 0 then
							H.push(m, from, { knock = 40 })
						end
					end)
				end
			end
			return time
		end
		c.after(ab.delay, function()
			local time = wall(pos - dir * 6, dir, 0.55)
			c.after(time + 0.45, function()
				wall(pos + dir * ab.range, -dir, 0.5, true)
			end)
		end)
	end

	-- ── HORIZON: five arrows from past the edge of sight, each where you say ──
	function kinds.horizon.awake(c: any, ab: any, st: any)
		local n = ab.presses
		local done, token = 0, 0
		st.aim = 100
		c.say("eyes", { at = c.root.Position, k = n, time = n * ab.window })
		local shot: (any) -> ()
		shot = function(aim: any)
			done += 1
			token += 1
			local k, mine = done, token
			local pos, look = c.root.Position, P.facing(c)
			local m = P.picked(c, aim, ab.range)
			local at = m and H.monsterPos(m) or (if aim then H.aimPoint(aim, pos, look, ab.range) else aimed(c, ab.range))
			c.say("call", { at = at, k = k, radius = ab.radius, time = 0.45 })
			c.after(0.45, function()
				-- (it follows the one you named)
				local now = m and m.hum.Health > 0 and H.monsterPos(m) or at
				c.all(H.monstersIn(now, ab.radius), if k == n then 0.32 else 0.18, now, k > 1 and k < n)
				c.say("land", { at = now, k = k, radius = ab.radius })
			end)
			if k < n then
				c.again(ab.window, tostring(n - k), function(aim2)
					if token == mine then
						shot(aim2)
					end
				end)
				c.after(ab.window + 0.05, function()
					if token == mine and done < n then
						shot(nil)
					end
				end)
			else
				c.stopWaiting()
			end
		end
		shot(c.aim)
	end

	-- ── HOST: all of them, from behind you, through them, and back ──
	function kinds.host.awake(c: any, ab: any, st: any)
		local pos = c.root.Position
		local dir = T.toward(c, ab.range)
		st.purse = math.max(st.purse or 0, c.dmg * 0.2)
		local function charge(from: Vector3, way: Vector3, share: number, k: number): number
			local far = ab.range + 12
			local time = far / 62
			c.say("ride", { at = from, to = from + way * far, dir = way, radius = ab.width, time = time, k = k })
			for _, m in H.along(from, way, far, ab.width) do
				local mp = H.monsterPos(m)
				if mp then
					local t = time * V(mp.X - from.X, 0, mp.Z - from.Z).Magnitude / far
					-- (two ranks: the second is right behind the first)
					for rank = 0, 1 do
						c.after(t + rank * 0.18, function()
							c.hit(m, share / 2, from, rank == 1)
						end)
					end
				end
			end
			return time
		end
		c.say("horn", { at = pos, dir = dir })
		c.after(0.35, function()
			local time = charge(pos - dir * 12, dir, 0.5, 1)
			c.after(time + 0.6, function()
				charge(pos + dir * (ab.range + 4), -dir, 0.55, 2)
			end)
		end)
	end

	-- ── BLOOM: a tree as tall as the towers. Its shade mends, its roots hold, its fruit falls ──
	function kinds.bloom.awake(c: any, ab: any, _st: any)
		local at = c.root.Position
		local n = math.floor(ab.duration / ab.tick + 0.5)
		c.say("tree", { at = at, radius = ab.radius, time = ab.duration })
		local k = 0
		c.run(ab.duration + 0.2, ab.tick, function()
			k += 1
			for _, p in H.playersIn(at, ab.radius) do
				H.healPlayer(p, 0.03)
			end
			for _, a in H.npcAlliesIn(at, ab.radius) do
				H.guardNpc(a, 0.6, ab.tick + 0.3)
			end
			local list = H.monstersIn(at, ab.radius)
			for _, m in list do
				c.hit(m, 0.55 / n, at, true)
				if T.small(m) then
					H.slow(m, 0.45, ab.tick + 0.3)
				end
			end
			if k % 2 == 1 then
				c.say("roots", { at = at, k = k, spots = T.spots(list, 4) })
			end
			return k < n
		end, function(ok: boolean)
			if ok then
				c.all(H.monstersIn(at, ab.radius), 0.5, at)
				for _, p in H.playersIn(at, ab.radius) do
					H.healPlayer(p, 0.12)
				end
				c.say("fruit", { at = at, radius = ab.radius })
			end
		end)
	end

	-- ── CHOIR: four beats, each wider. Press on the beat and it is sung by everyone ──
	function kinds.choir.awake(c: any, ab: any, st: any)
		local n, beat = ab.beats, ab.beat
		local t0 = os.clock()
		local sung: { [number]: boolean } = {}
		c.say("verse", { at = c.root.Position, radius = ab.radius, time = n * beat, k = n })
		local function listen()
			c.again(n * beat, "SING", function()
				-- (the nearest beat: a fifth of a second either way counts)
				local t = (os.clock() - t0) / beat
				local k = math.floor(t + 0.5)
				if k >= 1 and k <= n and math.abs(t - k) * beat < 0.22 then
					sung[k] = true
					st.voices = math.min(4, (st.voices or 0) + 1)
					c.say("sung", { at = c.root.Position, k = k })
				end
				return true
			end)
		end
		listen()
		for k = 1, n do
			c.after(k * beat + 0.14, function()
				local pos = c.root.Position
				local r = ab.radius * (0.4 + 0.6 * k / n)
				local all = sung[k]
				c.all(H.monstersIn(pos, r), (if all then 0.3 else 0.19) * (0.7 + 0.15 * k), pos, k < n and k > 1)
				if all then
					for _, p in H.playersIn(pos, r) do
						H.healPlayer(p, 0.04)
					end
				end
				c.say("beat", { at = pos, radius = r, k = k, n = if all then 1 else 0 })
				if k == n then
					c.stopWaiting()
				end
			end)
		end
	end
end
