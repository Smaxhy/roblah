--[[
	NEVER STILL (Hunter/ReignsMore: pathfinder). Wind, 0 to 100: running gathers it, standing drops it
	four times as fast, a blow that lands takes half.
]]
return function(T: any): any
	local H, P = T.H, T.P
	local V = Vector3.new
	local K: any = { moves = {}, crown = {} }
	local GAINS, DROPS, UP = 4, 14, 50

	function K.new(st: any)
		st.wind, st.keepUntil = 0, 0
	end
	local function take(st: any, n: number)
		if os.clock() >= st.keepUntil then
			st.wind = math.max(0, st.wind - n)
		end
	end
	local function cut(st: any, from: Vector3, dir: Vector3, len: number, worth: number)
		T.say(st, "blade", { at = T.v3t(from), to = T.v3t(from + dir * len) })
		for _, m in H.along(from, dir, len, 5) do
			T.hurt(st, m, worth)
		end
	end
	function K.ender(st: any, m: any, amount: number, _how: string)
		local _, _, root = T.body(st)
		local mp = H.monsterPos(m)
		st.unit = amount
		if not root or not mp or st.wind < UP then
			return
		end
		local dir = H.flat(if (mp - root.Position).Magnitude > 1 then mp - root.Position else root.CFrame.LookVector)
		cut(st, root.Position, dir, 38, amount * (0.25 + 0.35 * st.wind / 100))
		take(st, 25)
	end
	function K.dodge(st: any)
		local _, _, root = T.body(st)
		if st.tier < 2 or st.wind < UP or not root or not st.unit then
			return
		end
		local from = root.Position
		-- (where the dodge took them, a moment later)
		T.later(st, 0.25, function()
			local _, _, r = T.body(st)
			local off = r and V(r.Position.X - from.X, 0, r.Position.Z - from.Z)
			if off and off.Magnitude > 2 then
				cut(st, from, off.Unit, off.Magnitude + 3, st.unit * 0.45)
			end
		end)
	end
	function K.struck(st: any, _m: any, amount: number): number
		take(st, st.wind * 0.5)
		return amount
	end
	function K.step(st: any, now: number)
		local ch, _, root = T.body(st)
		if not root then
			return
		end
		local moved = st.was and V(root.Position.X - st.was.X, 0, root.Position.Z - st.was.Z).Magnitude or 0
		st.was = root.Position
		st.ran = moved
		if moved > 1.4 then
			st.wind = math.min(100, st.wind + GAINS)
		else
			take(st, DROPS)
		end
		if st.tier >= 3 and st.wind >= UP and now >= (st.fastT or 0) then
			st.fastT = now + 1
			H.addBuff(st.player, { speed = 1 + 0.2 * st.wind / 100 }, 1.3)
		end
		local how = if st.wind >= 100 then 2 elseif st.wind >= UP then 1 else 0
		if how ~= st.how and ch then
			st.how = how
			T.say(st, "wind", { how = how })
		end
	end
	function K.form(st: any, on: boolean)
		if on then
			st.wind = 100
			st.keepUntil = os.clock() + 8
		end
	end
	function K.hud(st: any): any
		return { n = math.floor(st.wind / 5 + 0.5) * 5, max = 100, hot = st.wind >= UP, word = if os.clock() < st.keepUntil then "TAILWIND" elseif st.wind >= 100 then "FULL SPEED" elseif st.wind < 20 then "RUN" else nil }
	end
	function K.clear(st: any)
		st.wind, st.keepUntil = 0, 0
		if st.how ~= 0 then
			st.how = 0
			T.say(st, "wind", { how = 0 })
		end
	end

	function K.moves.blade(c: any, ab: any, st: any)
		local pos, look = c.root.Position, T.toward(c, ab.range)
		local n = if st.wind >= 100 then 3 elseif st.wind >= UP then 2 else 1
		local seen: { [any]: boolean } = {}
		for i = 1, n do
			local a = (i - (n + 1) / 2) * 0.24
			local dir = V(look.X * math.cos(a) - look.Z * math.sin(a), 0, look.X * math.sin(a) + look.Z * math.cos(a))
			c.say("blade", { at = pos, to = pos + dir * ab.range, dir = dir, k = i })
			for _, m in H.along(pos, dir, ab.range, ab.width) do
				c.hit(m, if seen[m] then 0.16 else 0.8, pos, seen[m])
				seen[m] = true
			end
		end
	end
	function K.moves.walk(c: any, ab: any, st: any)
		local pos, dest = T.dash(c, ab.range, 0.4, true)
		c.say("walk", { at = pos, to = dest, radius = ab.radius })
		local list = H.monstersIn(dest, ab.radius)
		c.all(list, 0.95, dest)
		st.wind = 100
		st.was = dest
		st.keepUntil = math.max(st.keepUntil, os.clock() + 1.5)
	end
	function K.moves.spiral(c: any, ab: any, st: any)
		c.say("spiral", { at = c.root.Position, radius = ab.radius, left = ab.duration })
		c.all(H.monstersIn(c.root.Position, ab.radius), 0.35, nil, true)
		c.run(ab.duration, 0.5, function()
			if (st.ran or 0) > 1 or st.wind >= UP then
				c.all(H.monstersIn(c.root.Position, ab.radius), 0.075, c.root.Position, true)
			end
			return true
		end)
	end
	function K.moves.bonds(c: any, ab: any, st: any)
		local m = T.pick(c, ab.range)
		local at = m and H.monsterPos(m) or c.smartAim(ab.range, ab.radius)
		c.say("bonds", { at = at, radius = ab.radius, left = ab.duration })
		if not m then
			return
		end
		c.hit(m, 0.6, at)
		local last: number? = nil
		local gone, pulls = 0, 0
		c.run(ab.duration, 0.1, function()
			local mp = H.monsterPos(m)
			if m.hum.Health <= 0 or not mp then
				return false
			end
			local off = c.root.Position - mp
			local a = math.atan2(off.Z, off.X)
			if last then
				local d = (a - last + math.pi) % (math.pi * 2) - math.pi
				gone += math.abs(d)
			end
			last = a
			if gone >= math.pi / 2 and pulls < 6 then
				gone -= math.pi / 2
				pulls += 1
				c.hit(m, 0.12, nil, true)
				H.stun(m, 0.5)
				c.say("tight", { at = mp, k = pulls })
			end
			return true
		end)
		local _ = st
	end
	function K.moves.tailwind(c: any, ab: any, st: any)
		st.wind = 100
		st.keepUntil = os.clock() + ab.duration
		c.say("tailwind", { at = c.root.Position, radius = ab.radius, left = ab.duration })
		c.all(H.monstersIn(c.root.Position, 11), 0.55, c.root.Position)
		H.addBuff(c.player, { speed = 1.25 }, ab.duration)
		for _, p in H.playersIn(c.root.Position, ab.radius) do
			if p.player ~= c.player then
				H.addBuff(p.player, { speed = 1.2 }, ab.duration)
			end
		end
	end
	function K.crown.fall(c: any, ab: any, st: any)
		local at = c.root.Position
		local had = st.wind
		c.say("up", { at = at, radius = ab.radius, time = ab.delay })
		T.safe(c, ab.delay)
		c.after(ab.delay, function()
			c.all(H.monstersIn(at, ab.radius), 0.9 + 0.2 * had / 100, at)
			c.say("down", { at = at, radius = ab.radius })
			st.wind = 100
			st.keepUntil = os.clock() + 4
		end)
	end
	-- (only in the form: Hunter/Forms) up through the clouds, and down where you say
	function K.awake(c: any, ab: any, st: any)
		local pos = c.root.Position
		local at, over = T.at(c, ab.range, ab.radius), false
		T.safe(c, ab.duration + 0.4)
		c.msg.steer = ab.duration
		c.say("up", { at = pos, time = ab.duration, radius = ab.radius }) -- (client/FormFx lifts their own body)
		local run: any = nil
		local function down()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local here = c.root.Position
			local low = V(here.X, pos.Y, here.Z)
			local off = V(at.X - low.X, 0, at.Z - low.Z)
			local d = if off.Magnitude > 0.5 then H.clearDistance(low, off.Unit, off.Magnitude) else 0
			local dest = if d > 0 then low + off.Unit * d else low
			c.ch:PivotTo(CFrame.lookAt(dest, dest + P.facing(c)))
			T.safe(c, 0.5)
			c.all(H.monstersIn(dest, ab.radius), 0.72, dest)
			c.say("down", { at = V(dest.X, c.floorY, dest.Z), radius = ab.radius })
			for i = 1, 4 do
				c.after(i * 0.2, function()
					c.all(H.monstersIn(dest, ab.radius), 0.07, dest, true)
					c.say("storm", { at = dest, radius = ab.radius, k = i })
				end)
			end
			st.wind, st.keepUntil = 100, os.clock() + 6
			if run then
				run.stop()
			end
		end
		run = c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			local want = T.F.aimed(c, ab.range)
			at = at:Lerp(V(want.X, at.Y, want.Z), 0.35)
			c.say("ring", { at = V(at.X, c.floorY, at.Z), radius = ab.radius })
			return true
		end, function(ok: boolean)
			if ok and not over then
				H.as(c.player, down)
			end
		end)
		c.again(ab.duration, "DOWN", down)
	end
	return K
end
