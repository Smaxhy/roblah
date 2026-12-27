--[[
	PLAYS OF SONG, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysSongs says what each is. Installed by
	server/HunterLive/PlaysMagic4, with what that one and the others made for all of them (M).

		lull     sung to sleep: a blow on a sleeper lands harder and wakes only that one
		pace     (round) six notes, a second voice for each one pressed on the beat
		note     carry: from foe to foe, louder; glass: let go at the right pitch; answer: a line from each
		         foe to them; ride: three leaps, and every landing rings again
		street   (ring) a key where each step fell; every fourth rings them all
		peal     a bell that strikes three times: what they lost comes back
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, P, flat, small = T.H, T.P, T.flat, T.small
	local level, friends, mend, cover, self = M.level, M.friends, M.mend, M.cover, M.self
	local quiet, spots, aimNow, rootsOf, shove, neediest, aimed, raise = M.quiet, M.spots, M.aimNow, M.rootsOf, M.shove, M.neediest, M.aimed, M.raise

	-- how long a way is, on the floor
	local function V2(way: Vector3): number
		return math.sqrt(way.X * way.X + way.Z * way.Z)
	end
	-- which way they sing: where they aim now
	local function ahead(c: any, range: number): Vector3
		local off = aimNow(c, range) - c.root.Position
		return if V2(off) > 1 then flat(off) else flat(c.root.CFrame.LookVector)
	end
	local function alive(m: any): boolean
		return m.hum.Health > 0 and not m.removed
	end

	-- ══ lull: sung to sleep ══════════════════════════════════════════════════
	function R.lull(c, ab, form)
		c.msg.hold, c.msg.steer = ab.hold, ab.hold + 0.4
		local heard: { [any]: number } = {}
		local asleep: { [any]: any } = {}
		local over, serial = false, 0
		local AFTER = 3 -- how long they sleep on
		c.say("sing", { at = c.root.Position, dir = c.look, left = ab.hold + 0.3 })
		local function sleep(m: any)
			serial += 1
			asleep[m] = { k = serial, untilT = os.clock() + AFTER }
			c.say("sleep", { at = H.monsterPos(m) or c.root.Position, k = serial, left = ab.hold + AFTER })
		end
		local function wake(m: any, struck: boolean)
			local s = asleep[m]
			asleep[m] = nil
			heard[m] = -1.5 -- (not so soon again)
			quiet(c, c.hit, m, if struck then 0.5 else 0.28, c.root.Position)
			if small(m) then
				H.stun(m, 0.2)
			end
			c.say("wake", { at = H.monsterPos(m) or c.root.Position, k = s.k, of = if struck then 1 else 0 })
		end
		c.onBlow(ab.duration, function(m: any)
			if not c.mine and asleep[m] and alive(m) then
				wake(m, true)
			end
			return true
		end)
		-- (they sleep on after the song, and wake by themselves)
		c.run(ab.duration + 0.3, 0.1, function()
			local now, n = os.clock(), 0
			for m, s in asleep do
				n += 1
				if not alive(m) then
					asleep[m] = nil
				elseif now >= s.untilT then
					wake(m, false)
				elseif small(m) then
					H.stun(m, 0.35)
				else
					-- (a big one only nods: slow, and weak)
					H.slow(m, 0.35, 0.4)
					m.weakUntil, m.weakMult = now + 0.4, math.min(if (m.weakUntil or 0) > now then m.weakMult or 1 else 1, 0.65)
				end
			end
			return n > 0 or not over
		end, function()
			for m in asleep do
				if alive(m) then
					wake(m, false)
				end
			end
			c.say("gone", { at = c.root.Position })
		end)
		local function loose()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			c.say("last", { at = c.root.Position, dir = ahead(c, ab.range) })
		end
		P.hold(c, ab.hold, loose)
		c.run(ab.hold + 0.05, 0.25, function(_left: number, e: any)
			if over then
				return false
			end
			e.k = (e.k or 0) + 1
			local pos, look = c.root.Position, ahead(c, ab.range)
			local foes = T.cone(pos, look, ab.range, 0.5)
			for _, m in foes do
				local s = asleep[m]
				if s then
					s.untilT = os.clock() + AFTER -- (as long as it is sung to)
				else
					heard[m] = (heard[m] or 0) + 0.25
					H.slow(m, 0.5, 0.5)
					if heard[m] >= (if small(m) then 0.7 else 1.2) then
						sleep(m)
					end
				end
			end
			quiet(c, c.all, foes, 0.035, pos, true)
			local list = { self(c) }
			for _, f in friends(c, pos + look * ab.range * 0.5, ab.range * 0.6) do
				table.insert(list, f)
			end
			for _, f in list do
				mend(c, f, ab.heal * 0.1)
			end
			if e.k % 2 == 0 then
				c.say("hush", { at = pos, dir = look, targets = T.spotsOf(foes), healed = rootsOf(list) })
			end
			return true
		end, loose)
	end

	-- ══ pace, round: six notes and a second voice ════════════════════════════
	local breath = R.pace
	local TOCK, NOTES, FLY = 0.5, 6, 0.26
	function R.pace(c, ab, form)
		if form ~= "round" then
			breath(c, ab, form)
			return
		end
		c.msg.steer = TOCK * NOTES + 0.2
		local t0, k, good = os.clock(), 1, 0
		local answer: boolean?, over = nil, false -- (pressed for this note: on the beat, or not)
		c.say("count", { at = c.root.Position, time = TOCK, k = NOTES, left = TOCK * NOTES + 0.4 })
		local function note()
			local a, well_ = c.root.Position, answer == true
			local aim = aimNow(c, ab.range)
			local m = T.nearest(aim, 9) or H.nearestAhead(a, flat(aim - a + c.look * 0.01), ab.range, 0.5)
			local to = m and H.monsterPos(m) or aim
			c.say("note", { at = a, to = to, time = FLY, k = k, of = if well_ then 2 else 1 })
			c.after(FLY, function()
				c.all(H.monstersIn(to, ab.radius), if well_ then 0.21 else 0.105, a, true)
				if well_ then
					local f = neediest(c, c.root.Position, ab.range * 0.7)
					mend(c, f, ab.heal * 0.21)
					c.say("voice", { at = c.root.Position, healed = rootsOf({ f }) })
				end
			end)
			good += if well_ then 1 else 0
			c.show({ pips = good, of = NOTES })
			k, answer = k + 1, nil
			if k > NOTES then
				over = true
				c.stopWaiting()
			end
		end
		c.run(TOCK * NOTES + 0.4, 0.05, function()
			local off = os.clock() - (t0 + k * TOCK)
			if not over and (off >= 0.13 or (off >= 0 and answer ~= nil)) then
				note()
			end
			return not over
		end)
		c.again(TOCK * NOTES + 0.15, "NOW", function()
			local off = os.clock() - (t0 + k * TOCK)
			if answer == nil then
				answer = off >= -0.19
			end
			return not over
		end)
	end

	-- ══ note ═════════════════════════════════════════════════════════════════
	local MEET = 1 -- (glass) when the two rings meet
	function R.note(c, ab, form)
		if form == "carry" then
			-- from foe to foe, louder; with nobody else there it comes back over them and out again
			local hums: { [any]: boolean } = {}
			local n, over = 0, false
			local function follow(m: any?, from: Vector3)
				if over or n >= ab.count then
					return
				end
				n += 1
				local k = n
				local to = m and H.monsterPos(m) or c.root.Position
				local time = math.clamp(level(from, to) / 75, 0.12, 0.32)
				c.say("hop", { at = from, to = to, time = time, k = k, of = if m then 1 else 0 })
				c.after(time, function()
					if over then
						return
					end
					local p = m and H.monsterPos(m) or c.root.Position
					if m then
						if alive(m) then
							hums[m] = true
							c.hit(m, 0.17 + 0.05 * k, from)
							H.slow(m, 0.6, 1.5)
						end
						-- (the nearest who hasn't heard it yet; else somebody who has; else back to them)
						local best, bd = nil, math.huge
						for _, x in H.monstersIn(p, ab.radius) do
							local xp = H.monsterPos(x)
							local d = xp and x ~= m and level(xp, p) + (if hums[x] then 30 else 0)
							if d and d < bd then
								best, bd = x, d
							end
						end
						follow(best, p)
					else
						local list = friends(c, p, 9, true)
						for _, f in list do
							mend(c, f, ab.heal * 0.35)
						end
						c.say("over", { at = p, k = k, healed = rootsOf(list) })
						local x = T.nearest(p, ab.range)
						if x then
							follow(x, p)
						end
					end
				end)
			end
			follow(T.picked(c, c.aim, ab.range) or H.nearestAhead(c.root.Position, c.look, ab.range, 0.3), c.root.Position)
			local function ring(share: number, k: number)
				over = true
				local list = {}
				for m in hums do
					if alive(m) then
						table.insert(list, m)
						c.hit(m, share, c.root.Position)
						if small(m) and k == 2 then
							H.stun(m, 0.7)
						end
					end
				end
				c.say("ring", { at = c.root.Position, k = k, targets = T.spotsOf(list) })
			end
			c.run(ab.duration, 0.2, function()
				return not over
			end, function(ok: boolean)
				if ok and not over then
					c.stopWaiting()
					ring(0.12, 1)
				end
				c.say("gone", { at = c.root.Position })
			end)
			c.again(ab.duration - 0.1, "RING", function()
				if next(hums) == nil then
					return true -- (nobody has heard it yet)
				end
				ring(0.32, 2)
				return false
			end)
		elseif form == "glass" then
			c.msg.hold, c.msg.steer = ab.hold, ab.hold + 0.4
			local t0, over = os.clock(), false
			c.say("tone", { at = c.root.Position, dir = c.look, left = ab.hold, time = MEET })
			local function loose()
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local off = math.abs(os.clock() - t0 - MEET)
				local q = if off < 0.17 then 2 elseif off < 0.42 then 1 else 0
				local pos, look = c.root.Position, ahead(c, ab.range)
				local foes = T.cone(pos, look, ab.range, 0.45)
				c.all(foes, if q == 2 then 1.25 elseif q == 1 then 0.85 else 0.5, pos)
				for _, m in foes do
					if q >= 1 and small(m) then
						H.stun(m, ab.stun * q / 2)
					elseif q == 2 then
						M.open(m, 1.12, 3)
					end
				end
				c.say("shatter", { at = pos, dir = look, k = q, targets = T.spotsOf(foes) })
			end
			P.hold(c, ab.hold, loose)
			c.run(ab.hold + 0.05, 0.2, function()
				if over then
					return false
				end
				local pos, look = c.root.Position, ahead(c, ab.range)
				local foes = T.cone(pos, look, ab.range, 0.45)
				for _, m in foes do
					H.slow(m, 0.6, 0.4)
				end
				c.say("grow", { at = pos, dir = look, k = math.min(1, (os.clock() - t0) / MEET), targets = T.spotsOf(foes) })
				return true
			end, loose)
		elseif form == "answer" then
			local pos, look = c.root.Position, c.look
			local foes = H.along(pos, look, ab.range, ab.width)
			c.all(foes, 0.5, pos)
			for _, m in foes do
				H.slow(m, 0.55, 1.5)
			end
			c.say("call", { at = pos, dir = look, width = ab.width, to = pos + look * ab.range, targets = T.spotsOf(foes) })
			table.sort(foes, function(a, b)
				return level(H.monsterPos(a) or pos, pos) < level(H.monsterPos(b) or pos, pos)
			end)
			local took: { [any]: number } = {}
			local function reply(m: any?, from: Vector3, k: number)
				local p = m and H.monsterPos(m) or from
				local me = c.root.Position
				local way = me - p
				local L = V2(way)
				local list = if L > 1 then H.along(p, flat(way), L, 3) else {}
				if m and alive(m) and not table.find(list, m) then
					table.insert(list, m)
				end
				local struck = {}
				for _, x in list do
					local s = math.min(0.3, 0.75 - (took[x] or 0))
					if s > 0.01 then
						took[x] = (took[x] or 0) + s
						c.hit(x, s, p, true)
						table.insert(struck, x)
					end
				end
				local near = friends(c, me, 9, true)
				for _, f in near do
					mend(c, f, ab.heal * 0.26)
				end
				c.say("reply", { at = p, to = me, k = k, time = 0.25, targets = T.spotsOf(struck), healed = rootsOf(near) })
			end
			for i = 1, math.min(5, #foes) do
				local m = foes[i]
				local last = H.monsterPos(m) or pos
				c.after(0.4 + 0.14 * i, function()
					reply(m, last, i)
				end)
			end
			if #foes == 0 then
				-- (nobody there: only the echo of their own voice)
				c.after(0.6, function()
					reply(nil, pos + look * ab.range, 1)
				end)
			end
		else -- "ride"
			local landed: { Vector3 } = {}
			local n = 0
			local UP_ = 0.24 -- how long a leap takes
			local function leap(aim: any?)
				n += 1
				local k, a = n, c.root.Position
				local to = aimed(c, aim, ab.range)
				local way = to - a
				local dir = if V2(way) > 1.5 then flat(way) else T.facing(c)
				local dest = T.go(c, a + dir * math.clamp(V2(way), 5, ab.range), dir)
				c.say("leap", { at = a, to = dest, dir = dir, k = k, time = UP_ })
				local under = H.along(a, dir, math.max(3, level(a, dest)), 3)
				c.all(under, 0.07, a, true)
				c.after(UP_, function()
					local foes = H.monstersIn(dest, ab.radius)
					c.all(foes, 0.26, dest)
					for _, m in foes do
						if small(m) and alive(m) then
							H.push(m, dest, { launch = true })
						end
					end
					local list = friends(c, dest, ab.radius + 2, true)
					for _, f in list do
						mend(c, f, ab.heal * (if f.me then 0.16 else 0.3))
					end
					c.say("land", { at = dest, radius = ab.radius, k = k, targets = T.spotsOf(foes), healed = rootsOf(list) })
					if #landed > 0 then
						for _, p in landed do
							c.all(H.monstersIn(p, ab.radius), 0.09, p, true)
							for _, f in friends(c, p, ab.radius) do
								mend(c, f, ab.heal * 0.15)
							end
						end
						c.say("echo", { at = dest, radius = ab.radius, k = k, targets = spots(landed) })
					end
					table.insert(landed, dest)
				end)
				c.show({ pips = k, of = ab.count })
			end
			leap(c.aim)
			c.again(ab.duration, "LEAP", function(aim)
				leap(aim)
				return n < ab.count
			end)
		end
	end

	-- ══ street: a key where each step fell ═══════════════════════════════════
	function R.street(c, ab, form)
		local r = ab.radius
		local last, lastT, n = c.root.Position, os.clock(), 0
		local keys: { Vector3 } = {}
		local function ring(at: Vector3, dir: Vector3)
			n += 1
			last, lastT = at, os.clock()
			table.insert(keys, at)
			local all = n % 4 == 0
			local wide = if all then r * 1.5 else r
			local foes, got = {}, {}
			for _, p in if all then keys else { at } do
				for _, m in H.monstersIn(p, wide) do
					foes[m] = true
				end
				for _, f in friends(c, p, wide, true) do
					got[f.key] = f
				end
			end
			local hit, list = {}, {}
			for m in foes do
				table.insert(hit, m)
			end
			for _, f in got do
				table.insert(list, f)
				mend(c, f, ab.heal * (if all then 0.15 else 0.065))
			end
			c.all(hit, if all then 0.15 else 0.055, at, not all)
			for _, m in hit do
				if all and small(m) then
					H.stun(m, 0.6)
				end
			end
			if all then
				c.say("chord", { at = at, dir = dir, radius = wide, k = n, targets = spots(keys), healed = rootsOf(list) })
				table.clear(keys)
			else
				c.say("key", { at = at, dir = dir, radius = wide, k = n, left = ab.duration, targets = T.spotsOf(hit), healed = rootsOf(list) })
			end
			c.show({ pips = if all then 4 else n % 4, of = 4 })
		end
		ring(last, c.look)
		c.run(ab.duration, 0.1, function()
			local at, now = c.root.Position, os.clock()
			local gone = level(at, last)
			-- (a step; standing still, one now and then)
			if (gone >= 5.5 and now - lastT >= 0.42) or now - lastT >= 1.3 then
				ring(at, if gone > 1 then flat(at - last) else T.facing(c))
			end
			return true
		end, function()
			c.say("gone", { at = c.root.Position })
		end)
	end

	-- ══ peal: three strokes of a great bell ══════════════════════════════════
	local STROKES = { 1.1, 2.2, 3.4 }
	function R.peal(c, ab, form)
		local r = ab.radius
		local loaded, over, toldAt = 0, false, 0
		local lost = {}
		for _, f in friends(c, c.root.Position, r, true) do
			lost[f.key] = M.lostBy(f)
		end
		c.say("hang", { at = c.root.Position, radius = r, left = STROKES[3] + 0.7 })
		c.onBlow(STROKES[3], function(m: any)
			if over then
				return false
			end
			if not c.mine and loaded < 8 then
				loaded += 1
				c.show({ fill = loaded / 8 })
				if os.clock() > toldAt then
					toldAt = os.clock() + 0.2
					c.say("load", { at = H.monsterPos(m) or c.root.Position, k = loaded / 8 })
				end
			end
			return true
		end)
		for i, t in STROKES do
			c.after(t, function()
				if not c.fine() then
					return
				end
				local at = c.root.Position
				local foes = H.monstersIn(at, r)
				if i == 3 then
					over = true
					raise(c, ab, at, r)
				end
				quiet(c, c.all, foes, (if i == 1 then 0.22 elseif i == 2 then 0.26 else 0.4) + (if i == 3 then 0.05 * loaded else 0), at)
				for _, m in foes do
					if i < 3 then
						shove(m, at, 40)
						H.slow(m, 0.5, 1.4)
					elseif small(m) and alive(m) then
						H.push(m, at, { launch = true })
					else
						H.stun(m, 0.8)
					end
				end
				local list = friends(c, at, r, true)
				for _, f in list do
					-- (a part of what they lost, each time more of it; and the last brings it all)
					local back = math.min(lost[f.key] or 0, ab.heal * 0.45)
					mend(c, f, ab.heal * (if i == 1 then 0.1 elseif i == 2 then 0.15 else 0.25) + back * (if i == 3 then 0.6 else 0.2))
					if i == 3 and f.p and H.steady then
						H.steady(f.p)
					end
				end
				c.say("stroke", { at = at, radius = r, k = i, of = 3, targets = T.spotsOf(foes), healed = rootsOf(list) })
				if i == 3 then
					-- (it hums on)
					c.run(3, 0.75, function()
						local here = c.root.Position
						local near = friends(c, here, r, true)
						for _, f in near do
							mend(c, f, ab.heal * 0.05)
							cover(f, 0.8, 1)
						end
						c.say("hum", { at = here, radius = r, healed = rootsOf(near) })
						return true
					end, function()
						c.say("gone", { at = c.root.Position })
					end)
				end
			end)
		end
	end
end
