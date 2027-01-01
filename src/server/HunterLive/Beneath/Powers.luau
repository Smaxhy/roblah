--[[
	THE ADMINISTRATOR (docs/DUNGEON_BENEATH.md; part 2 of the fight with THE SYSTEM, from 78% of its Health). It never
	walks: it is simply somewhere else. Between its seven powers it only lifts a hand.

		authority   you fall up. Slabs hang over the floor: be on one when the floor is struck
		nullify     a gray field grows round it: no skills in there, but plain blows bite harder in it, and from
		            outside hardly anything reaches it
		execution   a blade for every lit line, three times, each time turned
		fracture    slabs crack and fall, yours among them; some of them hang there as pieces to stand on
		replicate   those who lost here (Copies)
		correct     it puts back what was broken, mends itself, and does its last blows over again backwards. It pulls
		            on threads: strike them all and it stops, and stands open
		command     everything stops in the air. What turns to you, flies

	Each comes once before any comes again, and it can't be brought to the next part before all seven were seen
	(P.floor: the least Health it may have till then; a strong Hunter never waits for it: it hurries).

		local P = Powers.new(F)
		P.start()   P.step(now)   P.line() -> string?   P.floor() -> 0..1   P.clear()
		P.DO[id](here) -> seconds         one of them, now (tests, and part 3: Failure)
]]
local Powers = {}
local V3 = Vector3.new

Powers.TUNE = {
	from = 0.78, to = 0.2,
	gap = 0.55, -- (between two of its plain blows)
	open = 3.1, -- (after a power: it stands there)
	answer = { adapt_near = 27, adapt_far = 16 }, -- (between two answers to what somebody does too often. A blade has to be near: that is not held against it all the time)
	plain = { 2, 3 }, -- (so many plain blows between two powers)
	authority = { up = 21, upFor = 1.1, low = -34, high = 17, heights = { 17, 21, 19, 23 }, every = 3.1 },
	nullify = { inside = 1.3, outside = 0.4 },
	fracture = { first = 6, more = 5, least = 15, back = 26, hang = 20 },
	replicate = { 2, 2, 3, 4, 4, 5 },
	correct = { mends = 0.011, open = 5 },
	command = { stones = 6, each = 2, most = 14, every = 1.75 },
}
Powers.ORDER = { "execution", "command", "fracture", "correct", "authority", "replicate", "nullify" }

