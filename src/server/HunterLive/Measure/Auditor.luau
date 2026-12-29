--[[
	THE AUDITOR (server/HunterLive/Measure; the boss of the Measure's second act). A thin clerk with a ledger as
	tall as a gate on its back, and a pen like a lance.

	THE PAGE. It writes down the last LINES moves each of you used (yours is yours: nobody else's count on it). A line dries
	after DRY seconds. While it is still wet:
		the same move again   does a third of what it should, and is answered: your own move, back at you, in
		                      its own shape (a circle where you stand, a line, a ring), marked first
		another one           is written down. FILL different ones in a row and the page is full: it has to
		                      turn it, and stands open while it does
		only the weapon       is written too: BLOWS in a row without a move, and it answers the whole string
	Nothing is written while it stands open.

	ITS OWN BLOWS, one at a time, every one marked:
		lines   the floor is written full, a gap in every line       blots   ink, where you are and where you're going
		cross   two long lines struck through somebody, then two more   stamp   PAID: under it, and then all round it
		turn    a page swept round the whole room, a quarter at a time  jab     (plain) the pen, at whoever is close
	and it changes desks: a blot where it is going to be, then it is there.

	FROM HALF: a second pen. A page of four lines, and every answer twice, the second where you went.
	THE LAST TENTH: nothing brings it down before it. It reads the start of the fight back to you, five lines of it: "you struck",
	"you waited". Do the opposite. Each one it reads right is struck; after the last it has nothing left to read.

	The same for everybody: its numbers are its Gate's (tests/scale_fixed_check).
]]
local Auditor = {}

local V3 = Vector3.new

Auditor.TUNE = {
	lines = { 3, 4 }, dry = { 11, 14 }, fill = 4, blows = 14,
	dull = 0.35, dullFor = 5, -- (what a repeated move still does, and for how long after its cast)
	open = 3, openEvery = 9, openLast = 6,
	answer = 1.05, second = 0.6, waited = 0.45, between = 1.4,
	gap = { 2.5, 2.1, 1.8 },
	share = { lines = 1.7, cross = 2.1, blots = 1.4, stamp = 2.0, turn = 1.9, jab = 1.25, answer = 2.0, read = 2.1, move = 1.2 },
	most = { blow = 0.32, answer = 0.34, read = 0.3 },
	desk = { first = 9, every = 13, mark = 1.1 },
	read = { n = 5, beat = 2.3, grace = 0.75, mark = 0.85, window = 1.7, from = 2 },
	keep = { 0.095, 0.03, 26 },
}
local BAG = { { "blots", "lines", "cross", "stamp", "turn" }, { "cross", "turn", "blots", "lines", "stamp" }, { "stamp", "blots", "turn", "cross", "lines" } }

function Auditor.install(X: any): any
	local W: any = {}
	local T = Auditor.TUNE

	local function tele(...: any)
		local D = X.D()
		if D then
			D.telegraph(...)
		end
	end
	local function show(m: any, what: string, secs: number, motion: string?)
		pcall(function()
			m.model:SetAttribute("AuditorDoes", what)
			m.model:SetAttribute("AuditorN", (m.model:GetAttribute("AuditorN") or 0) + 1)
			m.model:SetAttribute("BossMotion", motion or "cast")
			m.model:SetAttribute("BossWind", secs)
			m.model:SetAttribute("BossImpact", workspace:GetServerTimeNow() + secs)
		end)
	end
	local function once(inst: any, g: any, key: string, line: string, tone: string?)
		if not g.told[key] then
			g.told[key] = true
			X.say(inst, line, tone)
		end
	end
	local function flat(a: Vector3, b: Vector3): number
		return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function toward(a: Vector3, b: Vector3, other: Vector3): Vector3
		local d = V3(b.X - a.X, 0, b.Z - a.Z)
		return if d.Magnitude > 0.5 then d.Unit else other
	end
	local function alive(inst: any, g: any): boolean
		return not inst.done and X.hpOf(g.m) > 0
	end
	local function later(inst: any, g: any, after: number, fn: () -> ())
		task.delay(after, function()
			if alive(inst, g) and not (inst.intro and os.clock() < inst.intro.untilT - 0.2) then
				fn()
			end
		end)
	end
	local function blow(key: string, extra: any?): any
		local o = extra or {}
		o.share, o.most, o.motion, o.own = T.share[key], T.most[key] or T.most.blow, "cast", "auditor"
		return o
	end
	local function stageOf(boss: any): number
		return math.clamp(boss.phase or 1, 1, 3)
	end

	-- ── the page ──
	local function pageOf(g: any, life: any): any
		local p = g.pages[life]
		if not p then
			p = { lines = {}, dull = {}, fresh = 0, blows = 0, answered = 0, life = life }
			g.pages[life] = p
		end
		return p
	end
	local function wet(p: any, now: number)
		for i = #p.lines, 1, -1 do
			if p.lines[i].untilT <= now then
				table.remove(p.lines, i)
			end
		end
	end
	-- (their own page, on their own screen: client/MeasureLook)
	local function send(player: Player, p: any, now: number, what: string?)
		local lines = {}
		for i, l in p.lines do
			lines[i] = { l.name, math.floor((l.untilT - now) * 10) / 10 }
		end
		pcall(function()
			X.L.event:FireClient(player, { fx = "auditPage", lines = lines, fresh = p.fresh, of = T.fill, what = what })
		end)
	end
	local function openUp(inst: any, boss: any, g: any, secs: number)
		g.openUntil = os.clock() + secs
		X.D().openBoss(inst, boss, secs, true)
	end
	-- your own move, back at you
	local LONG = { beam = true, projectile = true, dash = true, chain = true, blink = true, volley = true, wave = true }
	local ROUND = { heal = true, buff = true, shield = true, taunt = true }
	local function answer(inst: any, room: any, boss: any, g: any, player: Player, kind: string, radius: number)
		local now = os.clock()
		local p = g.pages[X.L.lifeOf(X.H.sessions[player])]
		if not p or now - p.answered < T.between then
			return
		end
		p.answered = now
		g.answers = (g.answers or 0) + 1
		local mark = T.answer + (if inst.measureHelp == "td_waited" then T.waited else 0)
		show(g.m, "answer", mark)
		local function strike(after: number)
			later(inst, g, after, function()
				local at = nil
				for _, q in X.playersAt(inst) do
					if q.player == player then
						at = q.at
					end
				end
				if not at then
					return
				end
				local floorY = room.layout.floorY
				if LONG[kind] then
					local dir = toward(g.at, at, g.face)
					tele(inst, "line", V3(g.at.X, floorY, g.at.Z) + dir * 4, blow("answer", { dir = dir, length = flat(g.at, at) + 24, width = 13 }), mark, g.m.def.dmg, g.m)
				elseif ROUND[kind] then
					tele(inst, "ring", V3(at.X, floorY, at.Z), blow("answer", { radius = 24, inner = 9 }), mark, g.m.def.dmg, g.m)
				elseif kind == "string" then
					local dir = toward(g.at, at, g.face)
					tele(inst, "cone", V3(g.at.X, floorY, g.at.Z), blow("answer", { dir = dir, radius = math.max(34, flat(g.at, at) + 12), angle = 64 }), mark, g.m.def.dmg, g.m)
				else
					tele(inst, "circle", V3(at.X, floorY, at.Z), blow("answer", { radius = math.clamp(radius, 10, 16) }), mark, g.m.def.dmg, g.m)
				end
			end)
		end
		strike(0)
		if stageOf(boss) >= 2 then
			strike(T.second)
		end
	end
	-- somebody used a move (HunterLive castAbility, through D.noteCast)
	function W.cast(inst: any, boss: any, player: Player, ab: any)
		local g = boss.audit
		local room = inst.rooms[inst.at]
		if not g or not ab or not ab.id or not room or not alive(inst, g) then
			return
		end
		local now = os.clock()
		if g.reading or room.holdUntil or now < (g.openUntil or 0) then
			return
		end
		local session = X.H.sessions[player]
		local life = session and X.L.lifeOf(session)
		if not life then
			return
		end
		local p, stage = pageOf(g, life), math.min(stageOf(boss), 2)
		wet(p, now)
		p.blows = 0
		for i, l in p.lines do
			if l.id == ab.id then
				-- (it has that one already)
				p.dull[ab.id] = now + T.dullFor
				p.fresh = 0
				p.repeats = (p.repeats or 0) + 1
				table.remove(p.lines, i)
				table.insert(p.lines, { id = ab.id, name = ab.name or ab.id, untilT = now + T.dry[stage] })
				once(inst, g, "again", "It had that one written down. It answers with your own move!", "danger")
				answer(inst, room, boss, g, player, tostring(ab.kind), tonumber(ab.radius) or 12)
				send(player, p, now, "again")
				return
			end
		end
		p.dull[ab.id] = nil
		p.fresh += 1
		table.insert(p.lines, { id = ab.id, name = ab.name or ab.id, untilT = now + T.dry[stage] })
		while #p.lines > T.lines[stage] do
			table.remove(p.lines, 1)
		end
		if p.fresh >= T.fill and now >= (g.nextOpen or 0) then
			g.nextOpen = now + T.openEvery
			g.filled = (g.filled or 0) + 1
			p.fresh, p.lines = 0, {}
			show(g.m, "full", T.open)
			once(inst, g, "full", "The page is full! It has to turn it. Hit it now!", "good")
			openUp(inst, boss, g, T.open)
			send(player, p, now, "full")
			return
		end
		send(player, p, now, "new")
	end

	function W.boss(inst: any, room: any, boss: any)
		local m = boss.m
		local root = m.model.PrimaryPart
		local layout = room.layout
		local at = if root then V3(root.Position.X, layout.floorY, root.Position.Z) else layout.center
		local near = layout.near or (layout.center + V3(0, 0, 10))
		local face = V3(0, 0, if near.Z >= at.Z then 1 else -1)
		local g: any = {
			m = m, at = at, face = face, told = {}, bag = 0, pages = {}, first = {}, fromT = nil, up = if root then root.Position.Y - layout.floorY else 8, right = 0,
		}
		boss.audit = g
		m.busyUntil = math.huge
		m.noTurn = true
		-- (its desks: where it came in, and one in each quarter)
		local c, s = layout.center, layout.size
		g.desks = { at }
		for _, q in { { -1, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 } } do
			table.insert(g.desks, V3(c.X + q[1] * s.X * 0.2, layout.floorY, c.Z + q[2] * s.Y * 0.18))
		end
		g.desk = 1
		pcall(function()
			m.model:PivotTo(CFrame.lookAt(root.Position, root.Position + face))
			root.Anchored = true
			m.model:SetAttribute("Auditor", true)
			game:GetService("CollectionService"):AddTag(m.model, "Auditor") -- (client/MeasureLook)
		end)
		local under = m.guard or X.H.guardHit
		m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local now = os.clock()
			local p = life and g.pages[life]
			local move = x.byCast and x.byCast.id
			local own = move ~= nil or x.byBlow == true
			if move and p and (p.dull[move] or 0) > now then
				amount *= T.dull
			end
			local got, soaked = under(x, amount, crit, life)
			-- (it doesn't fall before it has read you back; and never holds out longer than KEEP[3] seconds)
			local hp = X.hpOf(x)
			local least = boss.maxHp * (if not g.reading then T.keep[1] elseif not g.readOut then T.keep[2] else 0)
			if got > 0 and least > 0 and hp - got < least then
				g.keptAt = g.keptAt or now
				if now - g.keptAt < T.keep[3] then
					got = math.max(0, hp - least)
				end
			end
			if own and life then
				p = p or pageOf(g, life)
				p.hitAt = now
				if g.fromT and now - g.fromT < 16 then
					table.insert(g.first, now - g.fromT)
				end
				if x.byBlow == true and not g.reading and now >= (g.openUntil or 0) and not room.holdUntil then
					p.blows += 1
					if p.blows >= T.blows then
						p.blows = 0
						p.strings = (p.strings or 0) + 1
						for player in X.L.walking do
							local session = X.H.sessions[player]
							if session and X.L.lifeOf(session) == life then
								once(inst, g, "blows", "Only your weapon? It can write that down too. Mix a move in!", "danger")
								task.defer(answer, inst, room, boss, g, player, "string", 12)
							end
						end
					end
				end
			end
			return got, soaked
		end
	end

	-- ── its own blows ──
	local DO: any = {}
	W.blows = DO
	function DO.blots(inst: any, room: any, g: any, _here: { any }, stage: number): number
		local n = if stage >= 2 then 4 else 3
		show(g.m, "blots", 1.1)
		for k = 0, n - 1 do
			later(inst, g, k * 0.55, function()
				for i, p in X.playersAt(inst) do
					local was = g.seen and g.seen[p.player]
					local go = if was then V3(p.at.X - was.X, 0, p.at.Z - was.Z) else V3(0, 0, 0)
					local to = if k % 2 == 1 and go.Magnitude > 1 then p.at + go.Unit * math.min(12, go.Magnitude * 2) else p.at
					tele(inst, "circle", V3(to.X, room.layout.floorY, to.Z), blow("blots", { radius = 9 + (i + k) % 3 }), 1.1, g.m.def.dmg, g.m)
				end
			end)
		end
		return n * 0.55 + 0.9
	end
	function DO.lines(inst: any, room: any, g: any, here: { any }, stage: number): number
		-- (written across the room, from its side to yours, and every line has the same gap)
		show(g.m, "lines", 1.3)
		local layout = room.layout
		local wide, deep, gap = layout.size.X - 6, layout.size.Y - 8, 20
		local n = math.max(4, math.floor(deep / 17))
		local x0, half = layout.center.X - wide / 2, wide / 2 - gap / 2 - 3
		local p = here[g.bag % #here + 1]
		local way = if g.bag % 2 == 0 then 1 else -1
		local x = p.at.X + way * (14 + (g.bag * 5) % 9)
		if math.abs(x - layout.center.X) > half then
			x = p.at.X - way * 17
		end
		x = math.clamp(x, layout.center.X - half, layout.center.X + half)
		local function write(after: number, mid: number, down: boolean)
			for i = 1, n do
				later(inst, g, after + (i - 1) * 0.26, function()
					local k = if down then i else n + 1 - i
					local z = layout.center.Z - deep / 2 + (k - 0.5) * deep / n
					local a, b = mid - gap / 2 - x0, x0 + wide - (mid + gap / 2)
					if a > 4 then
						tele(inst, "line", V3(x0, layout.floorY, z), blow("lines", { dir = V3(1, 0, 0), length = a, width = 9 }), 1.3, g.m.def.dmg, g.m)
					end
					if b > 4 then
						tele(inst, "line", V3(mid + gap / 2, layout.floorY, z), blow("lines", { dir = V3(1, 0, 0), length = b, width = 9 }), 1.3, g.m.def.dmg, g.m)
					end
				end)
			end
		end
		write(0, x, true)
		if stage >= 2 then
			local x2 = math.clamp(if x > layout.center.X then x - 30 else x + 30, layout.center.X - half, layout.center.X + half)
			write(n * 0.26 + 0.7, x2, false)
			return n * 0.52 + 1.6
		end
		return n * 0.26 + 0.9
	end
	function DO.cross(inst: any, room: any, g: any, _here: { any }, stage: number): number
		show(g.m, "cross", 1.1, "slam")
		local n = if stage >= 2 then 3 else 2
		local long = 90
		for k = 0, n - 1 do
			later(inst, g, k * 1.0, function()
				for i, p in X.playersAt(inst) do
					if i > 3 then
						break
					end
					for s = 0, 1 do
						local a = math.rad(45 * (k % 2) + 90 * s + 20)
						local dir = V3(math.cos(a), 0, math.sin(a))
						tele(inst, "line", V3(p.at.X, room.layout.floorY, p.at.Z) - dir * (long / 2), blow("cross", { dir = dir, length = long, width = 8 }), 1.1, g.m.def.dmg, g.m)
					end
				end
			end)
		end
		return n * 1.0 + 0.6
	end
	function DO.stamp(inst: any, _room: any, g: any, _here: { any }, stage: number): number
		show(g.m, "stamp", 1.15, "slam")
		tele(inst, "circle", g.at, blow("stamp", { radius = 23 }), 1.15, g.m.def.dmg, g.m)
		later(inst, g, 0.8, function()
			tele(inst, "ring", g.at, blow("stamp", { radius = 48, inner = 23 }), 1.15, g.m.def.dmg, g.m)
		end)
		if stage >= 2 then
			later(inst, g, 1.6, function()
				tele(inst, "circle", g.at, blow("stamp", { radius = 23 }), 1.05, g.m.def.dmg, g.m)
			end)
			return 2.8
		end
		return 2.0
	end
	function DO.turn(inst: any, _room: any, g: any, here: { any }, stage: number): number
		-- (a page turned over the whole room: the way through is behind it, where it has just been)
		show(g.m, "turn", 1.2)
		local p = here[g.bag % #here + 1]
		local d0 = toward(g.at, p.at, g.face)
		local a0 = math.atan2(d0.Z, d0.X)
		local way = if g.bag % 2 == 0 then 1 else -1
		local n = if stage >= 2 then 6 else 4
		for k = 0, n - 1 do
			later(inst, g, k * 0.62, function()
				local a = a0 + way * k * math.rad(84)
				tele(inst, "cone", g.at, blow("turn", { radius = 82, angle = 88, dir = V3(math.cos(a), 0, math.sin(a)) }), 1.2, g.m.def.dmg, g.m)
			end)
		end
		return n * 0.62 + 0.8
	end
	function DO.jab(inst: any, _room: any, g: any, here: { any }): boolean
		for _, p in here do
			if flat(p.at, g.at) < 20 then
				show(g.m, "jab", 0.75, "slam")
				local dir = toward(g.at, p.at, g.face)
				tele(inst, "line", g.at, blow("jab", { dir = dir, length = 34, width = 11 }), 0.75, g.m.def.dmg, g.m)
				return true
			end
		end
		return false
	end
	function DO.desk(inst: any, _room: any, g: any, here: { any }): number
		-- (never where somebody already stands in its shadow; the one furthest from where it is)
		local best, far = nil, -1
		for i, d in g.desks do
			local n = flat(d, g.at)
			for _, p in here do
				n -= if flat(p.at, d) < 12 then 40 else 0
			end
			if i ~= g.desk and n + (g.bag * i) % 5 > far then
				best, far = i, n + (g.bag * i) % 5
			end
		end
		if not best then
			return 0.3
		end
		local to = g.desks[best]
		show(g.m, "desk", T.desk.mark)
		tele(inst, "circle", to, blow("move", { radius = 13 }), T.desk.mark, g.m.def.dmg, g.m)
		later(inst, g, T.desk.mark, function()
			g.desk, g.at = best, to
			g.moved = (g.moved or 0) + 1
			pcall(function()
				local p = V3(to.X, to.Y + g.up, to.Z)
				g.m.model:PivotTo(CFrame.lookAt(p, p + g.face))
			end)
		end)
		return T.desk.mark + 0.5
	end
	-- (and like every boss at the top it is on that list; what it has is its own, so nothing is added to it)
	local Rules = script.Parent.Parent:FindFirstChild("BossRules")
	if Rules then
		pcall(function()
			(require(Rules) :: any).add("measure_auditor", { always = true, learns = false, last = false, moves = {} })
		end)
	end

	-- ── the last tenth: it reads you back ──
	-- what the start of the fight looked like, five windows of it: true where somebody struck
	function W.recall(g: any): { boolean }
		local R, out, struck = T.read, {}, 0
		for i = 1, R.n do
			local a = R.from + (i - 1) * R.window
			local hit = false
			for _, t in g.first do
				if t >= a and t < a + R.window then
					hit = true
				end
			end
			out[i] = hit
			struck += if hit then 1 else 0
		end
		-- (never all of one kind: that would be no reading, only a wait)
		if struck >= R.n - 1 then
			out[2], out[4] = false, false
		elseif struck <= 1 then
			out[1], out[4] = true, true
		end
		return out
	end
	local function readBack(inst: any, room: any, boss: any, g: any): number
		local R = T.read
		g.reading = true
		local list = W.recall(g)
		g.list = list
		show(g.m, "read", R.n * R.beat)
		X.say(inst, "It's reading you back. Where you STRUCK, wait. Where you WAITED, strike!", "danger")
		for player in inst.players do
			pcall(function()
				X.L.event:FireClient(player, { fx = "auditPage", lines = {}, fresh = 0, of = 0, what = "reads" })
			end)
		end
		for k = 1, R.n do
			local struck = list[k]
			later(inst, g, 1 + (k - 1) * R.beat, function()
				g.beatAt = os.clock()
				pcall(function()
					g.m.model:SetAttribute("AuditorReads", if struck then "YOU STRUCK" else "YOU WAITED")
					g.m.model:SetAttribute("AuditorLine", k)
				end)
			end)
			later(inst, g, 1 + k * R.beat - 0.12, function()
				for _, p in X.playersAt(inst) do
					local life = X.L.lifeOf(X.H.sessions[p.player])
					local page = pageOf(g, life)
					local from = (g.beatAt or 0) + (if struck then R.grace else 0)
					local hit = (page.hitAt or 0) >= from
					if hit == struck then
						-- (you did what it says you do)
						g.right = (g.right or 0) + 1
						tele(inst, "circle", V3(p.at.X, room.layout.floorY, p.at.Z), blow("read", { radius = 12 }), R.mark, g.m.def.dmg, g.m)
					else
						g.wrong = (g.wrong or 0) + 1
					end
				end
			end)
		end
		local all = 1 + R.n * R.beat + 0.3
		later(inst, g, all, function()
			g.readOut = true
			pcall(function()
				g.m.model:SetAttribute("AuditorReads", nil)
			end)
			X.say(inst, "The rest of the page is blank. It has nothing left to read. Now!", "good")
			openUp(inst, boss, g, T.openLast)
		end)
		return all + T.openLast
	end

	function W.step(inst: any, room: any, boss: any, now: number)
		local g = boss.audit
		if not g then
			return
		end
		local m = g.m
		m.busyUntil = math.huge
		if room.holdUntil or (m.inertUntil or 0) > now then
			g.nextAt = math.max(g.nextAt or 0, now + 1)
			return
		end
		local here = X.playersAt(inst)
		if #here == 0 then
			return
		end
		g.fromT = g.fromT or now
		-- (it turns to whoever is nearest, a little at a time)
		local near = here[1]
		for _, p in here do
			if flat(p.at, g.at) < flat(near.at, g.at) then
				near = p
			end
		end
		local want = toward(g.at, near.at, g.face)
		if want:Dot(g.face) < 0.995 then
			local a, b = math.atan2(g.face.X, g.face.Z), math.atan2(want.X, want.Z)
			local d = (b - a + math.pi) % (2 * math.pi) - math.pi
			a += math.clamp(d, -0.22, 0.22)
			g.face = V3(math.sin(a), 0, math.cos(a))
			pcall(function()
				local p = V3(g.at.X, g.at.Y + g.up, g.at.Z)
				m.model:PivotTo(CFrame.lookAt(p, p + g.face))
			end)
		end
		once(inst, g, "start", "It writes down your last three moves. Don't use the same one again while it's on the page.", nil)
		local stage = stageOf(boss)
		if stage >= 3 and not g.reading then
			g.nextAt = now + readBack(inst, room, boss, g)
			return
		end
		if now < (g.nextAt or 0) or now < (g.openUntil or 0) then
			return
		end
		g.deskAt = g.deskAt or now + T.desk.first
		local took
		g.bag += 1
		if now >= g.deskAt then
			g.deskAt = now + T.desk.every
			took = DO.desk(inst, room, g, here)
		elseif g.bag % 2 == 1 and DO.jab(inst, room, g, here) then
			took = 0.75
		else
			g.turnN = (g.turnN or 0) + 1
			local bag = BAG[(math.floor((g.turnN - 1) / 5) % #BAG) + 1]
			took = DO[bag[(g.turnN - 1) % 5 + 1]](inst, room, g, here, stage)
		end
		g.seen = {}
		for _, p in here do
			g.seen[p.player] = p.at
		end
		g.nextAt = now + took + math.max(0.35, T.gap[stage] - 1.2)
	end

	function W.line(_inst: any, boss: any): string
		local g = boss.audit
		if g and g.reading then
			return if g.readOut then "The Auditor: nothing left to read" else "The Auditor: do the opposite of what it reads"
		end
		return "The Auditor: never the same move twice"
	end
	function W.free(inst: any, _boss: any)
		for player in inst.players or {} do
			pcall(function()
				X.L.event:FireClient(player, { fx = "auditPage", lines = {}, fresh = 0, of = 0, what = "over" })
			end)
		end
	end
	return W
end

return Auditor
