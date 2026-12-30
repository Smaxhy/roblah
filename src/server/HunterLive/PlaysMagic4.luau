--[[
	PLAYS OF MENDING, ON THE SERVER: the first part (BitLeveling, ORIGINAL). Hunter/PlaysMagic4 says what
	each is. Installed by server/HunterLive/PlaysMagic with what that one made for all of them (M).

		poise      a bandage, turn by turn, as long as they stand
		windrun    they run, and whoever they pass gets their wind
		lifeline   a line held on somebody; it runs on to the next
		pace       three rings that close: a press in time with each
		dome       it throws out whatever is in it, and whatever comes in
		mercy      a foe that fights for them a while
		rewind     what was lost in the last seconds flows back
		harvest    a spark where each foe was hit, for whoever walks through it

	HOW MUCH: a heal is shared out of ab.heal (the whole of what its key and rank may mend), about 0.6 of it
	left alone and 1.3 played well. "+120" over whoever got it is told by `told`, below, for every play.
]]
return function(R: { [string]: (any, any, string) -> () }, T: any, M: any)
	local H, P, flat, turn, small = T.H, T.P, T.flat, T.turn, T.small
	local V = Vector3.new
	local level, friends, mend, cover, self, need, well = M.level, M.friends, M.mend, M.cover, M.self, M.need, M.well
	local quiet, spots, aimNow, chosen = M.quiet, M.spots, M.aimNow, M.chosen

	-- ══ "+120" over whoever is mended ════════════════════════════════════════
	-- every play heals through H.healPlayer and H.healNpc: what somebody really gained in half a second is
	-- said as one number (client/HunterLive's `mended`)
	local gains: { [any]: any } = {}
	local wounds: { [any]: { any } } = setmetatable({}, { __mode = "k" }) :: any -- (rewind, below)
	local GATHER = 0.5
	do
		local function gained(who: any, root: any, by: number)
			if by < 1 or not root then
				return
			end
			local g = gains[who.hum]
			if not g then
				g = { n = 0, t = os.clock() }
				gains[who.hum] = g
			end
			g.n += by
			g.root = root
		end
		local healPlayer, healNpc, step = H.healPlayer, H.healNpc, P.step
		function H.healPlayer(p: any, share: number)
			local was = p.hum.Health
			healPlayer(p, share)
			gained(p, p.root, p.hum.Health - was)
		end
		function H.healNpc(n: any, share: number)
			local was = n.hum.Health
			healNpc(n, share)
			gained(n, n.model and n.model.PrimaryPart, n.hum.Health - was)
		end
		local nextLook = 0
		function P.step(now: number)
			step(now)
			local list = {}
			for hum, g in gains do
				if now - g.t >= GATHER then
					gains[hum] = nil
					if g.root.Parent and #list < 12 then
						local at = g.root.Position
						table.insert(list, { at.X, at.Y, at.Z, math.floor(g.n + 0.5) })
					end
				end
			end
			if #list > 0 then
				H.fx("mended", { list = list })
			end
			-- (what each Hunter lost of late: looked at four times a second, kept for six seconds)
			if now >= nextLook then
				nextLook = now + 0.25
				for player in H.walking do
					local ch = player.Character
					local hum = ch and ch:FindFirstChildOfClass("Humanoid")
					if hum then
						local w = wounds[player] or {}
						wounds[player] = w
						local is = hum.Health / math.max(1, hum.MaxHealth)
						if w.last and is < w.last - 0.002 then
							table.insert(w, { t = now, n = w.last - is })
						end
						w.last = is
						while w[1] and now - w[1].t > 6 do
							table.remove(w, 1)
						end
					end
				end
			end
		end
	end
	-- what a friend lost in the last six seconds, 0 to 1 (whoever isn't watched: half of what they lack)
	local function lostBy(f: any): number
		if not f.p then
			return need(f) * 0.5
		end
		local n = 0
		for _, x in wounds[f.p.player] or {} do
			n += x.n
		end
		return math.min(n, need(f))
	end
	M.lostBy = lostBy
	local function rootsOf(list: { any }): { any }
		local at = {}
		for _, f in list do
			table.insert(at, f.root.Position)
		end
		return spots(at)
	end
	M.rootsOf = rootsOf
	-- small ones are thrown off, big ones lose their stride
	local function shove(m: any, from: Vector3, knock: number)
		if small(m) then
			H.push(m, from, { knock = knock })
		else
			H.slow(m, 0.6, 1)
		end
	end
	M.shove = shove
	-- the friend hurt most near a point, or they themselves
	local function neediest(c: any, at: Vector3, r: number): any
		local best = self(c)
		for _, f in friends(c, at, r) do
			if need(f) > need(best) + 0.01 then
				best = f
			end
		end
		return best
	end
	M.neediest = neediest

	-- ══ poise: it goes on as long as you stand ═══════════════════════════════
	-- what each turn of it mends, of the whole
	local TURNS, TURN = { 0.17, 0.25, 0.36, 0.5 }, 0.42
	function R.poise(c, ab, form)
		local from, k, t, over = c.root.Position, 0, 0, false
		local f = chosen(c, ab.range, 9) or self(c)
		if not f.me and need(f) < 0.03 and need(self(c)) > 0.03 then
			f = self(c)
		end
		local hurt = need(f) > 0.03
		c.say("wrap", { at = f.root.Position, left = #TURNS * TURN + 0.2, time = TURN, k = if f.me then 1 else 0 })
		local function tie(torn: boolean)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = f.root.Position
			if torn then
				c.say("tear", { at = at, k = k })
				return
			end
			-- (pulled tight: it snaps at whoever is close)
			local list = H.monstersIn(at, ab.radius)
			c.all(list, 0.45 + 0.14 * k, at)
			for _, m in list do
				shove(m, at, 34)
			end
			cover(f, if hurt then 0.85 else 0.7, 1.2 + 0.6 * k)
			c.say("tie", { at = at, radius = ab.radius, k = k, targets = T.spotsOf(list) })
		end
		c.run(#TURNS * TURN + 0.4, 0.1, function()
			if over then
				return false
			end
			t += 0.1
			if level(c.root.Position, from) > 2.4 or not well(f) or level(f.root.Position, from) > ab.range + 5 then
				tie(true)
				return false
			end
			if t >= (k + 1) * TURN - 0.01 then
				k += 1
				mend(c, f, ab.heal * TURNS[k])
				c.say("turn", { at = f.root.Position, k = k, healed = { T.v3t(f.root.Position) } })
				c.show({ pips = k, of = #TURNS })
				if k == #TURNS then
					tie(false)
					return false
				end
			end
			return true
		end, function()
			tie(true)
		end)
		c.again(#TURNS * TURN + 0.2, "TIE OFF", function()
			tie(false)
		end)
	end

	-- ══ windrun: whoever they pass gets their wind ═══════════════════════════
	function R.windrun(c, ab, form)
		local pos = c.root.Position
		local met, times = {}, {}
		local over = false
		H.addBuff(c.player, { speed = 1.5 }, ab.duration)
		c.say("off", { at = pos, dir = c.look, left = ab.duration, radius = ab.radius })
		local near = H.monstersIn(pos, ab.radius * 1.3)
		c.all(near, 0.2, pos)
		-- one passed: a friend takes it along, a foe is spun out of the way
		local function pass()
			local at, now = c.root.Position, os.clock()
			for _, f in friends(c, at, ab.radius) do
				if (met[f.key] or 0) <= now then
					met[f.key] = now + 2.4
					mend(c, f, ab.heal * 0.6)
					mend(c, self(c), ab.heal * 0.2)
					if f.p then
						H.addBuff(f.p.player, { speed = 1.4 }, 3.5)
					else
						H.buffNpc(f.n, { dmg = 1.12 }, 4)
					end
					c.say("take", { at = at, to = f.root.Position, healed = { T.v3t(f.root.Position) } })
				end
			end
			for _, m in H.monstersIn(at, ab.radius * 0.85) do
				local mp = H.monsterPos(m)
				if mp and (met[m] or 0) <= now and (times[m] or 0) < 3 then
					times[m] = (times[m] or 0) + 1
					met[m] = now + 1.5
					c.hit(m, if times[m] == 1 then 0.35 else 0.12, at, true)
					mend(c, self(c), ab.heal * 0.12)
					H.slow(m, 0.5, 1.2)
					if small(m) then
						-- (off to the side it stands on, never on ahead of them)
						local look = flat(c.root.CFrame.LookVector)
						local side = turn(look, 1.5708)
						H.push(m, mp - side * (if (mp - at):Dot(side) < 0 then -4 else 4), { knock = 30 })
					end
					c.say("spin", { at = mp, dir = c.root.CFrame.LookVector, k = times[m] })
				end
			end
		end
		c.run(ab.duration, 0.1, function()
			if over then
				return false
			end
			pass()
			return true
		end, function()
			over = true
			c.say("gone", { at = c.root.Position })
		end)
		c.again(ab.duration - 0.1, "LEAP", function(aim)
			local a = c.root.Position
			local dir = T.toward(c, aim)
			local dest = T.go(c, a + dir * P.through(a, dir, ab.range, ab.radius * 0.8), dir)
			local way = dest - a
			local L = V(way.X, 0, way.Z).Magnitude
			local list = H.along(a, dir, math.max(4, L), ab.radius * 0.8)
			c.all(list, 0.4, a)
			for _, m in list do
				if small(m) and m.hum.Health > 0 then
					H.push(m, a, { launch = true })
				end
			end
			for _, f in friends(c, dest, ab.radius) do
				met[f.key] = 0
			end
			pass()
			c.say("leap", { at = a, to = dest, dir = dir, radius = ab.radius, targets = T.spotsOf(list) })
		end)
	end

	-- ══ lifeline: held on somebody, it runs on ═══════════════════════════════
	function R.lifeline(c, ab, form)
		c.msg.hold, c.msg.steer = ab.hold, ab.hold + 0.4
		local on: { any } = {} -- the ones on it, first to last: { key, f = friend | m = foe }
		local over, steady = false, 0
		local function where(x: any): Vector3?
			if x.f then
				return if well(x.f) then x.f.root.Position else nil
			end
			return if x.m.hum.Health > 0 and not x.m.removed then H.monsterPos(x.m) else nil
		end
		-- the one nearest a point: somebody hurt counts as nearer than they are
		local function find(at: Vector3, r: number): any
			local skip, best, bd = {}, nil, math.huge
			for _, x in on do
				skip[x.key] = true
			end
			for _, f in friends(c, at, r) do
				local d = level(f.root.Position, at) - need(f) * 6 - 2
				if not skip[f.key] and d < bd then
					best, bd = { key = f.key, f = f }, d
				end
			end
			for _, m in H.monstersIn(at, r) do
				local mp = H.monsterPos(m)
				local d = mp and level(mp, at)
				if d and not skip[m] and d < bd then
					best, bd = { key = m, m = m }, d
				end
			end
			return best
		end
		c.say("line", { at = c.root.Position, dir = c.look, left = ab.hold + 0.3 })
		local function loose(aim: any?)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			-- (it snaps back along everybody on it)
			local ats, healed = {}, {}
			for _, x in on do
				local at = where(x)
				if at then
					table.insert(ats, at)
					if x.f then
						mend(c, x.f, ab.heal * 0.3)
						cover(x.f, 0.85, 2)
						table.insert(healed, at)
					else
						c.hit(x.m, 0.42, c.root.Position)
					end
				end
			end
			if #healed == 0 then
				mend(c, self(c), ab.heal * 0.25)
			end
			c.say("snap", { at = c.root.Position, targets = spots(ats), healed = spots(healed), k = #ats })
		end
		P.hold(c, ab.hold, loose)
		c.run(ab.hold + 0.05, ab.tick / 2, function(_left: number, e: any)
			if over then
				return false
			end
			e.k = (e.k or 0) + 1
			local me = c.root.Position
			-- who is under the aim? somebody else: it starts again with them
			local at = aimNow(c, ab.range)
			local first = on[1] and where(on[1])
			if not first or level(first, me) > ab.range + 4 or level(first, at) > 9 then
				on, steady = {}, 0
				local x = find(at, 8)
				if x then
					on[1] = x
				end
			end
			-- (each half second it stays, one more; and never through a gap)
			if on[1] then
				steady += ab.tick / 2
				for i = #on, 2, -1 do
					local a, b = where(on[i - 1]), where(on[i])
					if not a or not b or level(a, b) > 20 then
						table.remove(on, i)
					end
				end
				if #on < math.min(4, 1 + math.floor(steady / 0.5)) then
					local tail = where(on[#on])
					local x = tail and find(tail, 16)
					if x then
						table.insert(on, x)
					end
				end
			end
			if e.k % 2 == 1 then
				return true
			end
			local ats, healed = {}, {}
			for i, x in on do
				local p = where(x)
				if p then
					table.insert(ats, p)
					if x.f then
						mend(c, x.f, ab.heal * (if i == 1 then 0.085 else 0.06))
						table.insert(healed, p)
					else
						c.hit(x.m, 0.055, me, true)
						mend(c, self(c), ab.heal * 0.025)
					end
				end
			end
			if #ats == 0 then
				-- (nobody there: it winds round them)
				mend(c, self(c), ab.heal * 0.05)
			end
			c.say("run", { at = me, targets = spots(ats), healed = spots(healed), k = #ats })
			return true
		end, function()
			loose(nil)
		end)
	end

	-- ══ pace: in time with it ════════════════════════════════════════════════
	-- how long each ring takes to close; how much too early or too late a press may be
	local BEAT, EARLY, LATE = 0.95, 0.27, 0.24
	function R.pace(c, ab, form)
		local t0, k, good = os.clock(), 1, 0
		local spoiled, over = false, false
		c.say("rings", { at = c.root.Position, radius = ab.radius, time = BEAT, k = 3 })
		local function breath(well_: boolean)
			local at = c.root.Position
			good += if well_ then 1 else 0
			local list = friends(c, at, ab.radius, true)
			for _, f in list do
				mend(c, f, ab.heal * (if well_ then 0.4 else 0.18))
			end
			local foes = H.monstersIn(at, ab.radius * 0.8)
			c.all(foes, if well_ then 0.34 else 0.17, at)
			for _, m in foes do
				if well_ then
					shove(m, at, 26)
				end
			end
			c.say("breath", { at = at, radius = ab.radius, k = k, of = if well_ then 1 else 0, healed = rootsOf(list), targets = T.spotsOf(foes) })
			c.show({ pips = good, of = 3 })
			k += 1
			spoiled = false
			if k > 3 then
				over = true
				c.stopWaiting()
				if good == 3 then
					-- (a clear head: what weighed on them is gone, and some MP is back)
					for _, f in list do
						if f.p and H.steady then
							H.steady(f.p)
						end
						cover(f, 0.8, 3)
					end
					local mana = H.mana and H.mana(c.player)
					if mana then
						mana.cur = math.min(mana.max, mana.cur + mana.max * 0.1)
						H.showMana(c.player)
					end
					c.say("clear", { at = at, radius = ab.radius, healed = rootsOf(list) })
				end
			end
		end
		c.again(BEAT * 3 + LATE, "BREATHE", function()
			local off = os.clock() - (t0 + k * BEAT)
			if off >= -EARLY and not spoiled then
				breath(true)
			else
				spoiled = true -- (too soon: this one is only half a breath)
			end
			return not over
		end)
		c.run(BEAT * 3 + 0.5, 0.05, function()
			if not over and os.clock() > t0 + k * BEAT + (if spoiled then 0 else LATE) then
				breath(false)
			end
			return not over
		end)
	end

	-- ══ dome: it has a will of its own ═══════════════════════════════════════
	function R.dome(c, ab, form)
		local at, r = c.root.Position, ab.radius
		local met, times = {}, {}
		local over = false
		c.say("rise", { at = at, radius = r, left = ab.duration })
		-- out with it: small ones to the outside of the wall, big ones are held where they press on it
		local function throw(m: any, share: number, light: boolean)
			local mp = H.monsterPos(m)
			if not mp then
				return
			end
			c.hit(m, share, at, light)
			if small(m) and m.hum.Health > 0 then
				T.put(m, V(at.X, mp.Y, at.Z) + flat(if level(mp, at) > 0.5 then mp - at else c.look) * (r + 2.5 + (m.def.size or 1)))
				H.stun(m, 0.45)
			else
				H.slow(m, 0.4, 1)
			end
		end
		local first = H.monstersIn(at, r)
		for _, m in first do
			throw(m, 0.3, false)
			met[m] = os.clock() + 0.8
		end
		if #first > 0 then
			c.say("bump", { at = at, radius = r, targets = T.spotsOf(first), k = 1 })
		end
		local function burst(share: number, wide: number)
			over = true
			c.stopWaiting()
			local list = H.monstersIn(at, r * wide)
			c.all(list, share, at)
			for _, m in list do
				shove(m, at, 60)
			end
			for _, f in friends(c, at, r, true) do
				cover(f, ab.guard, 1.5)
			end
			c.say("burst", { at = at, radius = r * wide, k = if wide > 1.5 then 2 else 1, targets = T.spotsOf(list) })
		end
		c.run(ab.duration, 0.15, function()
			if over then
				return false
			end
			for _, f in friends(c, at, r, true) do
				cover(f, ab.guard, 0.5)
			end
			local now, bumped = os.clock(), {}
			for _, m in H.monstersIn(at, r + 0.8) do
				if (met[m] or 0) <= now then
					met[m] = now + 0.9
					times[m] = (times[m] or 0) + 1
					table.insert(bumped, m)
					throw(m, if times[m] <= 3 then 0.12 else 0, true)
				end
			end
			if #bumped > 0 then
				c.say("bump", { at = at, radius = r, targets = T.spotsOf(bumped), k = 2 })
			end
			return true
		end, function(ok: boolean)
			if ok and not over then
				burst(0.25, 1.3)
			end
			c.say("gone", { at = at })
		end)
		c.again(ab.duration - 0.2, "BURST", function()
			burst(0.6, 1.75)
		end)
	end

	-- ══ mercy: a foe that is theirs for a moment ═════════════════════════════
	function R.mercy(c, ab, form)
		local pos = c.root.Position
		local m = T.picked(c, c.aim, ab.range) or T.nearest(pos, ab.range)
		local over = false
		if not m then
			-- (nobody to seal: it lies on whoever is hurt most, and guards them)
			local f = neediest(c, pos, ab.range)
			mend(c, f, ab.heal * 0.6)
			cover(f, 0.7, 4)
			c.say("bless", { at = f.root.Position, left = 4, healed = { T.v3t(f.root.Position) } })
			return
		end
		local mp = H.monsterPos(m) or pos
		local tame = small(m) and not m.boss
		c.hit(m, 0.25, pos)
		c.say("seal", { at = pos, to = mp, left = ab.duration, k = if tame then 1 else 2 })
		-- what its blows give: to whoever is hurt most
		local function give(from: Vector3, share: number)
			local f = neediest(c, pos, 60)
			mend(c, f, ab.heal * share)
			return f.root.Position
		end
		if not tame then
			-- (too big to be anybody's: its blows are softer, and each that lands mends)
			m.weakUntil, m.weakMult = os.clock() + ab.duration, math.min(m.weakMult or 1, 0.6)
			c.onStruck(ab.duration, function(x: any, amount: number): number
				if x == m and not over then
					local to = give(c.root.Position, 0.3)
					c.say("serve", { at = H.monsterPos(m) or mp, to = c.root.Position, k = 2, healed = { T.v3t(to) } })
				end
				return amount
			end)
		end
		local nextBlow, blows = os.clock() + 0.5, 0
		c.run(ab.duration, 0.1, function()
			mp = H.monsterPos(m)
			if over or not mp or m.hum.Health <= 0 then
				return false
			end
			if not tame then
				return true
			end
			H.stun(m, 0.35) -- (its own will is off)
			local now = os.clock()
			local foe = T.nearest(mp, 26, { [m] = true })
			local fp = foe and H.monsterPos(foe)
			if not fp then
				-- (nobody left to fight: it kneels, and what it was goes to you)
				if now >= nextBlow and blows < 6 then
					nextBlow, blows = now + 0.75, blows + 1
					c.hit(m, 0.06, mp, true)
					c.say("kneel", { at = mp, to = give(mp, 0.16) })
				end
				return true
			end
			local way = fp - mp
			local far = V(way.X, 0, way.Z).Magnitude
			local reach = 4 + (foe.def.size or 1) * 1.5
			if far > reach then
				T.put(m, mp + flat(way) * math.min(far - reach + 0.5, 2.2))
			end
			H.lure(foe, mp, 0.8)
			if far <= reach + 2.5 and now >= nextBlow and blows < 7 then
				nextBlow, blows = now + 0.65, blows + 1
				c.hit(foe, 0.24, mp)
				shove(foe, mp, 16)
				c.say("serve", { at = mp, to = fp, k = 1, healed = { T.v3t(give(mp, 0.22)) } })
			end
			return true
		end, function()
			over = true
			c.stopWaiting()
			c.say("gone", { at = mp or pos })
		end)
		c.again(ab.duration - 0.1, "BREAK IT", function()
			local at = H.monsterPos(m) or mp
			over = true
			if m.hum.Health > 0 then
				c.hit(m, 0.45, pos)
			end
			local list = H.monstersIn(at, ab.radius)
			for _, x in list do
				if x ~= m then
					c.hit(x, 0.3, at)
					shove(x, at, 30)
				end
			end
			local near = friends(c, at, ab.radius, true)
			for _, f in near do
				mend(c, f, ab.heal * 0.3)
			end
			c.say("break", { at = at, radius = ab.radius, targets = T.spotsOf(list), healed = rootsOf(near) })
		end)
	end

	-- ══ rewind: as it was ════════════════════════════════════════════════════
	function R.rewind(c, ab, form)
		local pos = c.root.Position
		local due, whole = {}, {}
		for _, f in friends(c, pos, ab.radius, true) do
			local give = math.min(lostBy(f), ab.heal * 1.3)
			if give < 0.02 then
				-- (nothing to undo: a skin of light, and a breath)
				cover(f, 0.72, 3.5)
				give = ab.heal * 0.15
				table.insert(whole, f.root.Position)
			end
			table.insert(due, { f = f, left = give, each = give / 8 })
		end
		local function ats(): { any }
			local list = {}
			for _, x in due do
				if well(x.f) then
					table.insert(list, x.f.root.Position)
				end
			end
			return spots(list)
		end
		local over = false
		c.say("back", { at = pos, radius = ab.radius, left = ab.duration, healed = ats(), targets = spots(whole) })
		local function burn(share: number, light: boolean): { any }
			local at = c.root.Position
			local list = H.monstersIn(at, ab.radius * 0.7)
			c.all(list, share, at, light)
			return list
		end
		c.run(ab.duration + 0.05, ab.duration / 8, function()
			if over then
				return false
			end
			for _, x in due do
				mend(c, x.f, math.min(x.left, x.each))
				x.left -= x.each
			end
			local list = burn(0.075, true)
			c.say("tick", { at = c.root.Position, healed = ats(), targets = T.spotsOf(list) })
			return true
		end, function()
			over = true
			c.stopWaiting()
			c.say("gone", { at = c.root.Position })
		end)
		c.again(ab.duration - 0.2, "ALL AT ONCE", function()
			over = true
			for _, x in due do
				mend(c, x.f, math.max(0, x.left))
			end
			local list = burn(0.45, false)
			for _, m in list do
				shove(m, c.root.Position, 40)
			end
			c.say("whole", { at = c.root.Position, radius = ab.radius * 0.7, healed = ats(), targets = T.spotsOf(list) })
		end)
	end

	-- ══ harvest: a spark where each foe was hit ══════════════════════════════
	function R.harvest(c, ab, form)
		local pos = c.root.Position
		local list = H.monstersIn(pos, ab.radius)
		c.all(list, 0.55, pos)
		for _, m in list do
			shove(m, pos, 22)
		end
		local near = friends(c, pos, ab.radius, true)
		for _, f in near do
			mend(c, f, ab.heal * 0.35)
		end
		local motes = {}
		for _, m in list do
			local mp = H.monsterPos(m)
			if mp and #motes < 5 then
				table.insert(motes, V(mp.X, pos.Y, mp.Z))
			end
		end
		-- (nobody hit: two of them all the same, a step away)
		for i = #motes + 1, 2 do
			motes[i] = pos + turn(c.look, if i == 1 then 0.7 else -0.7) * ab.radius * 0.55
		end
		c.say("burst", { at = pos, radius = ab.radius, targets = spots(motes), healed = rootsOf(near), left = ab.duration })
		local left, over = #motes, false
		local function taken(i: number, f: any)
			local at = motes[i]
			motes[i] = nil
			left -= 1
			mend(c, f, ab.heal * 0.4)
			c.say("pick", { at = at, to = f.root.Position, k = i, healed = { T.v3t(f.root.Position) } })
			if left <= 0 then
				over = true
				c.stopWaiting()
			end
		end
		c.run(ab.duration, 0.1, function(remains: number)
			if over then
				return false
			elseif remains > ab.duration - 0.5 then
				return true -- (they fly up first)
			end
			for i = 1, 5 do
				local at = motes[i]
				if at then
					for _, f in friends(c, at, 5, true) do
						taken(i, f)
						break
					end
				end
			end
			return not over
		end, function()
			over = true
			c.say("gone", { at = pos })
		end)
		c.again(ab.duration - 0.1, "CALL THEM", function()
			local me = c.root.Position
			local ats, cut, n = {}, {}, 0
			for i = 1, 5 do
				local at = motes[i]
				if at then
					n += 1
					ats[n] = at
					-- (each cuts its way home; nobody is cut twice)
					local way = me - at
					for _, m in H.along(at - flat(way) * 2, flat(way), V(way.X, 0, way.Z).Magnitude + 2, 3.4) do
						if not cut[m] then
							cut[m] = true
							c.hit(m, 0.4, at)
						end
					end
				end
			end
			over = true
			c.say("call", { at = me, targets = spots(ats), time = 0.35, k = n })
			c.after(0.35, function()
				mend(c, self(c), ab.heal * 0.3 * n)
				c.say("home", { at = c.root.Position, k = n, healed = { T.v3t(c.root.Position) } })
			end)
		end)
	end

	-- ══ and the others of this kind, with the same tools ═════════════════════
	;(require(script.Parent:WaitForChild("PlaysBloom")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysSongs")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysHosts")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysHoly")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysCraft")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysWard")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysTimber")) :: any)(R, T, M)
	;(require(script.Parent:WaitForChild("PlaysGrave")) :: any)(R, T, M)
end