function Powers.new(F: any): any
	local T = Powers.TUNE
	local P: any = { seen = {}, count = {}, plain = 0, n = 0 }
	local X, A, Lay, B = F.X, F.A, F.Lay, F.B
	local boss, m = F.boss, F.m
	local flat, toward = F.flat, F.toward
	local DO: any = {}
	P.DO = DO
	P.copies = (require(script.Parent:WaitForChild("Copies")) :: any).new(F)
	local function floor(at: Vector3): Vector3
		return V3(at.X, F.c.Y, at.Z)
	end
	local function fast(): boolean
		return F.part == 3
	end
	local function mine(): number?
		return Lay.tileAt(F.b.at.X - F.c.X, F.b.at.Z - F.c.Z)
	end

	-- ── somewhere else ──
	function P.there(to: Vector3, face: Vector3?)
		local from = F.b.at
		F.act(m, "there", 0)
		F.cue("sysThere", { from = F.v(from), to = F.v(to), body = m.model })
		F.put(F.b, to, face, true)
	end
	local function home()
		-- (its slab still holds, or the next one that does)
		if not F.holds(F.b.at) then
			P.there(F.firm(F.b.at), nil)
		end
	end
	P.home = home

	-- ══ ITS PLAIN BLOWS ══
	function DO.sys_hand(here: { any }): number
		local row = A.sys_hand
		local wind = F.wind("sys_hand")
		local times = if fast() then 4 else 3
		for k = 0, times - 1 do
			F.after(k * 0.75, function()
				local all = F.people()
				local secs = if all[1] then F.windAt("sys_hand", all[1].at) else wind
				F.act(m, "sys_hand", secs, all[1] and all[1].at)
				for i = 1, math.min(#all, 4) do
					local p = all[(i + k - 1) % #all + 1]
					local at = floor(p.at)
					F.mark("sys_hand", m, { at = at, wind = secs })
					-- (it knows where you go: a second one, there)
					local side = F.memory and F.memory.side(p.player)
					if side and k % 2 == 0 then
						P.beside(p, side)
					end
				end
			end)
		end
		local _ = here
		return (times - 1) * 0.75 + wind + row.after
	end
	-- the answer to somebody who always dodges to the same side
	function P.beside(p: any, side: string)
		local face = toward(p.at, F.b.at)
		local right = V3(-face.Z, 0, face.X)
		local way = ({ left = -right, right = right, back = -face, ahead = face } :: any)[side]
		P.count.adapt_side = (P.count.adapt_side or 0) + 1
		F.mark("adapt_side", m, { at = floor(p.at + way * 19), wind = math.max(F.wind("adapt_side"), F.wind("sys_hand")) })
	end
	function DO.sys_flick(here: { any }): number
		local row = A.sys_flick
		local wind = F.windAt("sys_flick", F.b.at)
		local p = F.pick(here)
		F.turn(F.b, p.at)
		F.act(m, "sys_flick", wind, p.at)
		F.mark("sys_flick", m, { at = floor(F.b.at), dir = F.b.face, tall = 22, wind = wind })
		return wind + row.after
	end
	function DO.sys_ring(_here: { any }): number
		local row = A.sys_ring
		local wind = F.wind("sys_ring")
		F.act(m, "sys_ring", wind)
		F.mark("sys_ring", m, { at = floor(F.b.at) })
		return wind + row.after
	end
	function DO.sys_there(here: { any }): number
		local row = A.sys_there
		local wind = F.wind("sys_there")
		-- (to whoever is farthest from it)
		local p, bd = here[1], -1
		for _, q in here do
			local d = flat(q.at, F.b.at)
			if d > bd then
				p, bd = q, d
			end
		end
		-- (never nearer than that, and never so that the way out of it is over the edge: a place beside them is tried
		-- before one where nobody could get away in time)
		-- (and not on top of somebody else either)
		local u = toward(p.at, F.b.at)
		local to, best = nil, 0
		for _, turn in { 0, 30, -30, 60, -60, 90, -90, 120, -120, 150, -150, 180 } do
			local a = math.rad(turn)
			local d = V3(u.X * math.cos(a) - u.Z * math.sin(a), 0, u.X * math.sin(a) + u.Z * math.cos(a))
			local at = p.at + d * 15
			if F.holds(at) then
				local good = 1
				if F.holds(p.at - d * 6) and F.holds(p.at - d * 12) then
					good += 2
				end
				for _, q in here do
					if q.player ~= p.player and flat(q.at, at) < 14 then
						good -= 0.9
					end
				end
				if good > best then
					to, best = at, good
				end
			end
		end
		to = F.firm(to or p.at + u * 15)
		wind = F.windAt("sys_there", to)
		P.there(to, toward(to, p.at))
		F.act(m, "sys_there", wind, p.at)
		F.mark("sys_there", m, { at = floor(to), wind = wind })
		return wind + row.after
	end
	function DO.adapt_near(_here: { any }): number
		local wind = F.windAt("adapt_near", F.b.at)
		F.act(m, "adapt_near", wind)
		F.mark("adapt_near", m, { at = floor(F.b.at), wind = wind })
		return wind + A.adapt_near.after
	end
	function DO.adapt_far(here: { any }): number
		local wind = F.wind("adapt_far")
		local who = nil
		for _, p in here do
			who = if F.memory and F.memory.has(p.player, "far") then p else who
		end
		who = who or F.pick(here)
		F.turn(F.b, who.at)
		F.act(m, "adapt_far", wind, who.at)
		F.mark("adapt_far", m, { at = floor(F.b.at), dir = F.b.face, tall = 26 })
		return wind + A.adapt_far.after
	end

	-- ══ AUTHORITY ══
	function DO.authority(here: { any }): number
		local row, t = A.authority, T.authority
		local wind = F.wind("authority")
		local cov = row.covers
		local hang = if fast() then 6.5 else cov.hang
		-- a slab for each of you, near you and not under you, and a few more
		local skip: { [number]: boolean } = {}
		local own = mine()
		if own then
			skip[own] = true
		end
		for _, p in here do
			if p.over then
				skip[p.over] = true
			end
		end
		local up: { number } = {}
		local function take(near: Vector3)
			local i = F.slab(near, { skip = skip, most = 130 })
			if i then
				skip[i] = true
				table.insert(up, i)
			end
		end
		for k = 1, 2 do
			for _, p in here do
				take(p.at)
			end
			if k == 1 then
				-- (two beside it: from there it can be reached)
				take(F.b.at)
				take(F.b.at)
			end
		end
		while #up < math.min(12, 4 + #here) do
			local n = #up
			take(F.c + V3((F.random() - 0.5) * 150, 0, (F.random() - 0.5) * 150))
			if #up == n then
				break
			end
		end
		F.act(m, "authority", wind)
		local safe = {}
		for k, i in up do
			safe[k] = i
			F.tiles.warn(i, wind, { hang = t.heights[(k - 1) % #t.heights + 1], secs = 0.9, tilt = 3 })
		end
		P.safe = safe
		F.cue("sysLift", { slabs = up, wind = wind, secs = hang, up = t.upFor })
		F.after(wind, function()
			F.act(m, "hold", 0)
			B.pull(F.inst, t.up, t.upFor)
			P.pulled = true
			-- (it goes up with you: what hangs there is where you fight now)
			F.leap(F.b, floor(F.b.at) + V3(0, t.high, 0), 1.3, 0)
		end)
		F.after(wind + t.upFor, function()
			B.pull(F.inst, t.low, hang - t.upFor + 0.3)
		end)
		-- the floor is struck, twice: whoever is on a hanging slab, or still in the air, isn't on it
		local first = wind + cov.lift
		local strikes = if fast() then 1 else 2
		for k = 0, strikes - 1 do
			F.after(first + k * t.every - 0.05, function()
				local w = math.max(1.5, F.wind("authority") * 0.85)
				F.act(m, "authority", w)
				F.cue("sysPlate", { id = "authority", safe = safe, time = w })
				P.plateAt = os.clock() + w
				F.zone("authority", m, w, function(p: any): boolean
					local i = F.tiles.at(p.at)
					local _, y = nil, 0
					if i then
						_, y = F.tiles.state(i)
					end
					return p.at.Y - F.c.Y < 9 and (y or 0) < 6
				end, function(n: number)
					F.cue("sysPlateEnd", { id = "authority", hit = n })
					F.act(m, "hold", 0)
				end)
			end)
		end
		F.after(wind + hang, function()
			-- everything falls back at once
			B.pull(F.inst, 0, 0)
			P.pulled, P.safe, P.plateAt = nil, nil, nil
			F.leap(F.b, floor(F.b.at), 0.5, 0)
			for _, i in up do
				F.tiles.mend(i)
			end
			F.cue("sysDown", { slabs = up })
		end)
		return wind + hang + row.after
	end

	-- ══ NULLIFICATION ══
	function DO.nullify(_here: { any }): number
		local row, cov = A.nullify, A.nullify.covers
		local wind = F.wind("nullify")
		F.act(m, "nullify", wind)
		local at = floor(F.b.at)
		F.cue("sysField", { at = F.v(at), r = cov.r, wind = wind, grow = cov.grows, stay = cov.stays, body = m.model })
		F.after(wind, function()
			F.act(m, "hold", 0)
			local from = os.clock()
			P.field = { at = at, r = 4, untilT = from + cov.grows + cov.stays, hushed = {} }
			local f = P.field
			F.fine.field = function(now: number): boolean?
				if now >= f.untilT or P.field ~= f then
					if P.field == f then
						P.field = nil
					end
					return true
				end
				f.r = math.min(cov.r, 4 + (cov.r - 4) * (now - from) / cov.grows)
				for _, p in F.people() do
					local w = X.L.walking[p.player]
					if w and flat(p.at, at) <= f.r then
						-- (the same as a voice that is gone: HunterLive's own hush. It is back the moment you are out)
						w.hushUntil = math.max(w.hushUntil or 0, now + 0.35)
						if not f.hushed[p.player] then
							f.hushed[p.player] = true
							B.tell(p.player, "sysHush", { on = true })
						end
					elseif f.hushed[p.player] then
						f.hushed[p.player] = nil
						B.tell(p.player, "sysHush", { on = false })
					end
				end
				return nil
			end
		end)
		-- (it isn't idle in there)
		for k = 0, 2 do
			F.after(wind + cov.grows + 0.4 + k * 2.9, function()
				local here = F.people()
				if #here > 0 then
					if k == 1 then
						DO.sys_ring(here)
					else
						DO.sys_flick(here)
					end
				end
			end)
		end
		return wind + cov.grows + cov.stays + row.after
	end
	function P.fieldTakes(player: any): number
		local f = P.field
		if not f then
			return 1
		end
		local r = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return if r and flat(r.Position, f.at) <= f.r then T.nullify.inside else T.nullify.outside
	end

	-- ══ EXECUTION PROTOCOL ══
	function P.blades(angle: number, odd: number, wind: number)
		local cov = A.execution.covers
		local a = math.rad(angle)
		local dir = V3(math.cos(a), 0, math.sin(a))
		local across = V3(-dir.Z, 0, dir.X)
		local step = cov.wide * 2
		local struck = {}
		local n = math.ceil(Lay.REACH / step)
		for k = -n, n do
			local off = (k + odd * 0.5) * step
			if math.abs(off) < Lay.REACH - 6 then
				F.mark("execution", m, { at = F.c + across * off - dir * (cov.long / 2), dir = dir, wind = wind, struck = struck, tall = 60, echo = k == 0 or nil })
			end
		end
	end
	function DO.execution(_here: { any }): number
		local row = A.execution
		local wind = F.wind("execution")
		local rows = if fast() then 2 else row.covers.rows
		local angles = F.shuffle({ 0, 60, 120 })
		for k = 1, rows do
			F.after((k - 1) * (wind + 0.35), function()
				F.act(m, "execution", wind)
				P.blades(angles[k], (P.n + k) % 2, wind)
			end)
		end
		return rows * (wind + 0.35) + row.after
	end

	-- ══ SPATIAL FRACTURE ══
	function P.reach(i: number, off: { [number]: boolean }): boolean
		-- (somebody on this slab has another beside it that stays)
		for _, j in Lay.near(i) do
			local s, _, yes = F.tiles.state(j)
			if yes and s == "on" and not off[j] then
				return true
			end
		end
		return false
	end
	function DO.fracture(_here: { any }): number
		local row, t = A.fracture, T.fracture
		local wind = F.wind("fracture")
		local waves = row.covers.waves
		for w = 1, waves do
			F.after((w - 1) * (wind + 0.7), function()
				local here = F.people()
				F.act(m, "fracture", wind, here[1] and here[1].at)
				local off: { [number]: boolean } = {}
				local own = mine()
				local solid = #F.tiles.solid()
				local most = math.min((if w == 1 then t.first else t.more) + #here, solid - t.least)
				local picked: { number } = {}
				local function ok(i: number): boolean
					local s, _, yes = F.tiles.state(i)
					if not yes or s ~= "on" or i == own or off[i] then
						return false
					end
					off[i] = true
					for _, p in here do
						if p.over and not P.reach(p.over, off) then
							off[i] = nil
							return false
						end
					end
					return true
				end
				-- the one under each of you first
				for _, p in here do
					if p.over and #picked < most and ok(p.over) then
						table.insert(picked, p.over)
					end
				end
				local all = {}
				for _, tile in Lay.TILES do
					table.insert(all, tile.i)
				end
				for _, i in F.shuffle(all) do
					if #picked < most and ok(i) then
						table.insert(picked, i)
					end
				end
				local struck = {}
				for k, i in picked do
					local next_ = if k % 3 == 0 then { hang = 4 + (k % 4) * 2, secs = 0.8, tilt = 6, stay = t.hang } else { drop = { back = t.back } }
					F.tiles.warn(i, wind, next_)
					F.mark("fracture", m, { at = F.top(i), wind = wind, struck = struck, echo = false })
				end
				P.broke = (P.broke or 0) + #picked
				F.cue("sysFracture", { slabs = picked, wind = wind })
			end)
		end
		return waves * (wind + 0.7) + row.after
	end

	-- ══ REPLICATION ══
	function DO.replicate(here: { any }): number
		local row = A.replicate
		local wind = F.wind("replicate")
		F.act(m, "replicate", wind)
		F.after(wind, function()
			P.copies.call(T.replicate[math.min(#here, #T.replicate)])
			F.act(m, "hold", 0)
		end)
		return wind + row.after
	end

	-- ══ CORRECTION ══
	local function broken(): { number }
		local out = {}
		for _, t in Lay.TILES do
			local s = F.tiles.state(t.i)
			if s == "off" or s == "hang" then
				table.insert(out, t.i)
			end
		end
		return out
	end
	P.broken = broken
	function DO.correct(here: { any }): number
		local row, cov, t = A.correct, A.correct.covers, T.correct
		local wind = F.wind("correct")
		local gone = broken()
		F.act(m, "correct", wind, gone[1] and F.top(gone[1]) or nil)
		local n = math.min(5, cov.threads + #here - 1)
		local C: any = { left = n, all = n, untilT = os.clock() + wind + cov.pulls, n = 0 }
		P.pulling = C
		local skip: { [number]: boolean } = {}
		local own = mine()
		if own then
			skip[own] = true
		end
		-- its last blows, to be done over again from the last to the first
		local echo = table.clone(F.echo)
		F.echo = {}
		for k = 1, n do
			local a = k / n * 2 * math.pi + F.random()
			local near = F.b.at + V3(math.cos(a), 0, math.sin(a)) * (30 + F.random() * 20)
			local i = F.slab(near, { skip = skip })
			if not i then
				C.left -= 1
				C.all -= 1
				continue
			end
			skip[i] = true
			local top = F.top(i)
			local to = if #gone > 0 then F.place(Lay.TILES[gone[(k - 1) % #gone + 1]].x, Lay.TILES[gone[(k - 1) % #gone + 1]].z) else F.b.at
			local s = F.stone({ name = "Thread", look = "thread", at = V3(top.X, F.c.Y, top.Z), wide = 2.2, tall = 7, hits = 3, rise = wind * 0.7, yaw = k, to = to, done = function()
				if P.pulling ~= C then
					return
				end
				C.left -= 1
				P.count.cut = (P.count.cut or 0) + 1
				F.cue("sysThreadCut", { left = C.left })
				if C.left <= 0 then
					P.pulling = nil
					F.cancel() -- (what it still had on its way is off)
					F.cue("sysCorrectEnd", { cut = true })
					F.act(m, "stagger", 0)
					F.open(m, t.open, 1.5)
					P.nextAt = os.clock() + t.open
					F.say("You cut it off. It stands open!", "good")
				end
			end })
			if not s then
				C.left -= 1
				C.all -= 1
			end
		end
		F.cue("sysCorrect", { slabs = gone, wind = wind, secs = cov.pulls, body = m.model })
		F.after(wind, function()
			F.act(m, "hold", 0)
		end)
		-- what was broken comes back, one after the other
		for k, i in gone do
			F.after(wind + k / (#gone + 1) * cov.pulls, function()
				if P.pulling == C then
					F.tiles.mend(i)
				end
			end)
		end
		for k = 0, 3 do
			local e = echo[#echo - k]
			if e then
				F.after(wind + 0.5 + k * 1.6, function()
					if P.pulling == C then
						local o = table.clone(e.o)
						o.motion, o.echo = "correct", false
						o.wind = math.max(F.wind("correct"), 1.1)
						if o.wide then
							o.tall = 60
						end
						-- (over again means the same place: as hard as Correction is)
						o.shape = e.shape
						P.count.echo = (P.count.echo or 0) + 1
						F.mark("correct", m, o)
					end
				end)
			end
		end
		F.after(wind + cov.pulls, function()
			if P.pulling ~= C then
				return
			end
			P.pulling = nil
			for _, s in F.stonesOf("thread") do
				F.smash(s, true)
			end
			F.tiles.mend()
			local hp = X.hpOf(m)
			local top = boss.maxHp * (if fast() then T.to else T.from) - 1
			if C.left > 0 and hp < top then
				m.hum.Health = math.min(top, hp + boss.maxHp * t.mends * C.left)
				m.lastHp = m.hum.Health
				F.say("It corrects itself: a piece of its Health is back.", "danger")
			end
			F.cue("sysCorrectEnd", { cut = false, left = C.left })
			F.act(m, "idle", 0)
		end)
		return wind + cov.pulls + row.after
	end

	-- ══ ABSOLUTE COMMAND ══
	function DO.command(here: { any }): number
		local row, cov, t = A.command, A.command.covers, T.command
		local wind = F.wind("command")
		local volleys = if fast() then 2 else cov.volleys
		local n = math.min(t.most, t.stones + t.each * #here)
		local per = math.max(1, math.ceil(n / volleys))
		n = per * volleys
		local list = {}
		for k = 1, n do
			local a = k / n * 2 * math.pi + F.random() * 0.5
			local d = 34 + F.random() * 52
			table.insert(list, { at = F.c + V3(math.cos(a) * d, 15 + F.random() * 13, math.sin(a) * d), size = 3.5 + F.random() * 3.5 })
		end
		F.shuffle(list)
		local out = {}
		for k, s in list do
			out[k] = { s.at.X, s.at.Y, s.at.Z, s.size }
		end
		P.stoneN = (P.stoneN or 0) + 1
		local id = P.stoneN
		F.act(m, "command", wind)
		F.cue("sysStones", { n = id, list = out, hold = cov.hold })
		for v = 0, volleys - 1 do
			F.after(cov.hold - 0.5 + v * (wind + t.every - 1), function()
				local all = F.people()
				if #all == 0 then
					return
				end
				F.act(m, "command", wind, all[1].at)
				local struck = {}
				for k = 1, per do
					local j = v * per + k
					local s = list[j]
					local p = all[(k + v - 1) % #all + 1]
					-- (the first at you; the others to where you are going, or a little beside you)
					local aim = floor(p.at)
					if k > #all then
						local a = F.random() * 2 * math.pi
						aim += V3(math.cos(a), 0, math.sin(a)) * (9 + F.random() * 9)
					end
					local from = floor(s.at)
					local dir = toward(from, aim)
					local long = math.min(cov.long, flat(from, aim) + 24)
					F.cue("sysStoneFly", { n = id, k = j, to = F.v(from + dir * long), at = F.v(aim), time = wind })
					F.mark("command", m, { at = from, dir = dir, long = long, struck = struck, tall = 20, echo = k == 1 or nil })
				end
			end)
		end
		return cov.hold - 0.5 + volleys * (wind + t.every - 1) + row.after
	end

	-- ══ WHOSE TURN ══
	local PLAIN = { "sys_hand", "sys_flick", "sys_ring", "sys_there" }
	function P.start()
		P.order = table.clone(Powers.ORDER)
		P.nextAt = os.clock() + 1.4
		P.plainLeft = 1
	end
	-- (the next of the seven; when all were seen: another order, never the same one twice running)
	local function power(): string
		if #P.order == 0 then
			P.round = (P.round or 0) + 1
			P.order = F.shuffle(table.clone(Powers.ORDER))
			if P.order[1] == P.last then
				table.insert(P.order, table.remove(P.order, 1))
			end
		end
		local id = P.order[1]
		if id == "correct" and #broken() == 0 and #P.order > 1 then
			-- (nothing is broken: first something else, and a slab or two with it)
			id = P.order[2]
			table.remove(P.order, 2)
			return id
		end
		table.remove(P.order, 1)
		return id
	end
	function P.cast(id: string, here: { any }): number
		P.n += 1
		P.count[id] = (P.count[id] or 0) + 1
		local w = B.Words.POWERS[id]
		if w then
			P.last, P.seen[id] = id, true
			P.now, P.nowUntil = id, nil
			F.cue("sysPower", { id = id, title = w[1], line = if F.told["p_" .. id] then nil else w[2] })
			F.told["p_" .. id] = true -- (what to do about it is said once)
		end
		return DO[id](here)
	end
	function P.all(): boolean
		for _, id in Powers.ORDER do
			if not P.seen[id] then
				return false
			end
		end
		return true
	end
	function P.floor(): number
		local n = 0
		for _, id in Powers.ORDER do
			n += if P.seen[id] then 1 else 0
		end
		if n >= #Powers.ORDER and not (P.now and P.seenAll == nil) then
			return 0
		end
		-- (a seventh of the way for each)
		return T.to + 0.004 + (T.from - T.to) * (1 - math.min(n + 1, #Powers.ORDER) / #Powers.ORDER) * 0.9
	end
	function P.adapt(here: { any }): string?
		local M = F.memory
		if not M then
			return nil
		end
		for _, p in here do
			if M.has(p.player, "near") then
				return "adapt_near"
			elseif M.has(p.player, "far") then
				return "adapt_far"
			end
		end
		return nil
	end
	function P.step(now: number)
		P.copies.step(now)
		home()
		local here = F.people()
		if #here == 0 then
			return
		end
		if now < P.nextAt then
			return
		end
		if P.now then
			-- (one of the seven is over)
			if P.all() then
				P.seenAll = true
			end
			P.now = nil
			if F.acting(m) ~= "stagger" and not P.opened then
				-- it stands there for a moment: that is yours
				P.opened = true
				F.act(m, "idle", 0)
				F.open(m, T.open, 1.35)
				P.nextAt = now + T.open
				return
			end
		end
		P.opened = nil
		F.turn(F.b, F.nearest(F.b.at, here).at)
		-- (somebody is quicker than what it still has to show: no more waiting)
		local hurry = X.hpOf(m) <= boss.maxHp * (P.floor() + 0.006) and not P.all()
		if P.plainLeft <= 0 or hurry then
			P.plainLeft = F.random(T.plain[1], T.plain[2])
			local id = power()
			P.nextAt = now + P.cast(id, here)
			return
		end
		P.plainLeft -= 1
		local id = nil
		if now > (P.adaptAt or 0) then
			id = P.adapt(here)
			if id then
				P.adaptAt = now + T.answer[id]
			end
		end
		if not id then
			P.turn = (P.turn or F.random(0, 3)) + 1
			id = PLAIN[(P.turn - 1) % #PLAIN + 1]
			-- (nobody near it: its ring would fall on nobody)
			if id == "sys_ring" and select(2, F.nearest(F.b.at, here)) > 62 then
				id = "sys_there"
			end
		end
		P.nextAt = now + P.cast(id, here) + T.gap
	end
	function P.line(): string?
		if P.pulling then
			return string.format("Cut the threads (%d left)", P.pulling.left)
		elseif P.now == "authority" then
			return "Stand on a slab that hangs in the air"
		elseif P.field then
			return "No skills in the gray. Plain blows hit harder in it"
		elseif P.copies.up() > 0 then
			return string.format("Copies of those who lost here: %d", P.copies.up())
		elseif P.now == "execution" then
			return "Stand between the lines"
		elseif P.now == "fracture" then
			return "Get off the cracked slabs"
		elseif P.now == "command" then
			return "What turns to you, flies. Move"
		end
		return nil
	end
	function P.clear()
		if P.field then
			for player in P.field.hushed do
				B.tell(player, "sysHush", { on = false })
			end
		end
		P.field, P.pulling, P.safe, P.plateAt, P.now = nil, nil, nil, nil, nil
		P.copies.clear()
		B.pull(F.inst, 0, 0)
	end
	return P
end

return Powers
