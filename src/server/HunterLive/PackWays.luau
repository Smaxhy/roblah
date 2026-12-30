--[[
	THE WAYS THEY FIGHT (BitLeveling, server; hung on PackMind, which MonsterAI asks). Ten of them, by family,
	so that a hall of boars isn't a hall of wolves. Whatever one does is seen before it lands, and each of
	them has a weak moment that you can learn. None of it makes a blow harder or lets more of them land: what
	is added here takes the place of the blows of those whose turn it is.

	  ram     stands off and paws the ground; it runs the whole length of the line on the floor. Dodged, it goes
	          into the wall or a pillar at the end of it and sticks there
	  nip     round you at a run, in from the side, one bite, and out again. Its leap missed, it rolls over
	  throw   those who wait their turn throw something in an arc: a ring shows where it comes down
	  wall    stands between you and those of its kin who shoot, its shield up: a light blow from the front
	          counts half. A heavy one knocks the shield aside for a while; from behind there is none
	  burrow  a mound comes after you, stops, and a ring shows where it comes up. It missed you: it is dizzy
	  step    is gone; a ring opens where it will strike, and then it is there
	  swarm   they hum round you, all together; a ring at your feet; all of them come down on it. Stepped out of,
	          they lie in a heap
	  feign   falls down dead, but its eyes glow. Left there it gets up again; struck there it takes double
	  horn    half of the hall is down: one of them blows for help, and two come. A blow stops it
	  heavy   one huge blow; when it finds nobody, it leans on its knees and pants

		Pack.wayOf(m) -> string?                              its way (nil: it has none of its own)
		Pack.way(m, kind, target, pos, dist, now, ctx) -> true?    once a beat; true: it is busy with it
		Pack.stand(m, pos, away, dist, now, ctx) -> Vector3?  where it waits its turn (nil: as all of them do)
		Pack.run(m, from, dir, dist, sp) -> { len, wall }?    how far a ram runs
		Pack.ran(m, hit, run, now, ctx)                       it is at the end of it
		Pack.missed(m, sp, now, ctx)                          a big move of its found nobody
		Pack.struck(m, now)   Pack.out(m, pos, away)          it bit: out, and round to the other side
		Pack.wall(m, from, heavy, now) -> 0.5 | "down" | nil  a blow meets its shield
		Pack.brace(m, untilT, now)                            a heavy blow is drawn back in front of it
		Pack.help(g, now, ctx)                                the horn
	A fault in one of them switches the ways off for that hall (`wayless`); the pack goes on without them.
	`tools` comes from MonsterAI: schedule, area, fx, zone, START, KEEP_AWAY, windOf.
]]
local FAMILY: { [string]: string } = {
	boars = "ram", beetles = "ram", woolhorns = "ram", gloomhorns = "ram", minotaurs = "ram", rollbacks = "ram",
	wolves = "nip", hounds = "nip", great_cats = "nip", lycans = "nip", scorpions = "nip", anglers = "nip",
	goblins = "throw", kobolds = "throw", gremlins = "throw", cinderfolk = "throw", gourdlings = "throw", lizardfolk = "throw",
	dwarves = "wall", hermits = "wall", shellbacks = "wall", constructs = "wall", totems = "wall", glimmersnails = "wall",
	orreries = "wall", high_orcs = "wall", sporefolk = "wall", aquatic = "wall",
	dark_elves = "step", ice_elves = "step", masques = "step", glassborn = "step",
	vermin = "swarm", wasps = "swarm", harpies = "swarm", ants = "swarm", skyrays = "swarm", rimemoths = "swarm", foldwings = "swarm",
	undead = "feign", marionettes = "feign",
	ogres = "heavy", trolls = "heavy", giants = "heavy", golems = "heavy", bears = "heavy", demons = "heavy",
}
-- one kind's own, where it isn't its family's
local KIND: { [string]: string } = {
	goblin_wolfrider = "ram", kobold_cartrusher = "ram", orc_boar_rider = "ram", tin_soldier = "ram", ant_soldier = "ram", merfolk_warrior = "ram",
	hobgoblin = "wall", orc_raider = "wall", lizardman_crocguard = "wall", clinker_brute = "heavy", gremlin_wrecker = "heavy",
	spiderling = "swarm", brine_crab = "swarm", straw_guard = "feign", field_reaper = "heavy", clockwork_hound = "nip",
}
-- what a way asks of a kind to have at all
local NEEDS: { [string]: string } = { ram = "charge", wall = "shield" }
-- who comes when one of them blows the horn
local HELP: { [string]: string } = {
	goblins = "goblin", orcs = "orc_scout", high_orcs = "orc_raider", gremlins = "gremlin_tinker", lizardfolk = "lizardman",
	gourdlings = "gourd_sprout", demons = "imp", minotaurs = "goblin",
}
local THROWN: { [string]: { any } } = {
	goblins = { "boulder", 0.8, { 140, 130, 118 } }, kobolds = { "boulder", 0.7, { 150, 126, 96 } }, lizardfolk = { "boulder", 0.8, { 120, 130, 110 } },
	gremlins = { "boulder", 0.7, { 170, 160, 140 } }, cinderfolk = { "ball", 0.8, { 255, 140, 40 } }, gourdlings = { "ball", 0.9, { 255, 160, 60 } },
}
local OPEN = 1.3 -- what a blow counts on one in its weak moment
local RAM = { past = 20, most = 44, stuck = 1.9, slide = 0.6, room = 15 }
local THROW = { windup = 0.6, speed = 42, radius = 4, mult = 0.7, near = 10, far = 38, each = { 6, 9 }, all = 2.4 }
local WALL = { counts = 0.5, down = 4, open = 1.6 }
local SWARM = { first = { 2.4, 3.8 }, every = { 6, 8.5 }, hum = 0.85, mark = 0.85, go = 0.4, heap = 1.5, radius = 6.5, mult = 1.15, from = 3, most = 6, ring = 13 }
local FEIGN = { at = 0.42, time = 3.2, chance = 0.6, most = 2 } -- (most: in one hall, or it is no surprise)
local HORN = { after = 4, takes = 1.9, health = 0.45, blow = 0.6, chance = 0.45 } -- (chance: that a hall has one at all)
-- a big move that found nobody: way, what kind of move -> seconds, and what it looks like
local MISS: { [string]: { [string]: { any } } } = {
	heavy = { aoe = { 1.2, "spent" } },
	nip = { jump = { 0.9, "tumble" } },
	step = { blink = { 0.7, "spent" } },
}

