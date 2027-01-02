--[[
	HOW MOVES PLAY, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/MovePlay says what each play is;
	here is what it does. castAbility (server/HunterLive/init.luau) checks the cooldown, the MP and
	the rank, works out the blow, and hands over to Plays.run; everything after is decided here.

		local P = Plays.install(H)             H: init's helpers (monstersIn, along, addGuard...)
		P.run(c)                               a move with a play goes off (c: the cast, see below)
		P.again(player, slot, aim) -> bool     its key pressed again while it waits for one
		P.letGo(player, slot, aim) -> bool     its key let go
		P.onHurt(player, m, amount, basic)     a blow landed (stances, marks, webs)
		P.heard(player, what, ...)             something else they did, for the plays that listen:
		                                       "dodge" (dir), "swing" (look, reach), "fell" (m),
		                                       "cast" (ab, slot, x: x.size, x.dmg, x.twice may be set)
		P.struck(player, m, amount) -> amount  a blow is about to land on a Hunter (counters, shells)
		P.clear(player)                        nothing left running

	c (one cast): player, ch, h, root, life, ab, slot, class, pos, look, aim, floorY, dmg (all of the
	move's damage), base (one unit), fine() (still the same Hunter, alive, in the same place), msg
	(what the client is told), apply(m, amount, from, share, light): one hit, through the same groups
	and ceiling as every move; share: how much of the move this hit is; light: no stun or slow from it.

	what a cast can do (c.*, made in dress below):
		after(t, fn)  run(seconds, tick, step, done?)  again(seconds, word, fn)  stopWaiting()
		show({ fill?, pips?, of?, word? })             what its key shows meanwhile (a gauge, dots)
		onBlow(seconds, fn(m, amount, basic))          onStruck(seconds, fn(m, amount) -> amount)
		onDodge, onSwing, onFell, onCast(seconds, fn)  each until fn returns false
		hit(m, share, from?, light?)  all(list, share, from?, light?)  mend(share)  say(ev, d)
	More plays come in packs: server/HunterLive/PlaysBlades and PlaysMagic (Hunter/PlaysMore).

	Nothing here trusts the client: it only says "pressed again", "let go", and where it aims, which
	aimPoint clamps to the move's reach. Every play ends by itself.
]]
local Plays = {}

function Plays.install(H: any): any
	local P: any = {}
	local flat = H.flat
	local MovePlay = H.MovePlay
	local V = Vector3.new
	local rng = Random.new()
	-- [player] = { [slot] = { untilT, fn, hold } }: what a second press, or letting go, does
	local waiting: { [any]: { [string]: any } } = {}
	-- [player] = { { untilT, fn } }: told of each blow landed, and each blow about to be taken
	local blows: { [any]: { any } } = {}
	local guards: { [any]: { any } } = {}
	-- [player] = { [what] = { { untilT, fn } } }: told of what else they do (P.heard)
	local ears: { [any]: { [string]: { any } } } = {}
	-- [player] = { ab, slot, c, t }: the last move they used (a play that repeats it)
	local last: { [any]: any } = {}
	local serial = 0
	local live: { any } = {} -- what is running now, stepped every frame

	local function v3t(v: Vector3): { number }
		return { math.floor(v.X * 10 + 0.5) / 10, math.floor(v.Y * 10 + 0.5) / 10, math.floor(v.Z * 10 + 0.5) / 10 }
	end
	local function turn(dir: Vector3, a: number): Vector3
		local c, s = math.cos(a), math.sin(a)
		return V(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c)
	end
	local function small(m: any): boolean
		return not m.rival and not m.boss and not m.elite and not m.mid and not (m.def and m.def.boss) and ((m.def and m.def.size) or 1) <= 1.6
	end
	P.small = small
	-- a small foe put somewhere (never a boss, never a Hunter in a duel, never through a wall)
	local function put(m: any, at: Vector3)
		local mr = m.model and m.model.PrimaryPart
		if not mr or not small(m) then
			return
		end
		local off = V(at.X - mr.Position.X, 0, at.Z - mr.Position.Z)
		if off.Magnitude < 0.2 then
			return
		end
		local d = H.clearDistance(mr.Position, off.Unit, off.Magnitude, m.model)
		pcall(function()
			local cf = mr.CFrame
			m.model:PivotTo(m.model:GetPivot() + off.Unit * d)
			local _ = cf
		end)
	end
	-- A MOVE THAT CARRIES YOU SETS YOU DOWN: at `dest`, or right beside the big one that stands there (a comet
	-- on a boss left its Hunter inside the boss). The blow itself still falls on `dest`
	local FoeBody: any = nil
	function P.land(c: any, dest: Vector3, dir: Vector3): Vector3
		FoeBody = FoeBody or require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("FoeBody"))
		local big = {}
		for _, m in H.monstersIn(dest, 3) do
			if not small(m) and m.model and m.model.PrimaryPart then
				table.insert(big, m)
			end
		end
		local face = if dir.Magnitude > 0.05 then dir.Unit else V(0, 0, -1)
		local at = if #big > 0 then FoeBody.beside(big, dest, -face, H.clearDistance) else dest
		c.ch:PivotTo(CFrame.lookAt(at, at + face))
		return at
	end
	-- a Hunter put somewhere: along a clear line, facing `face`
	local function go(c: any, at: Vector3, face: Vector3?): Vector3
		local here = c.root.Position
		local off = V(at.X - here.X, 0, at.Z - here.Z)
		local d = if off.Magnitude > 0.1 then H.clearDistance(here, off.Unit, off.Magnitude) else 0
		local dest = if d > 0 then here + off.Unit * d else here
		local dir = if face and face.Magnitude > 0.1 then flat(face) else flat(c.root.CFrame.LookVector)
		P.land(c, dest, dir)
		return dest
	end
	-- HOW FAR A DASH GOES: its whole length, but with somebody on the way only a few steps past the last of them. A
	-- length grows with tier, form, mastery and stars as an area does: sixteen studs had become seventy-eight, and a
	-- Fighter stood a street away from whoever they had just hit (tests/carry_check; the crowns' own step does the same)
	P.PAST = 8
	function P.through(from: Vector3, dir: Vector3, far: number, width: number?): number
		FoeBody = FoeBody or require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("FoeBody"))
		local last: number? = nil
		for _, m in H.along(from, dir, far, math.max(width or 0, 6)) do
			local mp = H.monsterPos(m)
			if mp then
				local d = V(mp.X - from.X, 0, mp.Z - from.Z):Dot(dir)
				last = math.max(last or 0, math.max(0, d) + math.max(P.PAST, FoeBody.across(m, dir) + 4))
			end
		end
		return if last then math.min(far, last) else far
	end
	local function toward(c: any, aim: any): Vector3
		if type(aim) == "table" and type(aim[1]) == "number" and type(aim[3]) == "number" and aim[1] == aim[1] and aim[3] == aim[3] then
			local off = V(aim[1] - c.root.Position.X, 0, aim[3] - c.root.Position.Z)
			if off.Magnitude > 1.5 and off.Magnitude < 1e5 then
				return off.Unit
			end
		end
		return flat(c.root.CFrame.LookVector)
	end
	-- where they're turned now: their aim, while a move they steer is asking for it (`steer`), or
	-- the way the body faces
	local steers: { [any]: any } = {}
	local function facing(c: any): Vector3
		local s = steers[c.player]
		return toward(c, if s and os.clock() - s.t < 0.6 then s.aim else nil)
	end
	function P.steer(player: any, aim: any)
		steers[player] = { aim = aim, t = os.clock() }
	end
	local function spotsOf(list: { any }): { any }
		local out = {}
		for i = 1, math.min(8, #list) do
			local mp = H.monsterPos(list[i])
			if mp then
				table.insert(out, v3t(mp))
			end
		end
		return out
	end
	local function nearest(at: Vector3, range: number, skip: any?): any
		local best, bd = nil, math.huge
		for _, m in H.monstersIn(at, range) do
			local mp = H.monsterPos(m)
			if mp and not (skip and skip[m]) then
				local d = V(mp.X - at.X, 0, mp.Z - at.Z).Magnitude
				if d < bd then
					best, bd = m, d
				end
			end
		end
		return best
	end
	-- the foe being aimed at: the nearest to the aim, or the first ahead
	local function picked(c: any, aim: any, range: number): any
		local pos = c.root.Position
		local at = H.aimPoint(aim, pos, toward(c, aim), range)
		return nearest(at, 7) or H.nearestAhead(pos, toward(c, aim), range, 0.3)
	end

	P.picked, P.facing = picked, facing
	-- (a key held down: letting go looses it. Hunter/Forms' long arrow)
	function P.hold(c: any, seconds: number, loose: any)
		local w = waiting[c.player] or {}
		waiting[c.player] = w
		w[c.slot] = { untilT = os.clock() + seconds + 0.6, fn = loose, c = c, hold = true }
		H.tell(c.player, { fx = "again", slot = c.slot, left = seconds + 0.5, word = "HOLD", hold = true })
	end

	-- what one cast can do ──────────────────────────────────────────────────
	local function dress(c: any)
		serial += 1
		c.n = serial
		-- everyone sees what it is doing now (client/PlayFx)
		function c.say(ev: string, d: any?)
			local m = d or {}
			m.n, m.play, m.form, m.ev, m.ability, m.player = c.n, c.ab.play, c.ab.form, ev, c.ab.id, c.player.UserId
			m.element, m.tier, m.slot, m.floor, m.class = c.ab.element, c.ab.tier, c.slot, c.floorY, c.class
			for _, k in { "at", "to" } do
				if typeof(m[k]) == "Vector3" then
					m[k] = v3t(m[k])
				end
			end
			if typeof(m.dir) == "Vector3" then
				m.dir = { m.dir.X, 0, m.dir.Z }
			end
			H.fx("play", m)
		end
		-- (as the one who cast it, and as this cast: what it heals is this cast's own. HunterLive/init, as)
		local function as(fn: any, ...)
			H.nextOf = c.landed
			return H.as(c.player, fn, ...)
		end
		c.as = as
		-- later, if they're still standing
		function c.after(t: number, fn: any)
			task.delay(t, function()
				if c.fine() then
					as(fn)
				end
			end)
		end
		-- every `tick` for `seconds`. step(t left) returning false ends it; done(finished) always runs once
		function c.run(seconds: number, tick: number, step: any, done: any?): any
			local e: any = { id = c.ab.id, owner = c.player, untilT = os.clock() + seconds, nextT = os.clock() + tick, tick = tick }
			local over = false
			local function finish(ok: boolean)
				if not over then
					over = true
					if done then
						as(done, ok)
					end
				end
			end
			e.step = function(self: any, t: number)
				if over or not c.fine() then
					self.untilT = 0
				elseif as(step, self.untilT - t, self) == false then
					self.untilT = 0
					finish(true)
				end
			end
			e.done = function()
				finish(c.fine())
			end
			e.stop = function()
				e.untilT = 0
				finish(c.fine())
			end
			table.insert(live, e)
			return e
		end
		-- the key pressed again within `seconds`. fn(aim) returning true keeps waiting for another.
		-- from: not before this long (a key tapped twice in a hurry mustn't end a move that has only
		-- begun: such a press is swallowed, and the word on the key comes when it counts)
		function c.again(seconds: number, word: string, fn: any, from: number?)
			local w = waiting[c.player] or {}
			waiting[c.player] = w
			local e = { untilT = os.clock() + seconds, fn = fn, c = c, word = word, nextAt = from and os.clock() + from }
			w[c.slot] = e
			if from then
				c.after(from, function()
					if w[c.slot] == e then
						H.tell(c.player, { fx = "again", slot = c.slot, left = seconds - from, word = word })
					end
				end)
			else
				H.tell(c.player, { fx = "again", slot = c.slot, left = seconds, word = word })
			end
		end
		function c.stopWaiting()
			local w = waiting[c.player]
			if w and w[c.slot] and w[c.slot].c == c then
				w[c.slot] = nil
				H.tell(c.player, { fx = "again", slot = c.slot, left = 0 })
			end
		end
		-- told of each basic blow the Hunter lands. fn(m, amount, basic) returning false: no more
		function c.onBlow(seconds: number, fn: any)
			local list = blows[c.player] or {}
			blows[c.player] = list
			-- (one stance at a time from each move: casting it again starts it over)
			for i = #list, 1, -1 do
				if list[i].id == c.ab.id then
					table.remove(list, i)
				end
			end
			table.insert(list, { id = c.ab.id, untilT = os.clock() + seconds, fn = fn, c = c })
		end
		-- asked about each blow about to land on them. fn(m, amount) -> what gets through
		function c.onStruck(seconds: number, fn: any, who: any?): any
			local p = who or c.player
			local list = guards[p] or {}
			guards[p] = list
			local g = { id = c.ab.id, untilT = os.clock() + seconds, fn = fn, c = c }
			for i = #list, 1, -1 do
				if list[i].id == c.ab.id then
					table.remove(list, i)
				end
			end
			table.insert(list, g)
			return g
		end
		-- told of their dodges, swings, kills and other casts. fn(...) returning false: no more
		local function listen(what: string, seconds: number, fn: any)
			local mine = ears[c.player] or {}
			ears[c.player] = mine
			local list = mine[what] or {}
			mine[what] = list
			for i = #list, 1, -1 do
				if list[i].id == c.ab.id then
					table.remove(list, i)
				end
			end
			table.insert(list, { id = c.ab.id, untilT = os.clock() + seconds, fn = fn, c = c })
		end
		function c.onDodge(seconds: number, fn: any)
			listen("dodge", seconds, fn)
		end
		function c.onSwing(seconds: number, fn: any)
			listen("swing", seconds, fn)
		end
		function c.onFell(seconds: number, fn: any)
			listen("fell", seconds, fn)
		end
		function c.onCast(seconds: number, fn: any)
			listen("cast", seconds, fn)
		end
		-- what its key shows while it waits: a gauge (fill 0 to 1), dots (pips of `of`), another word
		function c.show(d: any)
			d.fx, d.slot = "againShow", c.slot
			H.tell(c.player, d)
		end
		-- one hit, `share` of the whole move
		function c.hit(m: any, share: number, from: Vector3?, light: boolean?)
			if share > 0 and not m.removed and m.hum.Health > 0 then
				c.apply(m, c.dmg * share, from or c.root.Position, share, light)
			end
		end
		function c.all(list: { any }, share: number, from: Vector3?, light: boolean?): number
			for _, m in list do
				c.hit(m, share, from, light)
			end
			return #list
		end
		function c.mend(share: number)
			H.healPlayer({ player = c.player, hum = c.h, root = c.root }, share)
		end
	end

	local R: { [string]: (any, any, string) -> () } = {} -- (c, ab, form)
	P.R = R

	-- ══ held, and pressed again ══════════════════════════════════════════════
	local STAGE = { 0.55, 0.8, 1 }
	function R.charge(c, ab, form)
		-- (out of a string it is half gathered already)
		local ahead = if c.strung then ab.hold * MovePlay.STRUNG.charge else 0
		local t0 = os.clock() - ahead
		local over = false
		c.msg.hold, c.msg.steer = ab.hold - ahead, ab.hold + 0.4
		local function loose(aim: any)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local held = os.clock() - t0
			local stage = if held >= ab.hold * 0.95 then 3 elseif held >= ab.hold * 0.45 then 2 else 1
			local reach = ({ 1, 1.45, 2 })[stage]
			local pos, look = c.root.Position, toward(c, aim)
			if form == "cut" then
				local list = {}
				for _, m in H.monstersIn(pos, ab.range * reach) do
					local mp = H.monsterPos(m)
					if mp and ((mp - pos).Magnitude < 4 or look:Dot(flat(mp - pos)) > (if stage == 3 then 0.5 else ab.arc or 0.1)) then
						table.insert(list, m)
					end
				end
				c.all(list, STAGE[stage], pos)
				c.say("loose", { at = pos, dir = look, stage = stage, radius = ab.range * reach })
			elseif form == "shot" then
				c.all(H.along(pos, look, ab.range * reach, ab.width * (0.7 + stage * 0.3)), STAGE[stage], pos)
				c.say("loose", { at = pos, to = pos + look * ab.range * reach, dir = look, stage = stage })
			else
				c.all(H.monstersIn(pos, ab.radius * reach), STAGE[stage], pos)
				c.say("loose", { at = pos, dir = look, stage = stage, radius = ab.radius * reach })
			end
		end
		local w = waiting[c.player] or {}
		waiting[c.player] = w
		w[c.slot] = { untilT = t0 + ab.hold + 0.6, fn = loose, c = c, hold = true }
		H.tell(c.player, { fx = "again", slot = c.slot, left = ab.hold + 0.5, word = "HOLD", hold = true })
		-- (held to the end, or the "let go" never came: it goes by itself)
		c.after(ab.hold - ahead + 0.25, function()
			loose(nil)
		end)
	end

	function R.string(c, ab, form)
		local done = 0
		local token = 0
		local n = math.max(2, ab.presses or 3)
		-- (each press lands harder than the last; together they are the move)
		local whole = n * (n + 1) / 2
		local function blow(aim: any)
			done += 1
			token += 1
			local mine = token
			local share = done / whole
			local pos, look = c.root.Position, toward(c, aim)
			if form == "cuts" then
				local list = {}
				for _, m in H.monstersIn(pos, ab.range * (0.9 + done * 0.1)) do
					local mp = H.monsterPos(m)
					if mp and ((mp - pos).Magnitude < 4 or look:Dot(flat(mp - pos)) > (ab.arc or 0.1)) then
						table.insert(list, m)
					end
				end
				c.all(list, share, pos, done < n)
				if done == n then
					for _, m in list do
						if small(m) then
							H.push(m, pos, { launch = true })
							m.airUntil = os.clock() + 1.2
						end
					end
				end
				c.say("beat", { at = pos, dir = look, k = done, of = n, radius = ab.range })
			elseif form == "thrusts" then
				local len = ab.range * (0.6 + done * 0.4)
				c.all(H.along(pos, look, len, ab.width), share, pos, done < n)
				c.say("beat", { at = pos, to = pos + look * len, dir = look, k = done, of = n })
			else
				local far = ab.range
				if aim == nil then
					-- (nobody pressed: it turns back to whoever is nearest, or stays where it is. It ran on, away from them)
					local m = nearest(pos, ab.range + 6)
					local mp = m and H.monsterPos(m)
					if mp and V(mp.X - pos.X, 0, mp.Z - pos.Z).Magnitude > 0.5 then
						look = flat(mp - pos)
					elseif not mp then
						far = 0
					end
				end
				local dest = if far > 0 then go(c, pos + look * P.through(pos, look, far, ab.width), look) else pos
				c.all(H.along(pos, look, (dest - pos).Magnitude + 4, ab.width), share, pos, done < n)
				c.say("beat", { at = pos, to = dest, dir = look, k = done, of = n })
			end
			if done < n then
				c.again(ab.window, tostring(done + 1) .. " / " .. n, function(aim2)
					blow(aim2)
				end)
				-- (left alone it finishes by itself: everything still lands, only later)
				c.after(ab.window + 0.05, function()
					if token == mine and done < n then
						blow(nil)
					end
				end)
			else
				c.stopWaiting()
			end
		end
		blow(c.aim)
	end

	function R.called(c, ab, form)
		local done, token = 0, 0
		local n = math.max(2, ab.presses or 3)
		local marks: { any } = {}
		local function fall(at: Vector3, dir: Vector3, k: number)
			if form == "lines" then
				c.all(H.along(at, dir, ab.range, ab.width), 1 / n, at, k > 1)
			else
				c.all(H.monstersIn(at, ab.radius), 1 / n, at, k > 1)
			end
			c.say("fall", { at = at, dir = dir, k = k, radius = ab.radius, to = at + dir * (ab.range or 0) })
		end
		local function call(aim: any)
			done += 1
			token += 1
			local mine, k = token, done
			local pos, look = c.root.Position, toward(c, aim)
			local at = if form == "lines" then pos else H.aimPoint(aim, pos, look, ab.range)
			if form ~= "lines" and aim == nil then
				local m = nearest(pos, ab.range)
				at = (m and H.monsterPos(m)) or at
			end
			c.say("mark", { at = at, dir = look, k = k, radius = ab.radius, width = ab.width, to = at + look * (ab.range or 0) })
			if form == "stones" then
				table.insert(marks, { at, look })
				if k == n then
					c.after(0.55, function()
						for i, x in marks do
							fall(x[1], x[2], i)
						end
					end)
				end
			else
				c.after(0.3, function()
					fall(at, look, k)
				end)
			end
			if done < n then
				c.again(ab.window / (n - 1), "CALL " .. (done + 1), call)
				c.after(ab.window / (n - 1) + 0.05, function()
					if token == mine and done < n then
						call(nil)
					end
				end)
			else
				c.stopWaiting()
			end
		end
		call(c.aim)
	end

	function R.plant(c, ab, form)
		local pos, look = c.root.Position, c.look
		local stuck: { any } = {}
		if form == "ground" then
			local at = c.smartAim(ab.range, ab.radius)
			stuck[1] = { at = at }
			c.say("stick", { at = pos, to = at, radius = ab.radius, left = ab.fuse })
		else
			local n = ab.count or 1
			local skip = {}
			local first = H.nearestAhead(pos, look, ab.range, 0.35)
			for _ = 1, n do
				local m = H.nearestAhead(pos, look, ab.range, 0.35, skip) or first
				if not m then
					break
				end
				skip[m] = true
				table.insert(stuck, { m = m })
				c.hit(m, 0.25 / n, pos, true)
			end
			local at = {}
			for _, s in stuck do
				table.insert(at, s.m)
			end
			c.say("stick", { at = pos, to = pos + look * ab.range, targets = spotsOf(at), left = ab.fuse })
			if #stuck == 0 then
				return
			end
		end
		local over = false
		local function burst(early: boolean)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local ats, taken = {}, {}
			for _, s in stuck do
				local at = s.at or (s.m and s.m.model and s.m.model.PrimaryPart and s.m.model.PrimaryPart.Position)
				if at then
					table.insert(ats, v3t(at))
					local list = H.monstersIn(at, if form == "ground" then ab.radius else ab.splash)
					-- (stood on it: all of it. Caught beside it: two thirds)
					local share = (if form == "ground" then 1 else 0.75 / #stuck) * (if early then 1 else 0.85)
					for _, m in list do
						c.hit(m, share * (if s.m and s.m ~= m then 0.65 else 1), at, taken[m])
						taken[m] = true
					end
				end
			end
			c.say("burst", { targets = ats, at = ats[1] and V(ats[1][1], ats[1][2], ats[1][3]) or pos, radius = if form == "ground" then ab.radius else ab.splash })
		end
		c.again(ab.fuse, "SET OFF", function()
			burst(true)
		end)
		c.after(ab.fuse, function()
			burst(false)
		end)
	end

	function R.boomerang(c, ab, form)
		local pos, look = c.root.Position, c.look
		local at = { pos, pos }
		local dest = pos + look * ab.range
		if form == "twin" then
			-- (they cross where you aim, not at the end of their reach: a boss that stood nearer was between the two)
			local to = c.smartAim(ab.range, ab.width)
			dest = V(to.X, pos.Y, to.Z)
		end
		local span = math.max(1, (dest - pos).Magnitude)
		local out = math.max(0.2, span / ab.speed)
		local back = false
		local t = 0
		local hit: { any } = { {}, {} }
		local side = V(-look.Z, 0, look.X)
		local arms = if form == "twin" then 2 else 1
		c.msg.to = v3t(dest)
		c.say("throw", { at = pos, to = dest, dir = look, time = out, radius = if form == "twin" then span else ab.range })
		if form == "wide" then
			-- (whoever is right in front as it leaves your hand)
			for _, m in H.along(pos, look, ab.range * 0.4, ab.width) do
				hit[1][m] = true
				c.hit(m, 0.5, pos)
			end
		end
		local tick = 0.1
		c.run(out * 2.6 + 1, tick, function()
			t += tick
			local hand = c.root.Position
			if not back and t >= out then
				back = true
				hit = { {}, {} }
				t = 0
			end
			local f = math.min(1, t / out)
			for k = 1, arms do
				local now: Vector3
				if form == "wide" then
					-- (a circle that opens out and closes again)
					local a = (if back then 0.5 + f * 0.5 else f * 0.5) * math.pi * 2
					local r = ab.range * math.sin(math.min(1, (if back then 1 - f * 0.75 else 0.25 + f * 0.75)) * math.pi / 2)
					now = hand + turn(look, a) * r
				else
					local bow = if form == "twin" then (if k == 1 then 1 else -1) * math.sin(f * math.pi) * span * 0.28 else 0
					now = if back then dest:Lerp(hand, f) + side * -bow else pos:Lerp(dest, f) + side * bow
				end
				for _, m in H.monstersIn(now, ab.width) do
					if not hit[k][m] then
						hit[k][m] = true
						c.hit(m, 0.5 / arms, now, back)
					end
				end
				at[k] = now
			end
			if back and f >= 1 then
				c.say("caught", { at = hand })
				return false
			end
			return true
		end)
	end

	-- ══ shots that change on the way ═════════════════════════════════════════
	function R.bounce(c, ab, form)
		local pos, look = c.root.Position, c.look
		local n = ab.bounces
		if form == "ground" then
			local step = ab.range / n
			local struck = {}
			for i = 1, n do
				c.after(0.16 * i, function()
					local at = pos + look * step * i
					local list = H.monstersIn(at, ab.width)
					for _, m in list do
						struck[m] = true
					end
					-- (one it would have hopped clean over is clipped on the way)
					for _, m in H.along(at - look * step, look, step, ab.width * 0.8) do
						if not struck[m] then
							struck[m] = true
							c.hit(m, 0.5, at, true)
						end
					end
					-- (light at first, the last hop twice the first)
					c.all(list, 0.55 + 0.15 * (i - 1), at, false)
					c.say("hop", { at = at, k = i, radius = ab.width })
				end)
			end
			c.say("skip", { at = pos, to = pos + look * ab.range, dir = look, k = n, time = 0.16 * n })
			return
		end
		if form == "home" then
			local count = 0
			local function send(aim: any)
				count += 1
				local here = c.root.Position
				local m = if count == 1 then H.nearestAhead(here, look, ab.range, 0.3) else picked(c, aim, ab.range)
				local mp = (m and H.monsterPos(m)) or (here + toward(c, aim) * ab.range)
				local travel = math.clamp((mp - here).Magnitude / 90, 0.1, 0.45)
				c.say("send", { at = here, to = mp, k = count, time = travel })
				c.after(travel, function()
					if m then
						c.hit(m, 1.1 / n, here, count > 1)
						for _, o in H.monstersIn(mp, ab.splash) do
							if o ~= m then
								c.hit(o, 0.25, mp, true)
							end
						end
						c.say("return", { at = mp, time = 0.5 })
						if count < n then
							local token = count
							c.after(0.3, function()
								c.again(0.65, "SEND IT", send)
								c.after(0.7, function()
									if token == count then
										c.stopWaiting()
									end
								end)
							end)
						end
					end
				end)
			end
			send(c.aim)
			return
		end
		local m = H.nearestAhead(pos, look, ab.range, 0.35)
		local from, k = pos, 0
		local last: any = nil
		c.say("send", { at = pos, to = if m then H.monsterPos(m) else pos + look * ab.range, k = 1, time = 0.2 })
		local function hop()
			local mp = m and H.monsterPos(m)
			if not mp then
				return
			end
			k += 1
			-- (all on one foe comes to the move; spread out, each takes a fair part)
			-- (each hop harder than the last: 1, 1.3, 1.6...)
			c.hit(m, (1 + 0.3 * (k - 1)) / (n + 0.15 * n * (n - 1)) * (if last == m or k == 1 then 1 else 1.3), from, k > 1)
			local nextM = nearest(mp, ab.jump, { [m] = true })
			c.say("hop", { at = mp, to = nextM and H.monsterPos(nextM) or mp + V(0, 6, 0), k = k, time = 0.18 })
			from, last = mp, m
			if k < n then
				m = nextM or m
				c.after(0.2, hop)
			end
		end
		c.after(0.2, hop)
	end

	function R.split(c, ab, form)
		local pos, look = c.root.Position, c.look
		if form == "burst" then
			local at = c.smartAim(ab.range, ab.radius)
			local travel = math.clamp((at - pos).Magnitude / 110, 0.1, 0.5)
			c.say("shot", { at = pos, to = at, time = travel })
			c.after(travel, function()
				c.say("break", { at = at, radius = ab.radius, k = 6 })
				-- six shards: whoever stands near the middle catches three of them
				local took = {}
				for i = 0, 5 do
					local dir = turn(look, i * math.pi / 3)
					for _, m in H.along(at, dir, ab.radius, 2.2) do
						took[m] = (took[m] or 0) + 1
						if took[m] <= 3 then
							c.hit(m, 0.34, at, took[m] > 1)
						end
					end
				end
			end)
			return
		end
		if form == "fork" then
			local len = ab.range / 3
			local tips = { { pos, look } }
			for gen = 1, 3 do
				local at = {}
				for _, x in tips do
					table.insert(at, { x[1], x[2] })
				end
				c.after(0.1 * gen, function()
					local seen = {}
					local lines = {}
					for _, x in at do
						for _, m in H.along(x[1], x[2], len, ab.width) do
							if not seen[m] then
								seen[m] = true
								c.hit(m, 1, x[1])
							end
						end
						table.insert(lines, { v3t(x[1]), v3t(x[1] + x[2] * len) })
					end
					c.say("fork", { at = pos, lines = lines, k = gen })
				end)
				local more = {}
				for _, x in tips do
					local tip = x[1] + x[2] * len
					table.insert(more, { tip, turn(x[2], 0.42) })
					table.insert(more, { tip, turn(x[2], -0.42) })
				end
				tips = more
			end
			return
		end
		local m = H.nearestAhead(pos, look, ab.range, 0.4)
		local mp = m and H.monsterPos(m)
		local at = mp or pos + look * ab.range
		local travel = math.clamp((at - pos).Magnitude / 130, 0.08, 0.5)
		c.say("shot", { at = pos, to = at, time = travel })
		c.after(travel, function()
			local seen = {}
			if m then
				c.hit(m, 1, pos)
				seen[m] = true
			end
			local dir = flat(at - pos)
			local lines = {}
			for i = -1, 1 do
				local d = turn(dir, i * 0.5)
				for _, o in H.along(at, d, ab.splash, 3) do
					if not seen[o] then
						seen[o] = true
						c.hit(o, 0.7, at)
					end
				end
				table.insert(lines, { v3t(at), v3t(at + d * ab.splash) })
			end
			c.say("fork", { at = at, lines = lines, k = 2 })
		end)
	end

	function R.lob(c, ab, form)
		local pos, look = c.root.Position, c.look
		if form == "skip" then
			-- (the first on whoever you aim at, the heaviest of the three: its reach grows with its tier, and the first
			-- landing had grown past a boss that stood in front of you. tests/bar_worth_check)
			local at = c.smartAim(ab.range, ab.radius)
			for i = 1, 3 do
				at += if i == 1 then Vector3.zero else look * ab.range * (0.8 + i * 0.15)
				local here = at
				c.say("mark", { at = here, radius = ab.radius, time = ab.delay * i, k = i })
				c.after(ab.delay * i, function()
					c.all(H.monstersIn(here, ab.radius), 1.15 - i * 0.1, here)
					c.say("land", { at = here, radius = ab.radius, k = i })
				end)
			end
			return
		end
		local at = c.smartAim(ab.range, ab.radius)
		c.say("lob", { at = pos, to = at, time = ab.delay, radius = ab.radius })
		if form == "cluster" then
			-- (they overlap in the middle: further out than they were wide, whoever it was thrown at stood in the gap)
			local r = ab.radius * 0.45
			local took = {}
			for i = 1, 6 do
				local a = i * math.pi / 3 + 0.4
				local here = at + V(math.cos(a), 0, math.sin(a)) * r
				c.after(ab.delay + i * 0.09, function()
					for _, m in H.monstersIn(here, ab.radius * 0.55) do
						took[m] = (took[m] or 0) + 1
						if took[m] <= 3 then
							c.hit(m, 0.34, here, took[m] > 1)
						end
					end
					c.say("land", { at = here, radius = ab.radius * 0.55, k = i })
				end)
			end
			return
		end
		c.after(ab.delay, function()
			for _, m in H.monstersIn(at, ab.radius) do
				local mp = H.monsterPos(m)
				local mid = mp and V(mp.X - at.X, 0, mp.Z - at.Z).Magnitude < ab.radius * 0.45
				c.hit(m, if mid then 1.1 else 0.8, at)
			end
			c.say("land", { at = at, radius = ab.radius, k = 1 })
		end)
	end

	function R.sweep(c, ab, form)
		local ticks = math.max(1, math.floor(ab.duration / ab.tick + 0.5))
		if form ~= "wheel" then
			c.msg.steer = ab.duration
		end
		if form == "wheel" then
			local start = c.look
			local k = 0
			local seen: any = {}
			c.say("lit", { at = c.root.Position, dir = start, time = ab.duration, radius = ab.range, width = ab.width })
			c.run(ab.duration + 0.2, ab.tick * 0.5, function()
				k += 1
				local a = k / (ticks * 2) * math.pi * 2
				for _, back in { 0, 0.26 } do
					for _, m in H.along(c.root.Position, turn(start, a - back), ab.range, ab.width) do
						if not seen[m] then
							seen[m] = true
							c.hit(m, 1, c.root.Position)
						end
					end
				end
				return k < ticks * 2
			end)
			return
		end
		c.say("lit", { at = c.root.Position, dir = c.look, time = ab.duration, radius = ab.range, width = ab.width, arc = ab.arc })
		local k = 0
		local function burn()
			k += 1
			local pos, look = c.root.Position, facing(c)
			local list = {}
			if form == "breath" then
				for _, m in H.monstersIn(pos, ab.range) do
					local mp = H.monsterPos(m)
					if mp and ((mp - pos).Magnitude < 4 or look:Dot(flat(mp - pos)) > ab.arc) then
						table.insert(list, m)
					end
				end
			else
				list = H.along(pos, look, ab.range, ab.width)
			end
			c.all(list, 1 / ticks, pos, k > 1)
			return k < ticks
		end
		c.run(ab.duration + 0.2, ab.tick, burn)
	end

	function R.pulse(c, ab, form)
		local n = ab.beats
		local start, look = c.root.Position, c.look
		local good: { [number]: boolean } = {}
		local t0 = os.clock()
		c.say("beats", { at = start, dir = look, k = n, time = ab.beat, radius = ab.radius, width = ab.width, to = start + look * (ab.range or 0) })
		local function listen()
			c.again(ab.beat * n + 0.2, "ON THE BEAT", function()
				local t = (os.clock() - t0) / ab.beat
				local k = math.floor(t + 0.5)
				if k >= 1 and k <= n and math.abs(t - k) <= 0.36 then
					good[k] = true
				end
				return true
			end)
		end
		listen()
		for k = 1, n do
			-- (heard a moment after the beat, so a press a little late still counts)
			c.after(ab.beat * k + 0.2, function()
				local share = (if good[k] then 1 else 0.7) / n
				local at = if form == "columns" then start + look * ab.range * (k - 0.5) / n else c.root.Position
				c.all(H.monstersIn(at, if form == "columns" then ab.range / n * 0.5 + ab.width * 0.5 else ab.radius * (0.7 + 0.15 * k)), share * (if form == "columns" then 1.6 else 1), at, k > 1)
				c.say("beat", { at = at, k = k, good = good[k], radius = if form == "columns" then ab.width else ab.radius * (0.7 + 0.15 * k) })
				if k == n then
					c.stopWaiting()
				end
			end)
		end
	end

	-- ══ marks, and blows that change ═════════════════════════════════════════
	function R.brand(c, ab, form)
		local pos, look = c.root.Position, c.look
		local m = H.nearestAhead(pos, look, ab.range, 0.3)
		if not m then
			return
		end
		-- (out of a string of three the first stacks are on it already)
		local stacks, counted, over = if c.strung and form == "stacks" then MovePlay.STRUNG.stacks else 0, 0, false
		local jumps = 0
		c.hit(m, 0.15, pos, true)
		c.say("brand", { at = pos, to = H.monsterPos(m), left = ab.duration })
		local cash
		local function pop(share: number)
			local mp = m.model and m.model.PrimaryPart and m.model.PrimaryPart.Position
			if mp then
				if m.hum.Health > 0 then
					c.hit(m, share, c.root.Position)
				end
				for _, o in H.monstersIn(mp, 8) do
					if o ~= m then
						c.hit(o, share * 0.5, mp, true)
					end
				end
				c.say("cash", { at = mp, k = stacks, radius = 8 })
			end
			return mp
		end
		cash = function()
			if over then
				return
			end
			if form == "spreads" then
				local mp = pop(0.6)
				local o = mp and jumps < 3 and nearest(mp, ab.jump, { [m] = true })
				if o then
					jumps += 1
					m = o
					c.say("brand", { at = mp, to = H.monsterPos(o), left = ab.duration })
					return
				end
				over = true
				return
			end
			over = true
			c.stopWaiting()
			if form == "stacks" then
				pop(0.35 + 0.1 * stacks)
			else
				-- a third of what it took meanwhile, never more than the move is worth
				if m.hum.Health > 0 and counted > 0 then
					c.apply(m, math.min(c.dmg * 0.85, counted * 0.3), c.root.Position, 0.85)
					c.say("cash", { at = H.monsterPos(m), k = 5, radius = 5 })
				end
			end
		end
		c.onBlow(ab.duration + 0.5, function(x: any, amount: number, basic: boolean)
			if over then
				return false
			end
			if x ~= m then
				return true
			end
			counted += amount
			if form == "stacks" and basic and stacks < 5 then
				stacks += 1
				c.say("stack", { at = H.monsterPos(m) or c.root.Position, k = stacks })
			elseif form == "spreads" and m.hum.Health <= 0 then
				task.defer(function()
					if c.fine() then
						H.as(c.player, cash)
					end
				end)
			end
			return true
		end)
		if form == "stacks" then
			c.again(ab.duration, "CASH IN", cash)
		end
		c.after(ab.duration, cash)
	end

	function R.stance(c, ab, form)
		local uses, n = ab.uses, 0
		c.say("stance", { at = c.root.Position, left = ab.duration })
		-- (its first comes at once, out of the cast itself, and is one of its uses: a cut that runs down
		-- the street does so when the key goes down, and the blows after it carry the rest)
		local first = c.root.Position
		if form == "wave" then
			c.all(H.along(first, c.look, ab.range, ab.width), 1 / uses, first)
			c.say("wave", { at = first, to = first + c.look * ab.range, dir = c.look })
			n = 1
		elseif form == "blast" then
			local m = H.nearestAhead(first, c.look, 12, 0.2)
			local at = m and H.monsterPos(m) or first + c.look * 4
			c.all(H.monstersIn(at, ab.radius), 3 / uses, at)
			c.say("blast", { at = at, radius = ab.radius })
			n = 3
		else
			local m = H.nearestAhead(first, c.look, 12, 0.2)
			if m then
				c.hit(m, 1 / uses, first)
				c.say(form, { at = H.monsterPos(m) or first, to = first, dir = c.look })
				n = 1
			end
		end
		c.onBlow(ab.duration, function(m: any, _amount: number, basic: boolean)
			if not basic then
				return true
			end
			n += 1
			local pos, look = c.root.Position, facing(c)
			local share = 1 / ab.uses
			if form == "wave" then
				-- (what the blade itself struck doesn't take the wave in full as well)
				for _, o in H.along(pos, look, ab.range, ab.width) do
					c.hit(o, share * (if o == m then 0.7 else 1), pos, true)
				end
				c.say("wave", { at = pos, to = pos + look * ab.range, dir = look })
			elseif form == "echo" then
				c.after(ab.delay, function()
					if m.hum.Health > 0 then
						c.hit(m, share, pos, true)
						c.say("echo", { at = H.monsterPos(m) or pos, dir = look })
					end
				end)
			elseif form == "blast" then
				if n % 3 == 0 then
					local at = H.monsterPos(m) or pos
					c.all(H.monstersIn(at, ab.radius), share * 3, at, true)
					c.say("blast", { at = at, radius = ab.radius })
				end
			else
				local low = 1 - c.h.Health / math.max(1, c.h.MaxHealth)
				c.hit(m, share * 0.6, pos, true)
				c.mend(ab.leech * (1 + 2 * low))
				c.say("leech", { at = H.monsterPos(m) or pos, to = pos })
			end
			-- (three times over at most from the "every third" one: it counts blows, not bursts)
			return n < uses * (if form == "blast" then 1.5 else 1)
		end)
	end

	function R.focus(c, ab, form)
		local f = c.focus or 0
		local pos, look = c.root.Position, c.look
		local k = if f >= 4 then 3 elseif f >= 2 then 2 else 1
		c.msg.stage = k
		if form == "blade" then
			if k == 1 then
				c.all(H.along(pos, look, ab.range * 1.4, 3), 1, pos)
			elseif k == 2 then
				local list = {}
				for _, m in H.monstersIn(pos, ab.range * 1.15) do
					local mp = H.monsterPos(m)
					if mp and ((mp - pos).Magnitude < 4 or look:Dot(flat(mp - pos)) > 0) then
						table.insert(list, m)
					end
				end
				c.all(list, 1, pos)
			else
				c.all(H.monstersIn(pos, ab.radius * 1.3), 1, pos)
			end
			c.say("focus", { at = pos, dir = look, k = k, radius = if k == 3 then ab.radius * 1.3 else ab.range, to = pos + look * ab.range * 1.4 })
			return
		end
		if k < 3 then
			local skip, ends = {}, {}
			for _ = 1, (if k == 1 then 1 else 3) do
				local m = H.nearestAhead(pos, look, ab.range, 0.35, skip)
				if m then
					skip[m] = true
					table.insert(ends, m)
				end
			end
			c.say("focus", { at = pos, dir = look, k = k, targets = spotsOf(ends), to = pos + look * ab.range })
			c.after(0.2, function()
				for _, m in ends do
					c.hit(m, if k == 1 then 1 elseif #ends == 1 then 1 else 0.7, pos)
				end
			end)
		else
			local at = c.smartAim(ab.range, ab.radius)
			c.say("focus", { at = pos, dir = look, k = 3, to = at, radius = ab.radius })
			for i = 1, 4 do
				c.after(0.25 + i * 0.12, function()
					c.all(H.monstersIn(at, ab.radius), 0.25, at, i > 1)
				end)
			end
		end
	end

	-- which way they are moving, against the way they aim: "forward" | "back" | "side" | "still"
	local function stepOf(c: any): (string, Vector3)
		local v = Vector3.zero
		pcall(function()
			v = c.root.AssemblyLinearVelocity
		end)
		local f = V(v.X, 0, v.Z)
		if f.Magnitude < 5 then
			return "still", c.look
		end
		local d = f.Unit:Dot(c.look)
		return if d > 0.5 then "forward" elseif d < -0.5 then "back" else "side", f.Unit
	end
	P.stepOf = stepOf
	function R.facing(c, ab, form)
		local pos, look = c.root.Position, c.look
		local way, dir = stepOf(c)
		c.msg.way = way
		if way == "forward" then
			local dest = go(c, pos + look * P.through(pos, look, ab.range * (if form == "shot" then 0.35 else 1), ab.width), look)
			c.all(H.along(pos, look, if form == "shot" then ab.range else (dest - pos).Magnitude + 5, ab.width), 1, pos)
			c.say("way", { at = pos, to = dest, dir = look, way = way, radius = ab.range })
		elseif way == "back" then
			local dest = go(c, pos - look * 16, look)
			c.say("way", { at = pos, to = dest, dir = look, way = way, radius = ab.range })
			c.after(0.15, function()
				if form == "shot" then
					local m = H.nearestAhead(dest, look, ab.range, 0.3)
					local at = (m and H.monsterPos(m)) or pos
					c.all(H.monstersIn(at, ab.radius), 0.95, at)
				else
					c.all(H.along(dest, look, 16 + ab.range * 1.2, ab.width), 0.95, dest)
				end
			end)
		elseif way == "side" then
			local dest = go(c, pos + dir * 11, look)
			c.say("way", { at = pos, to = dest, dir = look, way = way, radius = ab.radius })
			if form == "shot" then
				for i = 1, 3 do
					c.after(0.12 * i, function()
						local m = H.nearestAhead(c.root.Position, look, ab.range, 0.2)
						if m then
							c.hit(m, 0.34, dest, i > 1)
						end
					end)
				end
			else
				c.all(H.monstersIn(dest, ab.radius * 1.2), 1, dest)
			end
		else
			c.say("way", { at = pos, dir = look, way = way, radius = ab.radius })
			local m = H.nearestAhead(pos, look, if form == "shot" then ab.range else 13, 0.2)
			if m then
				c.after(0.22, function()
					c.hit(m, 1.1, pos)
				end)
			end
		end
	end

	-- how far off the ground they are
	local function heightOf(c: any): number
		local from = c.root.Position
		local ok, hit = pcall(H.under, from)
		if not ok or hit == nil then
			return 0
		end
		return math.max(0, hit - 3)
	end
	function R.height(c, ab, form)
		local pos, look = c.root.Position, c.look
		local up = heightOf(c)
		c.msg.up = math.floor(up)
		if up < 3.5 then
			c.say("spring", { at = pos, dir = look, radius = ab.radius * 0.75 })
			local list = H.monstersIn(pos, ab.radius * 0.75)
			c.all(list, 0.8, pos)
			for _, m in list do
				if small(m) then
					H.push(m, pos, { launch = true })
					m.airUntil = os.clock() + 1.4
				end
			end
			H.tell(c.player, { fx = "playMove", kind = "spring", up = if form == "volley" then 62 else 54 })
			return
		end
		local high = math.min(1, up / 24)
		if form == "slam" then
			local at = pos + look * ab.range * 0.5
			H.tell(c.player, { fx = "playMove", kind = "dive", dir = { look.X, 0, look.Z } })
			c.after(0.14 + high * 0.12, function()
				local here = c.root.Position
				c.all(H.monstersIn(here, ab.radius * (0.8 + high * 0.6)), 1, here)
				c.say("crash", { at = V(here.X, c.floorY, here.Z), radius = ab.radius * (0.8 + high * 0.6) })
			end)
			c.say("dive", { at = pos, to = at })
		else
			local at = c.smartAim(ab.range, ab.radius)
			c.say("shower", { at = pos, to = at, radius = ab.radius })
			for i = 1, 4 do
				c.after(0.1 * i, function()
					c.all(H.monstersIn(at, ab.radius), 0.27, at, i > 1)
				end)
			end
		end
	end

	-- ══ set down, and walked round ═══════════════════════════════════════════
	function R.turret(c, ab, form)
		local pos = c.root.Position
		local at = pos + c.look * 5
		local shots = math.max(1, math.floor(ab.duration / ab.tick))
		c.say("stand", { at = at, left = ab.duration, radius = ab.radius or ab.range })
		local k = 0
		c.run(ab.duration, ab.tick, function()
			k += 1
			if form == "spray" then
				local list = H.monstersIn(at, ab.radius)
				c.all(list, 1.15 / shots, at, k > 1)
				if #list > 0 then
					c.say("beat", { at = at, radius = ab.radius })
				end
			else
				local m = nearest(at, ab.range)
				if m then
					c.hit(m, 1 / shots, at, k > 1)
					c.say("shoot", { at = at, to = H.monsterPos(m) })
				end
				if form == "lantern" and k % 2 == 0 then
					for _, p in H.playersIn(at, ab.radius) do
						H.healPlayer(p, 0.012 + ab.healing * 0.02)
					end
				end
			end
			return true
		end, function()
			c.say("gone", { at = at })
		end)
	end

	function R.trap(c, ab, form)
		local pos, look = c.root.Position, c.look
		local traps = {}
		if form == "snare" then
			traps[1] = c.smartAim(ab.range, 0)
		elseif form == "row" then
			local side = V(-look.Z, 0, look.X)
			for i = 1, ab.count do
				traps[i] = pos + look * ab.range + side * (i - (ab.count + 1) / 2) * ab.radius * 1.5
			end
		else
			traps[1] = pos
			c.say("leave", { at = pos, to = go(c, pos - look * ab.range, look) })
		end
		local ats = {}
		for _, t in traps do
			table.insert(ats, v3t(t))
		end
		c.say("set", { at = traps[1], targets = ats, radius = ab.radius, left = ab.duration, arm = ab.arm })
		local armed = os.clock() + ab.arm
		local bitten = {}
		c.run(ab.duration, 0.15, function()
			if os.clock() < armed then
				return true
			end
			local left = false
			for i, at in traps do
				if at then
					local list = H.monstersIn(at, ab.radius)
					if #list > 0 then
						traps[i] = false :: any
						-- (the second jaws on the same foe find less to bite)
						for _, m in list do
							c.hit(m, if form ~= "row" then 1 elseif bitten[m] then 0.2 else 0.8, at, bitten[m])
							bitten[m] = true
						end
						c.say("snap", { at = at, k = i, radius = ab.radius * 1.2 })
					else
						left = true
					end
				end
			end
			return left
		end, function()
			c.say("gone", { at = pos })
		end)
	end

	-- did a foe step over a line since last looked?
	local function side2(a: Vector3, b: Vector3, p: Vector3): number
		return (b.X - a.X) * (p.Z - a.Z) - (b.Z - a.Z) * (p.X - a.X)
	end
	function R.fence(c, ab, form)
		local pos, look = c.root.Position, c.look
		local posts = {}
		if form == "posts" then
			-- (a guard's line stands before you; any other through whoever you aim at, or a foe that stands never meets it)
			local mid = if ab.slot == "T" then pos + look * ab.range else c.smartAim(ab.range, 0)
			local on = if ab.slot ~= "T" then nearest(mid, 6) else nil
			local mp = on and H.monsterPos(on)
			if mp then
				mid = V(mp.X, mid.Y, mp.Z)
			end
			local side = V(-look.Z, 0, look.X)
			posts = { mid - side * ab.width, mid + side * ab.width }
		else
			local at = c.smartAim(ab.range, ab.radius)
			for i = 0, 2 do
				posts[i + 1] = at + turn(look, i * math.pi * 2 / 3) * ab.radius
			end
		end
		local ats = {}
		for _, p in posts do
			table.insert(ats, v3t(p))
		end
		c.say("stand", { at = posts[1], targets = ats, left = ab.duration })
		local was: any = {}
		local cuts: any = {}
		-- (what stays between three posts is bitten once a second, and the closing takes the rest: whoever
		-- stands still in it all the way has had as much as whoever kept running into the lines)
		local bites, taken, bite: any = 0, {}, form == "triangle"
		local lines = if form == "posts" then { { 1, 2 } } else { { 1, 2 }, { 2, 3 }, { 3, 1 } }
		local mid = Vector3.zero
		for _, p in posts do
			mid += p
		end
		mid /= #posts
		c.run(ab.duration, ab.tick, function(left: number)
			if bite and ab.duration - left >= bites + 0.8 then
				bites += 1
				local seen = 0
				for _, m in H.monstersIn(mid, ab.radius * 0.8) do
					taken[m] = (taken[m] or 0) + 0.07
					c.hit(m, 0.07, mid, true)
					local mp = H.monsterPos(m)
					seen += 1
					if mp and seen <= 4 then
						c.say("cut", { at = mp, k = 0 })
					end
				end
			end
			for _, m in H.monstersIn(mid, ab.radius and ab.radius * 1.3 or ab.width * 1.5) do
				local mp = H.monsterPos(m)
				if mp and (cuts[m] or 0) < 3 then
					for i, l in lines do
						local a, b = posts[l[1]], posts[l[2]]
						local s = side2(a, b, mp)
						local along = (mp - a):Dot((b - a).Unit)
						local near = math.abs(s) / math.max(1, (b - a).Magnitude) < 1.6 + m.def.size
						local key = tostring(i)
						was[m] = was[m] or {}
						local crossed = was[m][key] and was[m][key] * s < 0
						was[m][key] = s
						if (crossed or near) and along > -1 and along < (b - a).Magnitude + 1 then
							cuts[m] = (cuts[m] or 0) + 1
							taken[m] = (taken[m] or 0) + 0.25
							c.hit(m, if form == "posts" then 0.4 else 0.25, a, cuts[m] > 1)
							c.say("cut", { at = mp, k = i })
							break
						end
					end
				end
			end
			return true
		end, function(ok: boolean)
			if ok and form == "triangle" then
				for _, m in H.monstersIn(mid, ab.radius * 0.8) do
					c.hit(m, math.max(0.5, 1.05 - (taken[m] or 0)), mid)
				end
				c.say("close", { at = mid, radius = ab.radius })
			end
			c.say("gone", { at = mid })
		end)
	end

	function R.shatter(c, ab, form)
		local pos, look = c.root.Position, c.look
		local at = pos + look * (if form == "ring" then 0 elseif form == "march" then 3 else ab.range)
		local over = false
		c.say("rise", { at = at, dir = look, width = ab.width, radius = ab.radius, left = ab.duration })
		if form ~= "march" then
			-- (behind it, blows land softer: from the front for a wall, from all round for a ring)
			c.onStruck(ab.duration, function(m: any, amount: number): number
				if over then
					return amount
				end
				local mp = m and H.monsterPos(m)
				local behind = form == "ring" and V(c.root.Position.X - at.X, 0, c.root.Position.Z - at.Z).Magnitude < ab.radius
				if form == "front" and mp then
					local me = (c.root.Position - at):Dot(look)
					behind = me < 1 and (mp - at):Dot(look) > -1 and (c.root.Position - at).Magnitude < 24
				end
				return if behind then amount * 0.5 else amount
			end)
		end
		local spot = at
		local function smash()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			if form == "ring" then
				c.all(H.monstersIn(at, ab.reach * 0.8), 1, at)
			else
				local seen = {}
				-- (a wall that stands: whoever got to this side of it is caught too)
				local from = if form == "march" then spot else spot - look * math.max(0, ab.range - 1)
				local far = if form == "march" then ab.reach * 0.6 else ab.reach + math.max(0, ab.range - 1)
				for i = -1, 1 do
					for _, m in H.along(from, turn(look, i * 0.3), far, ab.width * 0.4) do
						if not seen[m] then
							seen[m] = true
							c.hit(m, if form == "march" then 0.6 else 1, spot)
						end
					end
				end
			end
			c.say("smash", { at = spot, dir = look, radius = ab.reach })
		end
		if form == "march" then
			local touched = {}
			local walked = 0
			c.run(ab.duration, 0.15, function()
				if over then
					return false
				end
				local step = ab.reach / (2.4 / 0.15)
				walked += step
				spot += look * step
				for _, m in H.monstersIn(spot, ab.width) do
					local mp = H.monsterPos(m)
					local ahead = mp and (mp - spot):Dot(look)
					if ahead and math.abs(ahead) < 3.5 + m.def.size then
						if not touched[m] then
							touched[m] = true
							c.hit(m, 0.4, spot, true)
						end
						put(m, mp + look * step * 1.1)
					end
				end
				c.say("walk", { at = spot, dir = look })
				return walked < ab.reach
			end, function(ok: boolean)
				if ok then
					smash()
				end
			end)
		else
			c.after(ab.duration, function()
				smash()
			end)
		end
		c.again(ab.duration, "BREAK IT", function()
			smash()
		end)
	end

	function R.roller(c, ab, form)
		local pos, look = c.root.Position, c.look
		local reach = ab.range
		if form == "wheel" then
			reach = math.clamp((c.smartAim(ab.range, 6) - pos).Magnitude, 6, ab.range)
		end
		local gone, speed = 0, ab.speed
		local seen, n = {}, 0
		local spun = 0
		local at = pos
		c.say("roll", { at = pos, to = pos + look * reach, dir = look, time = reach / speed, width = ab.width, left = ab.duration })
		c.run(reach / speed + (ab.duration or 0) + 1, ab.tick, function()
			if gone < reach then
				local step = math.min(reach - gone, speed * ab.tick)
				gone += step
				at += look * step
				for _, m in H.monstersIn(at, ab.width) do
					if not seen[m] then
						seen[m] = true
						n += 1
						c.hit(m, if form == "boulder" then math.min(1.2, 0.85 + 0.1 * n) elseif form == "wheel" then 0.45 else 1, at - look * 3)
					end
					if form == "tide" then
						local mp = H.monsterPos(m)
						if mp then
							put(m, mp + look * step)
						end
					end
				end
				return true
			end
			if form ~= "wheel" then
				return false
			end
			spun += ab.tick
			if spun % 0.45 < ab.tick then
				c.all(H.monstersIn(at, ab.width * 1.15), 0.6 * 0.45 / ab.duration * 1.1, at, true)
			end
			return spun < ab.duration
		end, function()
			c.say("gone", { at = at, radius = ab.width })
		end)
	end

	function R.loose(c, ab, form)
		local left = 0.4 -- (of the move, while they circle; the rest is in the throw)
		local over = false
		local function throw(aim: any, early: boolean)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local pos = c.root.Position
			local look = toward(c, aim)
			local share = 0.6 + (if early then math.max(0, left) * 0.6 else 0)
			if form == "one" then
				local m = picked(c, aim, ab.range) or nearest(pos, ab.range)
				local mp = m and H.monsterPos(m)
				c.say("loose", { at = pos, to = mp or pos + look * ab.range, k = ab.count })
				if m then
					for i = 1, ab.count do
						c.after(0.12 + i * 0.07, function()
							c.hit(m, share / ab.count, pos, i > 1)
						end)
					end
				end
			elseif form == "out" then
				c.say("loose", { at = pos, dir = look, k = ab.count * 2, radius = ab.range })
				local seen = {}
				for i = 0, ab.count * 2 - 1 do
					for _, m in H.along(pos, turn(look, i * math.pi / ab.count), ab.range, 3) do
						if not seen[m] then
							seen[m] = true
							c.hit(m, share, pos)
						end
					end
				end
			else
				local at = H.aimPoint(aim, pos, look, ab.range)
				local m = nearest(at, 10) or (aim == nil and nearest(pos, ab.range))
				at = (m and H.monsterPos(m)) or at
				c.say("loose", { at = pos, to = at, k = ab.count, radius = ab.splash })
				c.after(0.5, function()
					c.all(H.monstersIn(at, ab.splash), share, at)
				end)
			end
		end
		c.say("circle", { at = c.root.Position, left = ab.duration, k = ab.count, radius = ab.radius })
		local each = 0.4 / (ab.duration / ab.tick)
		c.run(ab.duration, ab.tick, function()
			if over then
				return false
			end
			c.all(H.monstersIn(c.root.Position, ab.radius), each, nil, true)
			left -= each
			return true
		end, function(ok: boolean)
			if ok and not over then
				throw(nil, false)
			end
		end)
		c.again(ab.duration, "LOOSE", function(aim)
			throw(aim, true)
		end)
	end

	-- ══ hands on the foe ═════════════════════════════════════════════════════
	function R.hook(c, ab, form)
		local pos, look = c.root.Position, c.look
		if form == "swing" then
			local at = c.smartAim(ab.range, ab.radius)
			c.say("line", { at = pos, to = at, time = 0.25 })
			local dest = go(c, at, at - pos)
			c.all(H.monstersIn(dest, ab.radius), 1, dest)
			c.say("land", { at = dest, radius = ab.radius })
			return
		end
		local m = H.nearestAhead(pos, look, ab.range, 0.45)
		local mp = m and H.monsterPos(m)
		c.say("line", { at = pos, to = mp or pos + look * ab.range, time = 0.25 })
		if not mp then
			return
		end
		local dir = flat(mp - pos)
		local gap = 4 + m.def.size * 2
		if form == "from" and small(m) then
			put(m, pos + dir * gap)
			H.stun(m, 0.5)
		else
			go(c, mp - dir * gap, dir)
		end
		c.hit(m, 1, pos)
		c.say("land", { at = if form == "from" and small(m) then pos + dir * gap else mp, radius = 6 })
	end

	function R.seize(c, ab, form)
		local pos, look = c.root.Position, c.look
		local m = H.nearestAhead(pos, look, ab.range, 0)
		local mp = m and H.monsterPos(m)
		if not mp then
			c.say("miss", { at = pos, dir = look })
			return
		end
		local light = small(m)
		if form == "throw" then
			local at = H.aimPoint(c.aim, pos, look, 34)
			c.hit(m, 0.45, pos)
			if light then
				H.stun(m, 0.9)
				put(m, at)
				at = H.monsterPos(m) or at
			else
				-- (too big to throw: you throw yourself off it, and it staggers)
				at = mp
			end
			c.say("throw", { at = mp, to = at, time = 0.3, radius = ab.radius })
			c.after(0.3, function()
				for _, o in H.monstersIn(at, ab.radius) do
					c.hit(o, if o == m then 0.55 else 0.8, at, o == m)
				end
			end)
		elseif form == "slam" then
			H.stun(m, 0.8)
			c.say("lift", { at = pos, to = mp, time = 0.55 })
			if light then
				H.push(m, pos, { launch = true })
				m.airUntil = os.clock() + 1.2
			end
			c.after(0.55, function()
				local at = H.monsterPos(m) or mp
				c.hit(m, 1, at)
				for _, o in H.monstersIn(at, ab.radius) do
					if o ~= m then
						c.hit(o, 0.6, at)
					end
				end
				c.say("slam", { at = V(at.X, c.floorY, at.Z), radius = ab.radius })
			end)
		else
			local over = false
			c.hit(m, 0.35, pos)
			H.stun(m, if light then ab.duration else 0.5)
			c.say("hold", { at = pos, to = mp, left = ab.duration })
			c.onStruck(ab.duration, function(_: any, amount: number): number
				return if over then amount else amount * 0.45
			end)
			local function shove()
				if over then
					return
				end
				over = true
				c.stopWaiting()
				local at, dir = c.root.Position, facing(c)
				local here = at + dir * 6
				for _, o in H.monstersIn(here, ab.radius) do
					c.hit(o, if o == m then 0.65 else 0.55, at)
					H.push(o, at, { knock = 60 })
				end
				c.say("shove", { at = here, dir = dir, radius = ab.radius })
			end
			if light then
				c.run(ab.duration, 0.1, function()
					if over then
						return false
					end
					put(m, c.root.Position + facing(c) * 4.5)
					return m.hum.Health > 0
				end)
			end
			c.again(ab.duration, "SHOVE", shove)
			c.after(ab.duration, shove)
		end
	end

	function R.tether(c, ab, form)
		local pos, look = c.root.Position, c.look
		local m = H.nearestAhead(pos, look, ab.range, 0.3)
		local mp = m and H.monsterPos(m)
		if not mp then
			return
		end
		local ticks = ab.duration / ab.tick
		if form == "pair" then
			local o = nearest(mp, ab.jump, { [m] = true })
			c.say("tie", { at = mp, to = if o then H.monsterPos(o) else mp, left = ab.duration })
			c.hit(m, 0.3, pos)
			if o then
				c.hit(o, 0.3, pos)
			end
			local busy = false
			c.onBlow(ab.duration, function(x: any, amount: number)
				local other = if x == m then o elseif x == o then m else nil
				if other and not busy and other.hum.Health > 0 then
					busy = true
					c.apply(other, math.min(c.dmg * 0.12, amount * 0.35), H.monsterPos(x) or pos, 0.12, true)
					busy = false
				end
				return true
			end)
			c.after(ab.duration, function()
				local a, b = H.monsterPos(m), o and H.monsterPos(o)
				if a and b then
					local mid = (a + b) / 2
					put(m, mid + flat(a - b) * 2)
					put(o, mid - flat(a - b) * 2)
					c.hit(m, 0.45, mid)
					c.hit(o, 0.45, mid)
					c.say("meet", { at = mid, radius = 6 })
				elseif a then
					c.hit(m, 0.7, a)
					c.say("meet", { at = a, radius = 5 })
				end
			end)
			return
		end
		if form == "leash" then
			local peg = mp
			c.say("peg", { at = peg, to = mp, left = ab.duration, radius = ab.leash })
			c.hit(m, 0.3, pos)
			local pulled = 0
			c.run(ab.duration, ab.tick, function()
				local at = H.monsterPos(m)
				if not at then
					return false
				end
				local off = V(at.X - peg.X, 0, at.Z - peg.Z)
				local tight = off.Magnitude > ab.leash * 0.6
				-- (a slack line does little: draw it away from the peg)
				c.hit(m, (if tight then 0.7 else 0.28) / ticks, peg, true)
				if off.Magnitude > ab.leash then
					put(m, peg + off.Unit * ab.leash * 0.95)
					if not small(m) then
						H.slow(m, 0.35, 0.6)
					end
					pulled += 1
				end
				return true
			end, function()
				c.say("gone", { at = peg })
			end)
			return
		end
		local over = false
		c.hit(m, 0.3, pos, true)
		c.say("tie", { at = pos, to = mp, left = ab.duration })
		H.slow(m, 0.7, ab.duration)
		local function haul()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local here, at = c.root.Position, H.monsterPos(m)
			if at and (at - here).Magnitude < ab.range * 1.6 then
				local dir = flat(at - here)
				if small(m) then
					put(m, here + dir * (4 + m.def.size * 2))
				end
				H.stun(m, 0.5)
				c.hit(m, 0.75, here)
				c.say("meet", { at = here + dir * 5, to = at, radius = 6 })
			end
			c.say("gone", { at = here })
		end
		c.again(ab.duration, "HAUL", haul)
		c.after(ab.duration, haul)
	end

	function R.drain(c, ab, form)
		local pos = c.root.Position
		local ticks = math.floor(ab.duration / ab.tick + 0.5)
		if form == "all" then
			c.say("drink", { at = pos, left = ab.duration, radius = ab.radius })
			local k = 0
			c.run(ab.duration + 0.2, ab.tick, function()
				k += 1
				local here = c.root.Position
				local list = H.monstersIn(here, ab.radius)
				c.all(list, 1 / ticks, here, k > 1)
				if #list > 0 then
					c.mend(ab.leech * math.min(1.6, 0.5 + #list * 0.25))
					c.say("sip", { at = here, targets = spotsOf(list) })
				end
				return k < ticks
			end)
			return
		end
		local m = H.nearestAhead(pos, c.look, ab.range, 0.2)
		if not m then
			return
		end
		local k = 0
		c.say("latch", { at = pos, to = H.monsterPos(m), left = ab.duration, radius = ab.range })
		c.run(ab.duration + 0.2, ab.tick, function()
			k += 1
			local mp = H.monsterPos(m)
			if not mp or (mp - c.root.Position).Magnitude > ab.range * 1.25 + m.def.size * 2 then
				return false
			end
			-- (it draws harder the longer it holds)
			c.hit(m, 2 * k / (ticks * (ticks + 1)), c.root.Position, k > 1)
			c.mend(ab.leech)
			c.say("sip", { at = c.root.Position, targets = spotsOf({ m }) })
			return k < ticks
		end, function()
			c.say("gone", { at = c.root.Position })
		end)
	end

	function R.link(c, ab, _form)
		local pos, look = c.root.Position, c.look
		local set, list, skip = {}, {}, {}
		local m = H.nearestAhead(pos, look, ab.range, 0.3)
		while m and #list < 1 + ab.chains do
			table.insert(list, m)
			set[m], skip[m] = true, true
			m = nearest(H.monsterPos(m) :: Vector3, ab.jump, skip)
		end
		if #list == 0 then
			return
		end
		c.all(list, 0.45, pos)
		c.say("web", { at = pos, targets = spotsOf(list), left = ab.duration })
		local pool, busy = 0.9, false
		c.onBlow(ab.duration, function(x: any, amount: number)
			if set[x] and not busy and pool > 0 then
				busy = true
				for _, o in list do
					if o ~= x and o.hum.Health > 0 then
						c.apply(o, math.min(c.dmg * 0.15, amount * 0.3), H.monsterPos(x) or pos, 0.15, true)
					end
				end
				pool -= 0.05
				busy = false
			end
			return pool > 0
		end)
	end

	function R.swap(c, ab, form)
		local pos, look = c.root.Position, c.look
		if form == "double" then
			local used = false
			local dest = go(c, pos + look * P.through(pos, look, ab.range), look)
			c.say("double", { at = pos, to = dest, left = ab.duration })
			c.all(H.monstersIn(pos, ab.radius), 0.35, pos)
			c.again(ab.duration, "CHANGE", function()
				if used then
					return
				end
				used = true
				local here = c.root.Position
				if (here - pos).Magnitude < 90 then
					c.ch:PivotTo(CFrame.lookAt(pos, pos + facing(c)))
					c.all(H.monstersIn(here, ab.radius), 0.65, here)
					c.say("change", { at = here, to = pos, radius = ab.radius })
				end
			end)
			c.after(ab.duration, function()
				if not used then
					used = true
					c.all(H.monstersIn(pos, ab.radius), 0.55, pos)
					c.say("gone", { at = pos, radius = ab.radius })
				end
				c.stopWaiting()
			end)
			return
		end
		local m = H.nearestAhead(pos, look, ab.range, 0.4)
		local mp = m and H.monsterPos(m)
		if not mp then
			c.say("change", { at = pos, to = go(c, pos + look * ab.range * 0.6, look) })
			return
		end
		if small(m) then
			local here = pos
			go(c, mp, look)
			put(m, here)
			-- (turned round to look at what you left behind)
			local at = c.root.Position
			c.ch:PivotTo(CFrame.lookAt(at, at + flat(here - at)))
		else
			go(c, mp + look * (3 + m.def.size * 2), -look)
		end
		H.stun(m, 0.6)
		c.hit(m, 1, pos)
		for _, o in H.monstersIn(c.root.Position, ab.radius) do
			if o ~= m then
				c.hit(o, 0.6, nil)
			end
		end
		c.say("change", { at = pos, to = mp, radius = ab.radius })
	end

	-- ══ copies and things left behind ════════════════════════════════════════
	function R.echo(c, ab, form)
		local pos, look = c.root.Position, c.look
		local function arc(at: Vector3, dir: Vector3): { any }
			local list = {}
			for _, m in H.monstersIn(at, ab.range) do
				local mp = H.monsterPos(m)
				if mp and ((mp - at).Magnitude < 4 or dir:Dot(flat(mp - at)) > (ab.arc or 0.1)) then
					table.insert(list, m)
				end
			end
			return list
		end
		if form == "shade" then
			c.all(arc(pos, look), 0.4, pos)
			c.say("strike", { at = pos, dir = look, radius = ab.range, k = 0 })
			for i = 1, ab.copies do
				c.after(ab.gap * i, function()
					local at, dir = c.root.Position, facing(c)
					c.all(arc(at, dir), 0.6 / ab.copies, at, true)
					c.say("strike", { at = at, dir = dir, radius = ab.range, k = i })
				end)
			end
			return
		end
		local m = H.nearestAhead(pos, look, ab.range, 0.2)
		local mp = m and H.monsterPos(m)
		if not mp then
			c.say("strike", { at = pos, dir = look, radius = ab.range, k = 0 })
			return
		end
		if form == "mirror" then
			c.hit(m, 0.5, pos)
			local far = mp + flat(mp - pos) * (5 + m.def.size * 2)
			c.say("strike", { at = pos, dir = look, radius = 8, k = 0 })
			c.say("double", { at = far, to = mp, time = 0.35 })
			c.after(0.35, function()
				local at = H.monsterPos(m) or mp
				c.hit(m, 0.5, far, true)
				for _, o in H.monstersIn(at, ab.radius) do
					if o ~= m then
						c.hit(o, 0.5, far)
					end
				end
				c.say("strike", { at = far, dir = flat(mp - far), radius = 8, k = 1 })
			end)
			return
		end
		for i = 1, ab.copies do
			local from = mp + turn(look, i * math.pi * 2 / ab.copies + 0.5) * (6 + m.def.size * 2)
			c.say("double", { at = from, to = mp, time = ab.gap * i })
			c.after(ab.gap * i + 0.1, function()
				local at = H.monsterPos(m)
				if at then
					c.hit(m, 1 / ab.copies, from, i > 1)
					c.say("strike", { at = from, dir = flat(at - from), radius = 7, k = i })
				end
			end)
		end
	end

	-- foes go for a double instead of the Hunter
	local function lure(at: Vector3, radius: number, seconds: number)
		for _, m in H.monstersIn(at, radius) do
			if not m.rival and not m.boss then
				H.lure(m, at, seconds)
			end
		end
	end
	function R.decoy(c, ab, form)
		local pos, look = c.root.Position, c.look
		if form == "burst" then
			local dest = go(c, pos - look * ab.range, look)
			c.say("double", { at = pos, to = dest, left = ab.duration })
			lure(pos, ab.radius * 2, ab.duration)
			c.after(ab.duration, function()
				c.all(H.monstersIn(pos, ab.radius), 1, pos)
				c.say("burst", { at = pos, radius = ab.radius })
			end)
			return
		end
		local at = c.smartAim(ab.range, 3)
		c.say("double", { at = at, left = ab.duration, radius = ab.radius })
		c.all(H.monstersIn(at, ab.radius * 0.5), 0.4, at)
		c.run(ab.duration, 0.5, function()
			lure(at, ab.radius, 0.8)
			return true
		end, function()
			c.all(H.monstersIn(at, ab.radius * 0.45), 0.6, at)
			c.say("burst", { at = at, radius = ab.radius * 0.45 })
		end)
	end

	function R.trail(c, ab, form)
		H.addBuff(c.player, { speed = ab.speed }, ab.duration)
		c.say("run", { at = c.root.Position, left = ab.duration })
		local spots: { any } = {}
		local last = c.root.Position
		local struck: any, total: any = {}, {}
		c.run(ab.duration + ab.stays, ab.tick, function(left: number)
			local now = os.clock()
			local here = c.root.Position
			local gap = if form == "fire" then 4 else 8
			if left > ab.stays and ((here - last).Magnitude >= gap or #spots == 0) then
				last = here
				table.insert(spots, { at = here, untilT = now + ab.stays })
				c.say("drop", { at = here, radius = ab.radius, left = ab.stays, k = #spots })
			end
			for i = #spots, 1, -1 do
				local s = spots[i]
				if form == "fire" then
					for _, m in H.monstersIn(s.at, ab.radius) do
						if (struck[m] or 0) <= now then
							struck[m] = now + 0.5
							total[m] = (total[m] or 0) + 0.17
							if total[m] <= 1.1 then
								c.hit(m, 0.17, s.at, true)
							end
						end
					end
				elseif now >= s.untilT then
					for _, m in H.monstersIn(s.at, ab.radius) do
						total[m] = (total[m] or 0) + 0.45
						if total[m] <= 1.2 then
							c.hit(m, 0.45, s.at)
						end
					end
					c.say("burst", { at = s.at, radius = ab.radius })
				end
				if now >= s.untilT then
					table.remove(spots, i)
				end
			end
			return true
		end)
	end

	function R.anchor(c, ab, form)
		local pos, look = c.root.Position, c.look
		local had = c.h.Health
		local dest = pos
		if ab.range > 0 then
			dest = go(c, pos + look * P.through(pos, look, ab.range, ab.width), look)
			if form == "line" then
				c.all(H.along(pos, look, (dest - pos).Magnitude, ab.width), 0.45, pos)
			end
		end
		c.say("anchor", { at = pos, to = dest, left = ab.duration })
		local used = false
		c.again(ab.duration, "RETURN", function()
			if used then
				return
			end
			used = true
			local here = c.root.Position
			local off = V(pos.X - here.X, 0, pos.Z - here.Z)
			if off.Magnitude > 110 then
				return
			end
			c.ch:PivotTo(CFrame.lookAt(pos, pos + (if off.Magnitude > 1 then -off.Unit else facing(c))))
			if form == "line" then
				if off.Magnitude > 1 then
					c.all(H.along(here, off.Unit, off.Magnitude, ab.width), 0.55, here)
				end
			elseif form == "burst" then
				c.all(H.monstersIn(pos, ab.radius), 1, pos)
			else
				c.all(H.monstersIn(pos, ab.radius), 0.8, pos)
				local lost = math.max(0, had - c.h.Health) / math.max(1, c.h.MaxHealth)
				c.mend(math.min(ab.restore, lost))
			end
			c.say("snap", { at = here, to = pos, radius = ab.radius })
		end)
		c.after(ab.duration, function()
			if not used then
				used = true
				c.stopWaiting()
				if form ~= "line" then
					c.all(H.monstersIn(pos, ab.radius), 0.6, pos)
				end
				c.say("gone", { at = pos, radius = ab.radius })
			end
		end)
	end

	-- ══ going places ═════════════════════════════════════════════════════════
	function R.ride(c, ab, form)
		H.addBuff(c.player, { speed = ab.speed / 16 }, ab.duration)
		H.tell(c.player, { fx = "playMove", kind = "ride", time = ab.duration, hold = form == "bull" })
		c.say("ride", { at = c.root.Position, dir = c.look, left = ab.duration, width = ab.width })
		local seen = {}
		local over = false
		local e: any
		local function crash()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = c.root.Position + facing(c) * 4
			c.all(H.monstersIn(at, ab.radius), 0.65, c.root.Position)
			c.say("crash", { at = at, radius = ab.radius })
			H.tell(c.player, { fx = "playMove", kind = "stop" })
			H.addBuff(c.player, { speed = 1 }, 0.1)
		end
		e = c.run(ab.duration, ab.tick, function()
			if over then
				return false
			end
			local pos, dir = c.root.Position, facing(c)
			for _, m in H.monstersIn(pos + dir * 3, ab.width) do
				if not seen[m] then
					seen[m] = true
					c.hit(m, if form == "bull" then 0.35 else 1, pos)
					if form == "bull" and not small(m) then
						crash()
						return false
					end
				end
				if form == "wave" then
					put(m, pos + dir * 6)
				end
			end
			return true
		end, function(ok: boolean)
			if ok and form == "bull" then
				crash()
			end
			c.say("gone", { at = c.root.Position })
		end)
		if form == "bull" then
			c.again(ab.duration, "CRASH", crash)
		end
	end

	function R.flow(c, ab, form)
		local n = ab.presses
		local done = 0
		local last: any = nil
		local function leap(aim: any)
			done += 1
			local pos = c.root.Position
			local look = if done == 1 then c.look else toward(c, aim)
			local landed = false
			if form == "three" then
				local dest = go(c, pos + look * P.through(pos, look, ab.range, ab.width), look)
				local list = H.along(pos, look, (dest - pos).Magnitude + 3, ab.width)
				c.all(list, if done == 1 then 0.4 else 0.6 / (n - 1), pos, done > 1)
				landed = #list > 0
				c.say("dash", { at = pos, to = dest, dir = look, k = done })
			else
				local at = H.aimPoint(aim, pos, look, ab.range)
				local skip = if last then { [last] = true } else nil
				local m = nearest(at, 8, skip) or nearest(pos + look * 8, ab.range * 0.7, skip) or (last and last.hum.Health > 0 and nearest(pos, ab.range)) or nil
				local mp = m and H.monsterPos(m)
				if mp then
					local dir = flat(mp - pos)
					go(c, mp + dir * (3 + m.def.size * 2), -dir)
					c.hit(m, if done == 1 then 0.4 else 0.6 / (n - 1), pos, done > 1)
					landed = true
					last = m
					c.say("dash", { at = pos, to = mp, dir = dir, k = done })
				else
					c.say("dash", { at = pos, to = go(c, pos + look * 10, look), dir = look, k = done })
				end
			end
			if landed and done < n then
				c.again(ab.window, "AGAIN", leap)
			else
				c.stopWaiting()
			end
		end
		leap(c.aim)
	end

	function R.veil(c, ab, form)
		local w = H.walking[c.player]
		local pos = c.root.Position
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + ab.duration)
		end
		if form == "smoke" then
			H.addBuff(c.player, { speed = ab.speed }, ab.duration)
			c.say("under", { at = pos, time = ab.duration })
		else
			local at = c.smartAim(ab.range, ab.radius)
			c.say("under", { at = pos, to = at, time = ab.duration, radius = ab.radius })
			c.after(ab.duration * 0.6, function()
				go(c, at, at - pos)
			end)
		end
		c.after(ab.duration, function()
			local here = c.root.Position
			c.all(H.monstersIn(here, ab.radius), 1, here)
			c.say("out", { at = here, radius = ab.radius })
		end)
	end

	function R.skyfall(c, ab, form)
		local w = H.walking[c.player]
		local pos = c.root.Position
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + ab.duration + 0.1)
		end
		H.tell(c.player, { fx = "playMove", kind = "sky", time = ab.duration })
		c.say("up", { at = pos, time = ab.duration, radius = ab.radius })
		if form == "volley" then
			local at = c.smartAim(ab.range, ab.radius)
			for i = 1, 5 do
				c.after(ab.duration * i / 6 + 0.1, function()
					c.all(H.monstersIn(at, ab.radius), 0.2, at, i > 1)
					c.say("shower", { at = c.root.Position, to = at, radius = ab.radius, k = i })
				end)
			end
			return
		end
		c.msg.steer = ab.duration
		-- (the ring starts where they aimed, and goes where they turn. With no aim at all, a phone with
		-- nobody locked, it starts over the foe ahead)
		local start = if c.aim then H.aimPoint(c.aim, pos, c.look, ab.range) else c.smartAim(ab.range, ab.radius)
		local far = (start - pos).Magnitude
		local way0, face0 = if far > 1 then flat(start - pos) else c.look, facing(c)
		local turned = false
		local at = pos + way0 * far
		c.run(ab.duration, 0.1, function()
			local face = facing(c)
			turned = turned or c.aim ~= nil or face:Dot(face0) < 0.985
			at = pos + (if turned then face else way0) * far
			c.say("ring", { at = V(at.X, c.floorY, at.Z), radius = ab.radius })
			return true
		end, function(ok: boolean)
			if ok then
				local here = c.root.Position
				local low = V(here.X, pos.Y, here.Z)
				local off = V(at.X - low.X, 0, at.Z - low.Z)
				local d = if off.Magnitude > 0.5 then H.clearDistance(low, off.Unit, off.Magnitude) else 0
				local dest = if d > 0 then low + off.Unit * d else low
				P.land(c, dest, facing(c))
				c.all(H.monstersIn(dest, ab.radius), 1, dest)
				c.say("crash", { at = V(dest.X, c.floorY, dest.Z), radius = ab.radius })
			end
		end)
	end

	function R.gates(c, ab, _form)
		local pos, look = c.root.Position, c.look
		local far = pos + look * H.clearDistance(pos, look, math.clamp((H.aimPoint(c.aim, pos, look, ab.range) - pos).Magnitude, 12, ab.range))
		local a, b = pos + look * 5, far
		c.say("doors", { at = a, to = b, left = ab.duration, radius = ab.radius })
		local ready: any = {}
		local hurtAt: any = {}
		c.run(ab.duration, ab.tick, function()
			local now = os.clock()
			for i, at in { a, b } do
				local other = if i == 1 then b else a
				for _, p in H.playersIn(at, ab.radius) do
					if (ready[p.player] or 0) <= now then
						ready[p.player] = now + 1.6
						local och = p.root.Parent
						och:PivotTo(CFrame.lookAt(other, other + flat(p.root.CFrame.LookVector)))
						c.say("through", { at = at, to = other })
					end
				end
				for _, m in H.monstersIn(at, ab.radius) do
					if (hurtAt[m] or 0) <= now then
						hurtAt[m] = now + 1.5
						c.hit(m, 0.5, at)
						if small(m) then
							put(m, at + turn(look, rng:NextNumber(0, 6.2)) * 12)
						end
					end
				end
			end
			return true
		end, function()
			c.say("gone", { at = a, to = b })
		end)
	end

	-- ══ keeping your feet ════════════════════════════════════════════════════
	function R.riposte(c, ab, form)
		c.say("set", { at = c.root.Position, left = ab.duration })
		if form == "store" then
			local kept, over = 0, false
			local worth = c.h.MaxHealth
			c.onStruck(ab.duration, function(_: any, amount: number): number
				if over then
					return amount
				end
				kept += amount
				c.say("took", { at = c.root.Position, k = math.min(5, math.floor(kept / math.max(1, worth) * 12)) })
				return amount * 0.5
			end)
			local function give()
				if over then
					return
				end
				over = true
				c.stopWaiting()
				-- (struck for a fifth of their Health, it all comes back; never struck, half)
				local share = 0.5 + 0.5 * math.min(1, kept / math.max(1, worth * 0.2))
				local at = c.root.Position
				c.all(H.monstersIn(at, ab.radius), share, at)
				c.say("give", { at = at, radius = ab.radius, k = math.floor(share * 5) })
			end
			c.again(ab.duration, "GIVE BACK", give)
			c.after(ab.duration, give)
			return
		end
		local used = false
		c.onStruck(ab.duration, function(m: any, amount: number): number
			if used or not m then
				return amount
			end
			used = true
			local mp = H.monsterPos(m)
			if mp then
				task.defer(function()
					if not c.fine() then
						return
					end
					H.as(c.player, function()
						local here = c.root.Position
						if form == "vanish" then
							local dir = flat(mp - here)
							go(c, mp + dir * (3 + m.def.size * 2), -dir)
						end
						H.stun(m, 0.7)
						c.hit(m, 1, here)
						for _, o in H.monstersIn(if form == "vanish" then mp else here, ab.radius) do
							if o ~= m then
								c.hit(o, 0.55, here)
							end
						end
						c.say("answer", { at = here, to = mp, radius = ab.radius })
					end)
				end)
			end
			return 0
		end)
		c.after(ab.duration, function()
			if not used then
				used = true
				-- (nobody came: a plain cut, for what is left of it)
				local at, look = c.root.Position, facing(c)
				local m = H.nearestAhead(at, look, 12, 0)
				if m then
					c.hit(m, 0.45, at)
				end
				c.say("spent", { at = at, dir = look })
			end
		end)
	end

	function R.shell(c, ab, form)
		local full = c.h.MaxHealth * ab.soak
		local left, over = full, false
		c.say("shell", { at = c.root.Position, left = ab.duration })
		local function finish(broken: boolean)
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local at = c.root.Position
			local took = 1 - left / math.max(1, full)
			if form == "burst" then
				c.all(H.monstersIn(at, ab.radius), 0.5 + 0.5 * took, at)
				c.say("burst", { at = at, radius = ab.radius, k = math.floor(1 + took * 4) })
			else
				c.all(H.monstersIn(at, ab.radius), 1, at)
				c.mend(math.max(0, left / math.max(1, full)) * ab.soak * 0.55)
				c.say("mend", { at = at })
			end
			local _ = broken
		end
		c.onStruck(ab.duration, function(_: any, amount: number): number
			if over then
				return amount
			end
			local soaked = math.min(left, amount)
			left -= soaked
			c.say("took", { at = c.root.Position, k = math.floor((1 - left / math.max(1, full)) * 5) })
			if left <= 0 then
				task.defer(function()
					if c.fine() then
						H.as(c.player, finish, true)
					end
				end)
			end
			return amount - soaked
		end)
		c.again(ab.duration, if form == "burst" then "BURST" else "MEND", function()
			finish(false)
		end)
		c.after(ab.duration, function()
			finish(false)
		end)
	end

	function R.lives(c, ab, form)
		local left = ab.count
		local nextAt = 0
		c.say("plates", { at = c.root.Position, k = left, left = ab.duration })
		-- (no more than one blow in three from a boss's own rapid ones: each plate needs a breath)
		c.onStruck(ab.duration, function(m: any, amount: number): number
			local now = os.clock()
			if left <= 0 or now < nextAt then
				return amount
			end
			left -= 1
			nextAt = now + 0.35
			c.say("plate", { at = c.root.Position, k = left })
			local mp = m and H.monsterPos(m)
			if form == "answer" and mp then
				c.after(0.25, function()
					c.hit(m, 1 / ab.count, c.root.Position)
				end)
				c.say("fly", { at = c.root.Position, to = mp, time = 0.25 })
			end
			-- (a whole blow, but not a boss's heaviest: a quarter of one of those still lands)
			return if m and (m.boss or m.raidBoss) then amount * 0.25 else 0
		end)
		if form == "plates" then
			c.after(ab.duration, function()
				if left > 0 then
					local at = c.root.Position
					c.all(H.monstersIn(at, 10), left / ab.count, at)
					c.say("burst", { at = at, radius = 10, k = left })
				end
			end)
		end
	end

	function R.banner(c, ab, _form)
		local at = c.root.Position
		c.say("plant", { at = at, left = ab.duration, radius = ab.radius })
		c.run(ab.duration, ab.tick, function()
			for _, p in H.playersIn(at, ab.radius) do
				if ab.might and ab.buff then
					H.addBuff(p.player, ab.buff, ab.tick + 0.5)
				end
				if ab.shelter and ab.guard then
					H.addGuard(p.player, ab.guard, ab.tick + 0.4)
				end
				if ab.mercy and ab.heal then
					H.healPlayer(p, ab.heal)
				end
			end
			for _, r in H.npcAlliesIn(at, ab.radius) do
				if ab.might then
					H.buffNpc(r, ab.buff, ab.tick + 0.5)
				end
				if ab.shelter and ab.guard then
					H.guardNpc(r, ab.guard, ab.tick + 0.4)
				end
				if ab.mercy and ab.heal then
					H.healNpc(r, ab.heal)
				end
			end
			return true
		end, function()
			c.stopWaiting()
			c.say("gone", { at = at })
		end)
		c.again(ab.duration, "CALL IT", function()
			at = c.root.Position
			c.say("move", { at = at })
			return true
		end)
	end

	function R.lend(c, ab, form)
		local pos, look = c.root.Position, c.look
		local at = c.smartAim(ab.range, ab.radius)
		if form == "friend" then
			local best: any, bd = nil, math.huge
			local aimed = H.aimPoint(c.aim, pos, look, ab.range)
			for _, p in H.playersIn(pos, ab.range) do
				local d = (p.root.Position - aimed).Magnitude
				if p.player ~= c.player and d < bd then
					best, bd = p, d
				end
			end
			if best then
				at = best.root.Position
				H.addGuard(best.player, ab.guard, ab.duration)
			else
				for _, r in H.npcAlliesIn(aimed, 20) do
					best = r
					H.guardNpc(r, ab.guard, ab.duration)
					at = r.model.PrimaryPart.Position
					break
				end
				if not best then
					at = pos
				end
				H.addGuard(c.player, ab.guard, ab.duration)
			end
			local off = at - pos
			if off.Magnitude > 3 then
				c.all(H.along(pos, flat(off), off.Magnitude, 4), 1, pos)
			else
				c.all(H.monstersIn(pos, ab.radius), 1, pos)
			end
			c.say("send", { at = pos, to = at, left = ab.duration, radius = ab.radius })
			return
		end
		local ticks = ab.duration / ab.tick
		c.say("spot", { at = pos, to = at, left = ab.duration, radius = ab.radius })
		c.run(ab.duration, ab.tick, function()
			for _, p in H.playersIn(at, ab.radius) do
				H.addGuard(p.player, ab.guard, ab.tick + 0.4)
			end
			for _, r in H.npcAlliesIn(at, ab.radius) do
				H.guardNpc(r, ab.guard, ab.tick + 0.4)
			end
			c.all(H.monstersIn(at, ab.radius), 1 / ticks, at, true)
			return true
		end, function()
			c.say("gone", { at = at })
		end)
	end

	function R.vow(c, ab, form)
		if form == "blood" then
			local pay = math.min(c.h.MaxHealth * ab.price, math.max(0, c.h.Health - c.h.MaxHealth * 0.1))
			c.h.Health -= pay
			H.addBuff(c.player, ab.buff, ab.duration)
			c.say("vow", { at = c.root.Position, left = ab.duration })
			return
		end
		local at = c.root.Position
		c.say("vow", { at = at, left = ab.duration })
		H.addGuard(c.player, ab.guard, 0.8)
		c.run(ab.duration, 0.4, function()
			local here = c.root.Position
			if V(here.X - at.X, 0, here.Z - at.Z).Magnitude > 9 then
				return false
			end
			H.addGuard(c.player, ab.guard, 0.8)
			return true
		end, function()
			c.say("gone", { at = c.root.Position })
		end)
	end

	function R.pack(c, ab, form)
		local pos, look = c.root.Position, c.look
		local n = ab.count
		local units = {}
		local side = V(-look.Z, 0, look.X)
		for i = 1, n do
			units[i] = { at = pos + side * (i - (n + 1) / 2) * 5 + look * 3, nextAt = 0 }
		end
		local order: string? = nil
		local prey: any = nil
		local over = false
		local swings = ab.duration / 0.9 * n
		local function say(ev: string, extra: any?)
			local ats = {}
			for _, u in units do
				table.insert(ats, v3t(u.at))
			end
			local m = extra or {}
			m.units = ats
			c.say(ev, m)
		end
		say("call", { at = pos, left = ab.duration })
		if form == "guard" then
			c.onStruck(ab.duration, function(_: any, amount: number): number
				return if over or order then amount else amount * 0.65
			end)
		end
		c.run(ab.duration, ab.tick, function()
			local now = os.clock()
			local me = c.root.Position
			local hits = {}
			for i, u in units do
				local m = if prey and prey.hum.Health > 0 then prey
					elseif form == "guard" and not order then nearest(me, ab.radius)
					else nearest(u.at, 34)
				local home = me + side * (i - (n + 1) / 2) * 6 - look * 2
				local mp = m and H.monsterPos(m)
				local goal = if mp and (mp - me).Magnitude < 70 then mp else home
				local off = V(goal.X - u.at.X, 0, goal.Z - u.at.Z)
				local reach = if mp then 5 + m.def.size * 2 else 1
				if off.Magnitude > 100 then
					u.at = home
				elseif off.Magnitude > reach then
					u.at += off.Unit * math.min(off.Magnitude - reach * 0.8, (if order then 34 else 20) * ab.tick)
				elseif mp and now >= u.nextAt then
					u.nextAt = now + 0.9
					c.hit(m, 0.7 / swings, u.at, true)
					table.insert(hits, v3t(mp))
				end
			end
			say("walk", { at = me, targets = hits })
			return not over
		end, function()
			over = true
			c.stopWaiting()
			say("gone", { at = c.root.Position })
		end)
		c.again(ab.duration, if form == "blast" then "BURST" elseif form == "guard" then "CHARGE" else "SEND", function(aim)
			if order then
				return
			end
			order = "go"
			if form == "blast" then
				over = true
				for _, u in units do
					c.all(H.monstersIn(u.at, ab.radius), 0.6 / n * 1.5, u.at)
				end
				say("blast", { at = c.root.Position, radius = ab.radius })
				return
			end
			prey = picked(c, aim, ab.range or 34) or nearest(c.root.Position, 40)
			local mp = prey and H.monsterPos(prey)
			if mp then
				for i, u in units do
					u.at = mp - flat(mp - u.at) * (5 + prey.def.size * 2) + side * (i - (n + 1) / 2) * 2
				end
				c.hit(prey, 0.4, c.root.Position)
				say("pounce", { at = mp })
			end
		end)
	end

	function R.hush(c, ab, _form)
		local at = c.root.Position
		local list = H.monstersIn(at, ab.radius)
		local taken: any = {}
		for _, m in list do
			-- (a boss is only slowed by it)
			if m.boss or m.raidBoss or m.rival then
				if not m.rival then
					H.slow(m, 0.4, ab.duration)
				end
			else
				H.stun(m, ab.duration)
			end
			taken[m] = 0
		end
		c.say("hush", { at = at, radius = ab.radius, left = ab.duration })
		c.onBlow(ab.duration, function(m: any, amount: number)
			if taken[m] then
				taken[m] += amount
			end
			return true
		end)
		c.after(ab.duration, function()
			for _, m in list do
				if m.hum.Health > 0 then
					c.apply(m, c.dmg * 0.65 + math.min(c.dmg * 0.35, (taken[m] or 0) * 0.4), at, 1)
				end
			end
			c.say("break", { at = at, radius = ab.radius, targets = spotsOf(list) })
		end)
	end

	function R.inout(c, ab, form)
		local at = if form == "spot" then c.smartAim(ab.range, ab.radius) else c.root.Position
		local list = H.monstersIn(at, ab.radius)
		c.say("draw", { at = at, radius = ab.radius, time = ab.delay })
		for _, m in list do
			local mp = H.monsterPos(m)
			if mp then
				put(m, at + flat(mp - at) * (3 + m.def.size))
			end
			c.hit(m, 0.4, at, true)
			H.slow(m, 0.2, ab.delay)
		end
		c.after(ab.delay, function()
			for _, m in H.monstersIn(at, ab.radius * 0.8) do
				c.hit(m, 0.6, at)
				H.push(m, at, { knock = 55 })
			end
			c.say("throw", { at = at, radius = ab.radius })
		end)
	end

	-- ══ more of them, in packs (Hunter/PlaysMore) ════════════════════════════
	do
		local T: any = {
			H = H, P = P, MovePlay = MovePlay, flat = flat, v3t = v3t, turn = turn, small = small, put = put, go = go, toward = toward,
			facing = facing, spotsOf = spotsOf, nearest = nearest, picked = picked, rng = rng, land = P.land,
		}
		-- what stands in front, `arc` the least dot of its way with yours (0.5: 60 degrees each side)
		function T.cone(pos: Vector3, look: Vector3, range: number, arc: number): { any }
			local out = {}
			for _, m in H.monstersIn(pos, range) do
				local mp = H.monsterPos(m)
				if mp and ((mp - pos).Magnitude < 4 or look:Dot(flat(mp - pos)) > arc) then
					table.insert(out, m)
				end
			end
			return out
		end
		function T.last(player: any): any
			return last[player]
		end
		;(require(script.Parent:WaitForChild("PlaysBlades")) :: any)(R, T)
		;(require(script.Parent:WaitForChild("PlaysMagic")) :: any)(R, T)
	end

	-- ══ the way in ═══════════════════════════════════════════════════════════
	-- something they did that a play may be listening for
	function P.heard(player: any, what: string, ...)
		local list = ears[player] and ears[player][what]
		if not list then
			return
		end
		local now = os.clock()
		for i = #list, 1, -1 do
			local e = list[i]
			if not e then
				continue
			elseif now > e.untilT or not e.c.fine() then
				table.remove(list, i)
			else
				H.nextOf = e.c.landed
				local ok, keep = pcall(H.as, player, e.fn, ...)
				if not ok then
					warn("[Plays] " .. tostring(e.id) .. " (" .. what .. "): " .. tostring(keep))
				end
				if not ok or keep == false then
					local at = table.find(list, e)
					if at then
						table.remove(list, at)
					end
				end
			end
		end
	end
	function P.run(c: any): boolean
		local fn = R[c.ab.play]
		if not fn then
			return false
		end
		-- (what they did before may change this one: wider, harder, or once more after it)
		local x: any = {}
		P.heard(c.player, "cast", c.ab, c.slot, x)
		if x.size and x.size ~= 1 then
			c.ab = table.clone(c.ab)
			for _, k in { "range", "radius", "width", "splash" } do
				if type(c.ab[k]) == "number" then
					c.ab[k] *= x.size
				end
				if type(c.msg[k]) == "number" then
					c.msg[k] *= x.size
				end
			end
		end
		if x.dmg then
			c.dmg *= x.dmg
		end
		if not c.encore then
			local was = last[c.player]
			if was and was.was then
				was.was.was = nil -- (three are enough: PlaysWard.signature)
			end
			last[c.player] = { ab = c.ab, slot = c.slot, c = c, t = os.clock(), was = was }
		end
		-- (it ended a string of blows: Hunter/MovePlay.STRUNG)
		local link = c.link
		c.strung = link ~= nil and link.how == "end" and link.n >= MovePlay.STRUNG.blows
		if c.strung then
			c.ab = table.clone(c.ab)
			for _, k in { "range", "radius", "width" } do
				if type(c.ab[k]) == "number" then
					c.ab[k] *= MovePlay.STRUNG.reach
				end
				if type(c.msg[k]) == "number" then
					c.msg[k] *= MovePlay.STRUNG.reach
				end
			end
		end
		dress(c)
		c.msg.play, c.msg.form, c.msg.n = c.ab.play, c.ab.form, c.n
		if c.ab.guard and not c.ab.shelter and c.ab.play ~= "lend" and c.ab.play ~= "vow" then
			H.addGuard(c.player, c.ab.guard, math.min(c.ab.duration or 2, 2.5))
		end
		if c.ab.heal and not c.ab.mercy then
			local list = if c.ab.allies then H.playersIn(c.root.Position, 22) else { { player = c.player, hum = c.h, root = c.root } }
			for _, p in list do
				c.as(H.healPlayer, p, c.ab.heal)
			end
			-- (and the party's own Hunters, who bleed like anybody)
			if c.ab.allies then
				for _, r in H.npcAlliesIn(c.root.Position, 22) do
					H.healNpc(r, c.ab.heal)
				end
			end
		end
		-- (one that breaks says so once and leaves the Hunter free to act)
		local was = H.healOf
		H.healOf = c.landed
		local ok, err = pcall(fn, c, c.ab, c.ab.form)
		H.healOf = was
		if not ok then
			warn("[Plays] " .. tostring(c.ab.id) .. " (" .. tostring(c.ab.play) .. " " .. tostring(c.ab.form) .. "): " .. tostring(err))
		end
		return true
	end
	-- is a second press waited for on this key? (true: it was, and it's been used)
	function P.again(player: any, slot: string, aim: any): boolean
		local w = waiting[player]
		local e = w and w[slot]
		if not e then
			return false
		end
		local now = os.clock()
		if now > e.untilT or not e.c.fine() then
			w[slot] = nil
			return false
		end
		if e.hold then
			return true -- (held: only letting go looses it)
		end
		if now < (e.nextAt or 0) then
			return true
		end
		e.nextAt = now + 0.12
		w[slot] = nil
		H.nextOf = e.c.landed
		local keep = H.as(player, e.fn, aim)
		if keep and w[slot] == nil and now < e.untilT then
			w[slot] = e
		end
		if w[slot] == nil then
			H.tell(player, { fx = "again", slot = slot, left = 0 })
		end
		return true
	end
	function P.letGo(player: any, slot: string, aim: any): boolean
		local w = waiting[player]
		local e = w and w[slot]
		if not e or not e.hold then
			return false
		end
		w[slot] = nil
		if e.c.fine() then
			H.nextOf = e.c.landed
			H.as(player, e.fn, aim)
		end
		return true
	end
	-- a Hunter's blow landed. (what a play itself lands on hearing of one isn't a blow it hears of)
	local telling = false
	function P.onHurt(player: any, m: any, amount: number, basic: boolean)
		local list = blows[player]
		if telling then
			return
		end
		if m.hum.Health <= 0 then
			P.heard(player, "fell", m)
		end
		if not list then
			return
		end
		local now = os.clock()
		telling = true
		for i = #list, 1, -1 do
			local b = list[i]
			if now > b.untilT or not b.c.fine() then
				table.remove(list, i)
			else
				local was = H.healOf
				H.healOf = b.c.landed
				local ok, keep = pcall(b.fn, m, amount, basic)
				H.healOf = was
				if not ok then
					warn("[Plays] " .. tostring(b.id) .. ": " .. tostring(keep))
				end
				if (not ok or keep == false) and list[i] == b then
					table.remove(list, i)
				end
			end
		end
		telling = false
	end
	function P.struck(player: any, m: any, amount: number): number
		local list = guards[player]
		if not list then
			return amount
		end
		local now = os.clock()
		for i = #list, 1, -1 do
			local g = list[i]
			if now > g.untilT or not g.c.fine() then
				table.remove(list, i)
			elseif amount > 0 then
				local was = H.healOf
				H.healOf = g.c.landed
				local ok, x = pcall(g.fn, m, amount)
				H.healOf = was
				if ok and type(x) == "number" then
					amount = math.clamp(x, 0, amount)
				elseif not ok then
					warn("[Plays] " .. tostring(g.id) .. ": " .. tostring(x))
				end
			end
		end
		return amount
	end
	-- every frame (init's heartbeat): a step can be shorter than the city's own quarter second
	function P.step(now: number)
		for i = #live, 1, -1 do
			local e = live[i]
			local n = 0
			while e and n < 6 and now >= e.nextT and now < e.untilT do
				n += 1
				e.nextT += e.tick
				local ok, err = pcall(e.step, e, now)
				if not ok then
					warn("[Plays] " .. tostring(e.id) .. ": " .. tostring(err))
					e.untilT = 0
				end
			end
			if e and (now >= e.untilT or not e.owner.Parent) then
				local at = table.find(live, e)
				if at then
					table.remove(live, at)
				end
				e.done()
			elseif e and e.nextT < now then
				e.nextT = now
			end
		end
	end
	function P.running(): number
		return #live
	end
	function P.clear(player: any)
		waiting[player], blows[player], guards[player], steers[player] = nil, nil, nil, nil
		ears[player], last[player] = nil, nil
		-- (what they left standing goes with them, on the next step)
		for _, e in live do
			if e.owner == player then
				e.untilT = 0
			end
		end
	end
	function P.waiting(player: any, slot: string): any
		return waiting[player] and waiting[player][slot]
	end
	return P
end

return Plays