return function(Pack: any)
	Pack.WAYS = { FAMILY = FAMILY, KIND = KIND, HELP = HELP, RAM = RAM, THROW = THROW, WALL = WALL, SWARM = SWARM, FEIGN = FEIGN, HORN = HORN, OPEN = OPEN }
	for _, k in { "runs", "stuck", "nips", "throws", "walls", "braced", "smashed", "dizzy", "steps", "swarms", "heaps", "feigns", "found", "horns", "broken", "helped", "spent", "wayless" } do
		Pack.count[k] = 0
	end
	local COUNT = Pack.count
	local function flat(v: Vector3): Vector3
		return Vector3.new(v.X, 0, v.Z)
	end
	local function rootOf(m: any): any
		return m.model and m.model.PrimaryPart
	end
	local function up(m: any): boolean
		return m.model ~= nil and m.model.Parent ~= nil and m.model.PrimaryPart ~= nil and m.hum.Health > 0 -- (a body without its middle is out of it)
	end
	local function turned(v: Vector3, a: number): Vector3
		return Vector3.new(v.X * math.cos(a) - v.Z * math.sin(a), 0, v.X * math.sin(a) + v.Z * math.cos(a))
	end
	local function v3(v: Vector3): { number }
		return { v.X, v.Y, v.Z }
	end
	local function pick(r: { number }, ctx: any): number
		return r[1] + ctx.rand() * (r[2] - r[1])
	end
	local function tell(m: any, id: string)
		local g = m.formation
		if g and g.tell then
			pcall(g.tell, id)
		end
	end
	-- (its weak moment: it stands there with stars about its head, and what you deal counts more)
	local function weak(m: any, now: number, seconds: number, look: string)
		m.busyUntil = math.max(m.busyUntil or 0, now + seconds)
		m.openUntil = now + seconds
		m.dartUntil = nil
		Pack.act(m, look)
		local r = rootOf(m)
		if r and Pack.ctx then
			local s = m.def.size or 1
			Pack.ctx.move(m, r.CFrame.Position) -- (it stands where it is: whatever it was running to waits)
			Pack.tools.fx(Pack.ctx, { what = "packweak", at = v3(r.CFrame.Position + Vector3.new(0, r.Size.Y * 0.5 + s * 1.1, 0)), t = seconds, size = s })
		end
	end
	-- (whatever fails in here stays in here: this hall goes on without its ways)
	local function safe(name: string, f: (...any) -> ...any)
		Pack[name] = function(m: any, ...: any): any
			local g = m.formation or m
			if g.wayless then
				return nil
			end
			local ok, out = pcall(f, m, ...)
			if ok then
				return out
			end
			g.wayless = true
			COUNT.wayless += 1
			warn("[PackWays] off for this hall: " .. name .. ": " .. tostring(out))
			for _, o in g.list or {} do
				pcall(Pack.unway, o)
			end
			return nil
		end
	end
	function Pack.unway(m: any)
		if m.walling then
			m.walling = nil
			m.model:SetAttribute("Guarding", nil)
		end
		m.feignTill, m.openUntil, m.nips = nil, nil, nil
		if m.baseSpeed and m.hum then
			m.hum.WalkSpeed = m.baseSpeed
		end
	end
	function Pack.wayOf(m: any): string?
		local w = m.wayIs
		if w == nil then
			w = KIND[tostring(m.kind)] or FAMILY[tostring(m.def.family or "")] or false
			local need = w and NEEDS[w]
			if need and not table.find(m.def.sp or {}, need) then
				w = false
			end
			m.wayIs = w
		end
		return w or nil
	end

	-- ══ RAM ══
	safe("run", function(m, from: Vector3, dir: Vector3, dist: number, _)
		if Pack.wayOf(m) ~= "ram" then
			return nil
		end
		local len, wall = math.min(dist + RAM.past, RAM.most), false
		local half = if m.footing then m.footing.r else 1 + (m.def.size or 1) * 1.2
		local L = m.leash
		if L then
			for _, q in { { dir.X, from.X - L.center.X, L.size.X / 2 }, { dir.Z, from.Z - L.center.Z, L.size.Y / 2 } } do
				if math.abs(q[1]) > 0.05 then
					local edge = q[3] - 1 - half
					local t = ((if q[1] > 0 then edge else -edge) - q[2]) / q[1]
					if t > 0 and t < len then
						len, wall = t, true
					end
				end
			end
		end
		local eyes = not L and Pack.ctx and Pack.ctx.navigation
		if eyes and not eyes.visible(from, from + dir * (len + half)) then
			-- (in the street a house, a wall or a parked car ends its run: how far off is it)
			local a, b = 0, len + half
			for _ = 1, 5 do
				local mid = (a + b) / 2
				if eyes.visible(from, from + dir * mid) then
					a = mid
				else
					b = mid
				end
			end
			len, wall = math.max(3, a - half), true
		end
		for _, o in m.obstacles or {} do
			local rel = Vector3.new(o.x - from.X, 0, o.z - from.Z)
			local t = rel:Dot(dir)
			local off = (rel - dir * t).Magnitude
			local r = o.r + half * 0.8
			if t > 0 and off < r then
				local meets = t - math.sqrt(r * r - off * off)
				if meets > 2 and meets < len then
					len, wall = meets, true
				end
			end
		end
		COUNT.runs += 1
		Pack.act(m, "paw")
		return { len = math.max(4, len), wall = wall }
	end)
	safe("ran", function(m, hit: boolean, run: any, now: number, ctx: any)
		if hit or not up(m) then
			return nil
		end
		if not run.wall then
			m.busyUntil = now + RAM.slide
			Pack.act(m, "skid")
			return nil
		end
		weak(m, now, RAM.stuck, "stuck")
		COUNT.stuck += 1
		local r = rootOf(m)
		Pack.tools.fx(ctx, { what = "packstuck", at = v3(r.CFrame.Position + r.CFrame.LookVector * (r.Size.Z * 0.5 + 0.6)), size = m.def.size })
		tell(m, "ram")
		return nil
	end)

	-- ══ A BIG MOVE THAT FOUND NOBODY ══
	safe("missed", function(m, sp: any, now: number, _)
		if not up(m) then
			return nil
		end
		if sp.mech == "burrow" then
			weak(m, now, 1.4, "dizzy")
			COUNT.dizzy += 1
			tell(m, "burrow")
			return nil
		end
		local w = Pack.wayOf(m)
		local q = w and MISS[w] and MISS[w][sp.mech]
		if q then
			weak(m, now, q[1], q[2])
			COUNT.spent += 1
			if w == "heavy" then
				tell(m, "heavy")
			end
		end
		return nil
	end)

	-- ══ NIP ══
	safe("struck", function(m, now: number)
		if Pack.wayOf(m) == "nip" then
			m.nips = true
			m.dartUntil = now + Pack.tools.windOf(m) + 1.05
			m.way = -(m.way or 1)
			COUNT.nips += 1
		end
		return nil
	end)
	safe("out", function(m, pos: Vector3, away: Vector3)
		if Pack.wayOf(m) ~= "nip" then
			return nil
		end
		return Pack.inside(m, pos + turned(away, (m.way or 1) * 0.95) * ((m.def.reach or 6) + 8))
	end)

	-- ══ WHERE ONE WAITS ══
	safe("stand", function(m, pos: Vector3, away: Vector3, dist: number, now: number, ctx: any)
		local w = Pack.wayOf(m)
		if w == "ram" then
			-- (it wants room to run)
			if dist < 24 and now > (m.pawT or 0) then
				m.pawT = now + 1.8 + ctx.rand() * 1.6
				Pack.act(m, "paw")
			end
			return Pack.inside(m, pos + turned(away, (m.way or 1) * 0.16) * RAM.room)
		elseif w == "wall" and m.walling and (now + (m.flank or 0) * 4) % 8 < 5 then
			-- (in front of whoever of its kin shoots)
			local here = rootOf(m).CFrame.Position
			local ward, wd = nil, 55
			for _, o in m.formation.list or {} do
				if o ~= m and up(o) and Pack.tools.KEEP_AWAY[o.def.beh] and not o.unaware then
					local d = flat(rootOf(o).CFrame.Position - here).Magnitude
					if d < wd then
						ward, wd = o, d
					end
				end
			end
			if ward then
				local to = flat(rootOf(ward).CFrame.Position - pos)
				if to.Magnitude > 12 then
					return pos + to.Unit * math.clamp((m.def.reach or 6) + 3, 7, to.Magnitude - 4)
				end
			end
		end
		return nil
	end)

	-- ══ WALL ══
	safe("wall", function(m, from: Vector3, heavy: boolean, now: number)
		if not m.walling then
			return nil
		end
		local r = rootOf(m)
		local off = flat(from - r.CFrame.Position)
		if off.Magnitude > 0.5 and r.CFrame.LookVector:Dot(off.Unit) < 0.2 then
			return nil -- (from the side, or from behind)
		end
		if not heavy then
			tell(m, "wall")
			return WALL.counts
		end
		m.walling, m.wallDown = nil, now + WALL.down
		m.model:SetAttribute("Guarding", nil)
		weak(m, now, WALL.open, "tumble")
		COUNT.smashed += 1
		return "down"
	end)

	-- (a heavy blow is drawn back in front of it: up with the shield. It won't hold, and that is a fine sight)
	safe("brace", function(m, untilT: number, now: number)
		if Pack.wayOf(m) ~= "wall" or m.walling or m.unaware or now < (m.wallDown or 0) or (m.busyUntil or 0) > now or (m.stunUntil or 0) > now then
			return nil
		end
		m.braceTill = untilT + 0.35
		m.walling = true
		m.model:SetAttribute("Guarding", true)
		COUNT.braced += 1
		return nil
	end)

	-- ══ EACH WAY'S OWN BEAT ══
	local WAY: any = {}
	function WAY.wall(m: any, _: any, target: any, _: Vector3, dist: number, now: number)
		local lanes = m.formation[target]
		local mine = lanes and lanes.turns and lanes.turns.on[m]
		local want = now > (m.wallDown or 0) and (now < (m.braceTill or 0) or dist < 50 and not (mine and dist < (m.def.reach or 6) + 4))
		if want ~= (m.walling == true) then
			m.walling = want or nil
			m.model:SetAttribute("Guarding", want or nil)
			COUNT.walls += if want then 1 else 0
		end
		return nil
	end
	function WAY.throw(m: any, kind: any, target: any, pos: Vector3, dist: number, now: number, ctx: any)
		local T = Pack.tools
		local lanes = m.formation[target]
		if not m.waitsNow or not lanes or T.KEEP_AWAY[m.def.beh] or dist < THROW.near or dist > THROW.far or now < (m.throwT or 0) or now < (lanes.throwT or 0) then
			return nil
		end
		m.throwT = now + 0.6
		local here = rootOf(m).CFrame.Position
		if ctx.navigation and not ctx.navigation.visible(here, pos) then
			return nil
		end
		-- (where it comes down takes the place of a blow: never one more of them)
		if not Pack.slot(lanes, now + THROW.windup + math.max(0.5, dist / THROW.speed)) then
			return nil
		end
		m.throwT, lanes.throwT = now + pick(THROW.each, ctx), now + THROW.all
		local look = THROWN[tostring(m.def.family)] or THROWN.goblins
		T.START.lob(m, { id = "stone", name = "Thrown Stone", mech = "lob", windup = THROW.windup, speed = THROW.speed, radius = THROW.radius, mult = THROW.mult, tele = "Casting", kind = look[1], size = look[2], c = look[3] }, {
			kind = kind, victim = target, pos = pos,
			live = function(): Vector3?
				return ctx.whereIs and ctx.whereIs(kind, target) or pos
			end,
		}, ctx)
		COUNT.throws += 1
		return true
	end
	function WAY.feign(m: any, _: any, _: any, _: Vector3, _: number, now: number, ctx: any)
		if m.feignTill then
			m.feignTill = nil
			Pack.act(m, "start") -- (up again)
			return nil
		end
		if m.feigned or (m.formation and m.formation.simple) or m.lead or m.elite or m.summoned or m.hum.Health > m.hum.MaxHealth * FEIGN.at or m.shakenUntil then
			return nil
		end
		m.feigned = true
		local g = m.formation
		if (g.feigns or 0) >= FEIGN.most or ctx.rand() > FEIGN.chance then
			return nil
		end
		g.feigns = (g.feigns or 0) + 1
		m.feignTill = now + FEIGN.time
		m.busyUntil = now + FEIGN.time
		ctx.move(m, rootOf(m).CFrame.Position)
		Pack.act(m, "feign")
		COUNT.feigns += 1
		tell(m, "feign")
		return true
	end
	-- (all of them together: the hum, the ring, down on it, and the heap)
	function WAY.swarm(m: any, kind: any, target: any, pos: Vector3, dist: number, now: number, ctx: any)
		local g, T = m.formation, Pack.tools
		local q = g.swarm
		if not q then
			q = { at = now + pick(SWARM.first, ctx) }
			g.swarm = q
		end
		if (q.on and now < q.on) or now < q.at or dist > 32 or now < (g.bigTill or 0) then
			return nil
		end
		local with = {}
		for _, o in g.list or {} do
			local r = up(o) and rootOf(o)
			if r and #with < SWARM.most and not (o.elite or o.mid or o.boss or o.unaware or o.shakenUntil) and Pack.wayOf(o) == "swarm" and not T.KEEP_AWAY[o.def.beh] and (o.busyUntil or 0) <= now and (o.stunUntil or 0) <= now and (o.retreatUntil or 0) <= now and flat(r.CFrame.Position - pos).Magnitude < 38 then
				table.insert(with, o)
			end
		end
		if #with < SWARM.from then
			q.at = now + 1
			return nil
		end
		local land = now + SWARM.hum + SWARM.mark
		q.on, q.at = land + 0.2, land + pick(SWARM.every, ctx)
		COUNT.swarms += 1
		-- (nobody else strikes meanwhile: this is the pack's one blow)
		local lanes = g[target]
		if type(lanes) == "table" and lanes.nextSwing then
			lanes.nextSwing = math.max(lanes.nextSwing, land + 0.5)
		end
		local function where(): Vector3
			return ctx.whereIs and ctx.whereIs(kind, target) or pos
		end
		for k, o in with do
			local off = flat(rootOf(o).CFrame.Position - pos)
			off = if off.Magnitude > 0.1 then off.Unit else turned(Vector3.new(1, 0, 0), k)
			o.busyUntil = land + 0.3
			o.hum.WalkSpeed = (o.baseSpeed or o.hum.WalkSpeed) * 1.5
			ctx.move(o, Pack.inside(o, pos + turned(off, 0.3 * (o.way or 1)) * SWARM.ring))
			Pack.act(o, "hum")
		end
		T.fx(ctx, { what = "packhum", at = v3(pos), n = #with, t = SWARM.hum })
		local aim = pos
		T.schedule(now + SWARM.hum, function()
			aim = where()
			T.fx(ctx, { what = "tele_ring", at = v3(aim), r = SWARM.radius, t = SWARM.mark, c = { 255, 90, 60 } })
			for _, o in with do
				if up(o) then
					T.zone(o, { shape = "circle", at = aim, r = SWARM.radius, untilT = land + 0.1 })
					break
				end
			end
		end)
		T.schedule(land - SWARM.go, function()
			for _, o in with do
				if up(o) and (o.stunUntil or 0) <= ctx.now then
					o.hum.WalkSpeed = math.max(o.baseSpeed or 16, flat(aim - rootOf(o).CFrame.Position).Magnitude / SWARM.go)
					ctx.move(o, aim)
				end
			end
		end)
		T.schedule(land, function()
			local one = nil
			for _, o in with do
				o.hum.WalkSpeed = o.baseSpeed or o.hum.WalkSpeed
				if up(o) and (o.stunUntil or 0) <= ctx.now and flat(rootOf(o).CFrame.Position - aim).Magnitude < SWARM.radius + 6 then
					one = one or o
				end
			end
			if not one then
				return -- (you had them all on the floor before they came)
			end
			T.fx(ctx, { what = "dust", at = v3(aim), r = SWARM.radius, c = { 200, 190, 160 } })
			local n = T.area(one, aim, SWARM.radius, SWARM.mult, ctx, { id = "swarm", mech = "swarm" })
			for _, o in with do
				if up(o) then
					if n == 0 then
						weak(o, ctx.now, SWARM.heap, "dizzy")
					else
						o.busyUntil = ctx.now + 0.35
						Pack.act(o, nil)
					end
				end
			end
			if n == 0 then
				COUNT.heaps += 1
				tell(one, "swarm")
			end
		end)
		return true
	end
	-- (five more, that several of them do together)
	local K: any = { flat = flat, rootOf = rootOf, up = up, turned = turned, v3 = v3, pick = pick, tell = tell, weak = weak, WAY = WAY }
	do
		local ok, why = pcall(function()
			(require(script.Parent:WaitForChild("PackWays2")) :: any)(Pack, K)
		end)
		if ok then
			for k, v in Pack.WAYS2.FAMILY do
				FAMILY[k] = FAMILY[k] or v
			end
			for k, v in Pack.WAYS2.KIND do
				KIND[k] = v
			end
		else
			warn("[PackWays] without the five that they do together: " .. tostring(why))
		end
	end
	safe("way", function(m, kind: any, target: any, pos: Vector3, dist: number, now: number, ctx: any)
		if K.volley and Pack.tools.KEEP_AWAY[m.def.beh] and K.volley(m, kind, target, pos, dist, now, ctx) then
			return true
		end
		local w = Pack.wayOf(m)
		local f = w and WAY[w]
		return f and f(m, kind, target, pos, dist, now, ctx) or nil
	end)

	-- ══ THE HORN ══ (once a hall: when half of them are down)
	safe("help", function(g, now: number, ctx: any)
		if g.hornDone or not g.awake or now - g.awake < HORN.after then
			return nil
		end
		local H = g.hornBy
		if H then
			if not up(H) or H.hum.Health < g.hornHp - 0.5 or (H.stunUntil or 0) > now or (H.interruptAt or -1) > g.hornAt then
				-- (a blow in time: it chokes on it)
				g.hornBy, g.hornDone = nil, "broken"
				COUNT.broken += 1
				if up(H) then
					weak(H, now, 1.2, "tumble")
				end
				local r = rootOf(H)
				if r then
					Pack.tools.fx(ctx, { what = "packhornbroke", at = v3(r.CFrame.Position) })
				end
			elseif now >= g.hornAt + HORN.takes then
				g.hornBy, g.hornDone = nil, "blown"
				local kind = HELP[tostring(H.def.family)]
				local here = rootOf(H).CFrame.Position
				for k = -1, 1, 2 do
					-- (small ones; called up, so they are gone when the last of the hall's own has fallen)
					local s = ctx.spawn(kind, Pack.inside(H, here + Vector3.new(k * 5, 0, 2)), H)
					if s then
						s.hum.MaxHealth = math.max(1, H.hum.MaxHealth * HORN.health)
						s.hum.Health = s.hum.MaxHealth
						s.lastHp = s.hum.Health
						s.def = table.clone(s.def)
						s.def.dmg = H.def.dmg * HORN.blow
						s.leash, s.obstacles, s.ledge, s.wave, s.dungeon, s.home = H.leash, H.obstacles, H.ledge, H.wave, H.dungeon, H.home
						s.formation, s.called = g, true
						Pack.meet(s, now)
						Pack.rush(s, now)
						COUNT.helped += 1
					end
				end
			end
			return nil
		end
		if g.boss then
			g.hornDone = "a boss's" -- (it has calls of its own)
			return nil
		end
		if g.simple then
			g.hornDone = "a new Hunter's" -- (one new thing at a time: DungeonFirst.FROM)
			return nil
		end
		-- (half of them are down, and two or more are left)
		if (g.left or 0) < 2 or (g.left or 0) > #g.list * 0.5 then
			return nil
		end
		if g.hornMay == nil then
			g.hornMay = ctx.rand() < HORN.chance
		end
		if not g.hornMay then
			g.hornDone = "none here"
			return nil
		end
		local best, far = nil, -1
		for _, m in g.list do
			if up(m) and HELP[tostring(m.def.family)] and not (m.elite or m.lead or m.summoned or m.boss or m.mid or m.disguised or m.shakenUntil) and (m.busyUntil or 0) <= now and (m.stunUntil or 0) <= now and now - (m.hitT or -99) > 1.2 then
				local r = rootOf(m)
				local near = 999
				for _, v in ctx.hunters and ctx.hunters() or {} do
					near = math.min(near, (v.pos - r.CFrame.Position).Magnitude)
				end
				if near < 200 and near > far then
					best, far = m, near
				end
			end
		end
		if not best then
			return nil
		end
		g.hornBy, g.hornAt, g.hornHp = best, now, best.hum.Health
		best.busyUntil = now + HORN.takes + 0.2
		ctx.move(best, rootOf(best).CFrame.Position)
		Pack.act(best, "horn")
		COUNT.horns += 1
		Pack.tools.fx(ctx, { what = "packhorn", at = v3(rootOf(best).CFrame.Position), t = HORN.takes })
		tell(best, "horn")
		return nil
	end)
end
