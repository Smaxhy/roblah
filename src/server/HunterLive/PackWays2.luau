--[[
	FIVE MORE WAYS TO FIGHT (BitLeveling, server; hung on PackWays, whose head says how all of them work). These are
	what several of a pack do TOGETHER: one of them begins it, each has its place, and while it goes on nobody else of
	them strikes, so it is the pack's one blow and never one more.

	  volley  all who shoot draw at once: a row of rings across you. One struck while it draws lets its arrow go, and its
	          ring is empty. Afterwards they all have to reload
	  chain   two of them, a line between them at your ankles, and they walk it over you: jump it, or strike one of the
	          two and it snaps. Got over it, and they stand there dizzy
	  rank    shoulder to shoulder, beating their weapons, and then all of them run: a lane for each. One struck down
	          leaves a gap. Out of the way, and they skid past with their backs to you
	  breath  a deep breath, and it sweeps from one side to the other in front of it: a slice lights up for each part.
	          Go round behind it, or through where it has already been; then it coughs
	  hop     hop, hop, HOP: three jumps in time, the last one comes down on your place. It missed: flat on the floor

	What each does stands in `K` from PackWays (weak, tell, COUNT, WAY ...); `Pack.together(g, now)` says whether a
	pack is free to begin one.
]]
local FAMILY: { [string]: string } = {
	spiders = "chain", elementals = "chain", orreries = "chain", totems = "chain", driftjellies = "chain",
	orcs = "rank", centaurs = "rank", mantises = "rank", forest_elves = "rank",
	drakes = "breath", dragonkin = "breath", basilisks = "breath", naga = "breath", centipedes = "breath",
	slimes = "hop", plants = "hop", sporefolk = "hop",
}
local KIND: { [string]: string } = {
	dwarf_berserker = "rank", dwarf_stonebreaker = "rank", high_orc_berserker = "rank", acid_snail = "breath", dropjelly = "hop",
	gloomfawn = "hop", peg_totem = "hop", mandrake = "hop", abyss_serpent = "breath",
}
-- (who shoots does it by what it is, not by its family; a chain may be held by those who cast, too)
local VOLLEY = { from = 3, most = 5, first = { 2.5, 5 }, every = { 9, 12 }, draw = 1.05, fly = 0.55, radius = 3.9, apart = 8.6, mult = 0.8, reload = 1.4, near = 9, far = 75 }
local CHAIN = { first = { 2, 4 }, every = { 9, 12 }, half = 10, off = 15, set = 1.15, wait = 0.35, run = 28, speed = 14, mult = 0.9, high = 1.3, weak = 1.5, near = 45, torn = 7 }
local RANK = { from = 3, most = 4, first = { 1.5, 3.5 }, every = { 9, 12 }, off = 14, apart = 5.2, set = 0.9, beat = 0.95, half = 2.4, run = 28, speed = 40, mult = 1, weak = 1.25, near = 34 }
local BREATH = { first = { 1.5, 4 }, every = { 8, 11 }, wind = 0.85, step = 0.42, parts = 3, angle = 17, len = 17, mult = 0.85, weak = 1.6, near = 19 }
local HOP = { first = { 0.5, 3 }, every = { 6, 9 }, each = 0.5, last = 0.9, radius = 4.6, mult = 1, weak = 1.4, near = 30, all = 1.2 }
-- what the line between two of them is made of, and what comes out of one that breathes
local LINE: { [string]: any } = { spiders = "web", orreries = "gear", totems = "gear" }
local TINT: { [string]: { number } } = {
	spiders = { 236, 240, 248 }, orreries = { 255, 214, 130 }, totems = { 255, 200, 120 }, driftjellies = { 150, 210, 255 }, elementals = { 140, 220, 255 },
	drakes = { 255, 140, 50 }, dragonkin = { 255, 120, 40 }, basilisks = { 190, 210, 150 }, naga = { 120, 200, 255 }, centipedes = { 150, 230, 90 }, glimmersnails = { 150, 230, 90 }, aquatic = { 150, 220, 255 },
}

return function(Pack: any, K: any)
	local flat, rootOf, up, turned, v3, pick, tell, weak = K.flat, K.rootOf, K.up, K.turned, K.v3, K.pick, K.tell, K.weak
	local COUNT, WAY = Pack.count, K.WAY
	for _, k in { "volleys", "emptied", "reloads", "chains", "snapped", "jumped", "ranks", "gaps", "skids", "breaths", "coughs", "hops", "flats" } do
		COUNT[k] = 0
	end
	Pack.WAYS2 = { FAMILY = FAMILY, KIND = KIND, VOLLEY = VOLLEY, CHAIN = CHAIN, RANK = RANK, BREATH = BREATH, HOP = HOP }

	-- is the pack free to begin something together
	function Pack.together(g: any, now: number): boolean
		return now >= (g.bigTill or 0) and not (g.swarm and g.swarm.on and now < g.swarm.on)
	end
	-- (it begins: nobody else of them strikes or shoots till it is over)
	local function begin(g: any, target: any, land: number, over: number)
		g.bigTill = over
		local lanes = g[target]
		if type(lanes) == "table" and lanes.nextSwing then
			lanes.nextSwing = math.max(lanes.nextSwing, land + 0.35)
			lanes.nextShot = math.max(lanes.nextShot or 0, land + 0.6)
		end
	end
	local function free(o: any, now: number): boolean
		return up(o) and not (o.elite or o.mid or o.boss or o.unaware or o.shakenUntil or o.disguised or o.summoned or o.feignTill) and (o.busyUntil or 0) <= now and (o.stunUntil or 0) <= now and (o.retreatUntil or 0) <= now and (o.openUntil or 0) <= now
	end
	-- (thrown off it since it began, or down)
	local function lost(o: any, since: number, now: number): boolean
		return not up(o) or (o.stunUntil or 0) > now or (o.interruptAt or -1) >= since
	end
	-- (a clock of its own for each kind of thing a pack does)
	local function due(g: any, name: string, T: any, now: number, ctx: any): boolean
		g.clocks = g.clocks or {}
		if not g.clocks[name] then
			g.clocks[name] = now + pick(T.first, ctx)
		end
		return now >= g.clocks[name] and Pack.together(g, now)
	end
	local function live(kind: any, target: any, pos: Vector3, ctx: any): () -> Vector3
		return function()
			return ctx.whereIs and ctx.whereIs(kind, target) or pos
		end
	end
	local function look(o: any, at: Vector3)
		local r = rootOf(o)
		local here = r.CFrame.Position
		local to = Vector3.new(at.X, here.Y, at.Z)
		if (to - here).Magnitude > 0.1 then
			r.CFrame = CFrame.lookAt(here, to)
		end
	end
	-- (to a place of its own in so many seconds; back to its own pace afterwards)
	local function take(o: any, to: Vector3, seconds: number, ctx: any)
		local d = flat(to - rootOf(o).CFrame.Position).Magnitude
		o.hum.WalkSpeed = math.clamp(d / math.max(0.2, seconds), 6, 46)
		ctx.move(o, to)
	end
	local function calm(o: any)
		if o.hum and o.hum.Parent then
			o.hum.WalkSpeed = o.baseSpeed or o.hum.WalkSpeed
		end
	end
	local function strikeOnce(o: any, v: any, mult: number, ctx: any, id: string)
		Pack.tools.strike(o, v, mult, ctx, { id = id, mech = id })
		tell(o, id) -- (it caught you: what to do about it, once in a life)
	end

	-- ══ VOLLEY ══
	function K.volley(m: any, kind: any, target: any, pos: Vector3, _: number, now: number, ctx: any): boolean?
		local g, T = m.formation, Pack.tools
		if not due(g, "volley", VOLLEY, now, ctx) then
			return nil
		end
		g.clocks.volley = now + 1
		local with, mid = {}, Vector3.zero
		for _, o in g.list or {} do
			local r = free(o, now) and T.KEEP_AWAY[o.def.beh] and o.def.basic and rootOf(o)
			if r and #with < VOLLEY.most then
				local off = flat(r.CFrame.Position - pos).Magnitude
				if off > VOLLEY.near and off < VOLLEY.far and (not ctx.navigation or ctx.navigation.visible(r.CFrame.Position, pos)) then
					table.insert(with, o)
					mid += r.CFrame.Position
				end
			end
		end
		local lanes = g[target]
		local land = now + VOLLEY.draw + VOLLEY.fly
		if #with < VOLLEY.from or type(lanes) ~= "table" or not lanes.nextSwing or not Pack.slot(lanes, land) then
			return nil
		end
		g.clocks.volley = land + pick(VOLLEY.every, ctx)
		begin(g, target, land, land + VOLLEY.reload)
		COUNT.volleys += 1
		local way = flat(pos - mid / #with)
		way = if way.Magnitude > 0.5 then way.Unit else Vector3.new(0, 0, 1)
		local side = Vector3.new(-way.Z, 0, way.X)
		local rings = {}
		for i, o in with do
			-- (one of them is on you, the others to both sides of it, with room to stand between)
			local at = pos + side * (i - math.ceil(#with / 2)) * VOLLEY.apart
			rings[i] = at
			look(o, at)
			ctx.move(o, rootOf(o).CFrame.Position)
			o.busyUntil = land + 0.1
			Pack.act(o, "draw")
			T.fx(ctx, { what = "tele_ring", at = v3(at), r = VOLLEY.radius, t = land - now, c = { 255, 80, 60 } })
			T.zone(o, { shape = "circle", at = at, r = VOLLEY.radius, untilT = land + 0.1 })
		end
		T.fx(ctx, { what = "packdraw", at = v3(mid / #with), n = #with, t = VOLLEY.draw })
		local loosed = {}
		T.schedule(now + VOLLEY.draw, function()
			for i, o in with do
				if lost(o, now, ctx.now) then
					COUNT.emptied += 1
				else
					loosed[i] = true
					local sp = T.S[o.def.basic] or {}
					local from = rootOf(o).CFrame.Position + Vector3.new(0, rootOf(o).Size.Y * 0.5 + (o.def.size or 1) * 0.8, 0)
					T.fx(ctx, { what = "shot", at = v3(from), to = v3(rings[i]), t = VOLLEY.fly, kind = sp.kind or "arrow", size = sp.size, c = sp.c, lob = true })
				end
			end
		end)
		T.schedule(land, function()
			for i, o in with do
				if loosed[i] and o.model and o.model.Parent then
					T.area(o, rings[i], VOLLEY.radius, VOLLEY.mult, ctx, { id = "volley", mech = "volley" })
				end
			end
			for _, o in with do
				if up(o) then
					weak(o, ctx.now, VOLLEY.reload, "reload")
				end
			end
			COUNT.reloads += 1
			tell(with[1], "volley")
		end)
		return true
	end

	-- ══ CHAIN ══
	function WAY.chain(m: any, kind: any, target: any, pos: Vector3, dist: number, now: number, ctx: any)
		local g, T = m.formation, Pack.tools
		if dist > CHAIN.near or kind ~= "player" or not due(g, "chain", CHAIN, now, ctx) then
			return nil
		end
		g.clocks.chain = now + 0.8
		local here = rootOf(m).CFrame.Position
		local mate, md = nil, 55
		for _, o in g.list or {} do
			if o ~= m and free(o, now) and Pack.wayOf(o) == "chain" then
				local d = flat(rootOf(o).CFrame.Position - here).Magnitude
				if d < md then
					mate, md = o, d
				end
			end
		end
		if not mate then
			return nil
		end
		local away = flat((here + rootOf(mate).CFrame.Position) / 2 - pos)
		away = if away.Magnitude > 1 then away.Unit else Vector3.new(0, 0, 1)
		local side = Vector3.new(-away.Z, 0, away.X)
		local a, b = Pack.inside(m, pos + away * CHAIN.off + side * CHAIN.half), Pack.inside(mate, pos + away * CHAIN.off - side * CHAIN.half)
		if (a - b).Magnitude < CHAIN.half or flat((a + b) / 2 - pos).Magnitude < 7 then
			return nil -- (no room for it here)
		end
		if flat(here - a).Magnitude + flat(rootOf(mate).CFrame.Position - b).Magnitude > flat(here - b).Magnitude + flat(rootOf(mate).CFrame.Position - a).Magnitude then
			m, mate = mate, m
		end
		local go = now + CHAIN.set + CHAIN.wait
		local run = CHAIN.run
		for _, q in { { m, a }, { mate, b } } do
			-- (never into the wall behind you)
			local ends = Pack.inside(q[1], q[2] - away * CHAIN.run)
			run = math.min(run, flat(ends - q[2]).Magnitude)
		end
		local over = go + run / CHAIN.speed
		local reaches = go + flat((a + b) / 2 - pos):Dot(away) / CHAIN.speed
		local lanes = g[target]
		if type(lanes) ~= "table" or not lanes.nextSwing or not Pack.slot(lanes, reaches) then
			return nil
		end
		g.clocks.chain = over + pick(CHAIN.every, ctx)
		begin(g, target, over, over + CHAIN.weak)
		COUNT.chains += 1
		local family = tostring(m.def.family)
		local pair = { m, mate }
		take(m, a, CHAIN.set, ctx)
		take(mate, b, CHAIN.set, ctx)
		for _, o in pair do
			o.busyUntil = over + 0.2
			Pack.act(o, "hold")
		end
		g.chainN = (g.chainN or 0) + 1
		local id = tostring(m.id or "") .. ":" .. g.chainN .. ":" .. math.floor(now * 10)
		T.fx(ctx, { what = "packline", at = v3((a + b) / 2), id = id, a = m.model, b = mate.model, from = v3(a), to = v3(b), way = v3(-away), set = CHAIN.set, wait = CHAIN.wait, run = run / CHAIN.speed, speed = CHAIN.speed, c = TINT[family], kind = LINE[family] or "spark" })
		local function snap(why: string)
			local r = rootOf(m) or rootOf(mate) -- (neither: both are gone, and so is the hall perhaps)
			T.fx(ctx, { what = "packlineoff", at = v3(if r then r.CFrame.Position else (a + b) / 2), id = id, why = why, c = TINT[family] })
		end
		local hit: { [any]: boolean } = {}
		local stand: { [any]: number }, air: { [any]: number } = {}, {}
		local was: number? = nil
		local cleared = false
		local function step()
			-- (one of them caught on something and the other walked on)
			local torn = ctx.now > go and up(m) and up(mate) and math.abs(flat(rootOf(m).CFrame.Position - rootOf(mate).CFrame.Position):Dot(away)) > CHAIN.torn
			if torn or lost(m, now, ctx.now) or lost(mate, now, ctx.now) then
				-- (one of the two is struck off it: it snaps, and the other sits down hard)
				snap("cut")
				COUNT.snapped += 1
				for _, o in pair do
					calm(o)
					if up(o) then
						weak(o, ctx.now, CHAIN.weak, "tumble")
					end
				end
				tell(if up(m) then m else mate, "chain")
				return
			end
			local pa, pb = rootOf(m).CFrame.Position, rootOf(mate).CFrame.Position
			local line = flat((pa + pb) / 2):Dot(away)
			if ctx.now >= go then
				for _, v in T.players(ctx, (pa + pb) / 2, CHAIN.half + 14) do
					stand[v.victim] = math.min(stand[v.victim] or v.pos.Y, v.pos.Y)
					local along = flat(v.pos - pb):Dot(side)
					local mine = flat(v.pos):Dot(away)
					local high = math.max(v.pos.Y, air[v.victim] or v.pos.Y) -- (a beat is a quarter of a second)
					air[v.victim] = v.pos.Y
					local crossed = was and (was - mine) * (line - mine) <= 0 or math.abs(line - mine) < 1.4
					if crossed and not hit[v.victim] and along > -0.5 and along < flat(pa - pb):Dot(side) + 0.5 then
						if high - stand[v.victim] > CHAIN.high then
							hit[v.victim] = true -- (over it)
							cleared = true
							COUNT.jumped += 1
							T.fx(ctx, { what = "packjumped", at = v3(v.pos) })
						else
							hit[v.victim] = true
							g.chainHit = true
							strikeOnce(m, v, CHAIN.mult, ctx, "chain")
						end
					end
				end
			end
			was = line
			if ctx.now < over then
				T.schedule(ctx.now + 0.1, step)
				return
			end
			snap("over")
			for _, o in pair do
				calm(o)
				if cleared or next(hit) == nil then
					weak(o, ctx.now, CHAIN.weak, "dizzy")
				end
			end
			if cleared then
				tell(m, "chain")
			end
		end
		T.schedule(now + 0.1, step)
		T.schedule(go, function()
			for i, o in pair do
				if up(o) and not lost(o, now, ctx.now) then
					o.hum.WalkSpeed = CHAIN.speed
					ctx.move(o, (if i == 1 then a else b) - away * run)
				end
			end
		end)
		return true
	end

	-- ══ RANK ══
	function WAY.rank(m: any, _: any, target: any, pos: Vector3, dist: number, now: number, ctx: any)
		local g, T = m.formation, Pack.tools
		if T.KEEP_AWAY[m.def.beh] or dist > RANK.near or not due(g, "rank", RANK, now, ctx) then
			return nil
		end
		g.clocks.rank = now + 0.8
		local with, mid = {}, Vector3.zero
		for _, o in g.list or {} do
			local r = #with < RANK.most and free(o, now) and Pack.wayOf(o) == "rank" and not T.KEEP_AWAY[o.def.beh] and rootOf(o)
			if r and flat(r.CFrame.Position - pos).Magnitude < RANK.near + 12 then
				table.insert(with, o)
				mid += r.CFrame.Position
			end
		end
		if #with < RANK.from then
			return nil
		end
		local away = flat(mid / #with - pos)
		away = if away.Magnitude > 1 then away.Unit else flat(rootOf(m).CFrame.Position - pos).Unit
		local side = Vector3.new(-away.Z, 0, away.X)
		-- (each to the place nearest to it: sorted along the line)
		table.sort(with, function(x, y)
			return flat(rootOf(x).CFrame.Position):Dot(side) < flat(rootOf(y).CFrame.Position):Dot(side)
		end)
		local spots = {}
		for i, o in with do
			spots[i] = Pack.inside(o, pos + away * RANK.off + side * (i - (#with + 1) / 2) * RANK.apart)
			if i > 1 and flat(spots[i] - spots[i - 1]).Magnitude < RANK.apart * 0.6 then
				return nil -- (no room for a line)
			end
		end
		if flat(spots[1] - pos).Magnitude < 8 then
			return nil
		end
		local go = now + RANK.set + RANK.beat
		local land = go + RANK.off / RANK.speed
		local lanes = g[target]
		if type(lanes) ~= "table" or not lanes.nextSwing or not Pack.slot(lanes, land) then
			return nil
		end
		local run = flat(Pack.inside(m, spots[1] - away * RANK.run, 5) - spots[1]).Magnitude
		local over = go + run / RANK.speed
		g.clocks.rank = over + pick(RANK.every, ctx)
		begin(g, target, land, over + RANK.weak)
		COUNT.ranks += 1
		for i, o in with do
			o.busyUntil = over + 0.1
			take(o, spots[i], RANK.set, ctx)
		end
		local set = false
		T.schedule(now + RANK.set, function()
			set = true
			for i, o in with do
				if not lost(o, now, ctx.now) then
					local at = rootOf(o).CFrame.Position
					look(o, at - away * 10)
					ctx.move(o, at)
					Pack.act(o, "beat")
					-- (its own lane, lit from where it stands: struck down now, it leaves a gap)
					T.fx(ctx, { what = "tele_line", at = v3(at), to = v3(at - away * run), r = RANK.half, t = RANK.beat, c = { 255, 100, 60 } })
					T.zone(o, { shape = "line", at = at, dir = -away, len = run, r = RANK.half, untilT = over })
					spots[i] = at
				end
			end
			T.fx(ctx, { what = "packrank", at = v3(mid / #with), n = #with, t = RANK.beat })
		end)
		local hit = {}
		T.schedule(go, function()
			local runs = {}
			for i, o in with do
				if lost(o, now, ctx.now) or not set then
					COUNT.gaps += 1
				else
					table.insert(runs, { o = o, from = spots[i] })
					o.hum.WalkSpeed = RANK.speed
					ctx.move(o, spots[i] - away * run)
				end
			end
			local function step()
				for _, q in runs do
					local o = q.o
					if not lost(o, now, ctx.now) then
						-- (whoever stood on the piece of its lane that it has run since the last beat)
						local here = rootOf(o).CFrame.Position
						local was, is = q.at or 0, -flat(here - q.from):Dot(away)
						q.at = is
						for _, v in ctx.targets(q.from - away * (was + is) / 2, math.abs(is - was) / 2 + RANK.half + 6) do
							local rel = flat(v.pos - q.from)
							local along = -rel:Dot(away)
							if not hit[v.victim] and math.abs(rel:Dot(side)) < RANK.half + 0.4 and along > was - 2 and along < is + 4 then
								hit[v.victim] = true
								strikeOnce(o, v, RANK.mult, ctx, "rank")
							end
						end
					end
				end
				if ctx.now < over then
					T.schedule(ctx.now + 0.1, step)
					return
				end
				for _, o in with do
					calm(o)
				end
				for _, q in runs do
					if up(q.o) and next(hit) == nil then
						weak(q.o, ctx.now, RANK.weak, "spent")
					end
				end
				if next(hit) == nil and #runs > 0 then
					COUNT.skids += 1
					tell(with[1], "rank")
				end
			end
			step()
		end)
		return true
	end

	-- ══ BREATH ══
	function WAY.breath(m: any, _: any, target: any, pos: Vector3, dist: number, now: number, ctx: any)
		local g, T = m.formation, Pack.tools
		if m.waitsNow or dist > BREATH.near or now < (m.breathT or 0) or not due(g, "breath", BREATH, now, ctx) then
			return nil
		end
		local last = now + BREATH.wind + BREATH.step * (BREATH.parts - 1)
		local lanes = g[target]
		if type(lanes) ~= "table" or not lanes.nextSwing or not Pack.slot(lanes, now + BREATH.wind) then
			return nil
		end
		m.breathT = last + pick(BREATH.every, ctx)
		g.clocks.breath = last + 2.5
		begin(g, target, last, last + 0.4)
		COUNT.breaths += 1
		local at = rootOf(m).CFrame.Position
		local dir = flat(pos - at)
		dir = if dir.Magnitude > 0.1 then dir.Unit else flat(rootOf(m).CFrame.LookVector).Unit
		look(m, pos)
		ctx.move(m, at)
		m.busyUntil = last + 0.3
		m.model:SetAttribute("BreathSide", if (m.way or 1) > 0 then 1 else -1)
		Pack.act(m, "inhale")
		local len = BREATH.len + (m.def.size or 1) * 2
		local from = if (m.way or 1) > 0 then 1 else -1
		local tint = TINT[tostring(m.def.family)] or { 255, 140, 50 }
		local hit = {}
		for i = 1, BREATH.parts do
			local d = turned(dir, from * (i - (BREATH.parts + 1) / 2) * math.rad(BREATH.angle * 2))
			local when = now + BREATH.wind + BREATH.step * (i - 1)
			T.fx(ctx, { what = "tele_cone", at = v3(at), dir = v3(d), len = len, angle = BREATH.angle, t = when - now, c = tint })
			T.zone(m, { shape = "cone", at = at, dir = d, len = len, angle = BREATH.angle, untilT = when + 0.1 })
			T.schedule(when, function()
				if lost(m, now, ctx.now) then
					return
				end
				look(m, at + d * 10)
				local mouth = rootOf(m).CFrame.Position + Vector3.new(0, (m.def.size or 1) * 1.2, 0) + d * (m.def.size or 1)
				T.fx(ctx, { what = "cone", at = v3(mouth), dir = v3(d), len = len, angle = BREATH.angle, t = 0.45, c = tint })
				local cosA = math.cos(math.rad(BREATH.angle + 2))
				for _, v in ctx.targets(at + d * len * 0.5, len * 0.75) do
					local rel = flat(v.pos - at)
					if not hit[v.victim] and rel.Magnitude <= len and (rel.Magnitude < 1.5 or rel.Unit:Dot(d) >= cosA) then
						hit[v.victim] = true
						strikeOnce(m, v, BREATH.mult, ctx, "breath")
					end
				end
				if i == BREATH.parts and next(hit) == nil then
					weak(m, ctx.now, BREATH.weak, "spent")
					COUNT.coughs += 1
					tell(m, "breath")
				end
			end)
		end
		return true
	end

	-- ══ HOP ══
	function WAY.hop(m: any, kind: any, target: any, pos: Vector3, dist: number, now: number, ctx: any)
		local g, T = m.formation, Pack.tools
		if dist > HOP.near or dist < 5 or now < (m.hopT or 0) or not due(g, "hop", HOP, now, ctx) then
			return nil
		end
		local drop = now + HOP.each * 2
		local land = drop + HOP.last
		local lanes = g[target]
		if type(lanes) ~= "table" or not lanes.nextSwing or not Pack.slot(lanes, land) then
			return nil
		end
		m.hopT = land + pick(HOP.every, ctx)
		g.clocks.hop = land + HOP.all
		COUNT.hops += 1
		local where = live(kind, target, pos, ctx)
		m.busyUntil = land + 0.15
		Pack.act(m, "hop")
		-- (two short ones, nearer and nearer)
		local function short()
			if lost(m, now, ctx.now) then
				return
			end
			local here = rootOf(m).CFrame.Position
			local off = flat(where() - here)
			look(m, where())
			take(m, here + (if off.Magnitude > 1 then off.Unit else Vector3.zero) * math.clamp((off.Magnitude - 6) / 2, 0, 9), HOP.each, ctx)
		end
		short()
		T.schedule(now + HOP.each, short)
		T.schedule(drop, function()
			if lost(m, now, ctx.now) then
				calm(m)
				return
			end
			local aim = where()
			local r = HOP.radius + (m.def.size or 1) * 0.6
			T.fx(ctx, { what = "tele_ring", at = v3(aim), r = r, t = HOP.last, c = { 255, 90, 60 } })
			T.zone(m, { shape = "circle", at = aim, r = r, untilT = land + 0.1 })
			look(m, aim)
			take(m, aim, HOP.last, ctx)
			T.schedule(land, function()
				calm(m)
				if lost(m, now, ctx.now) then
					return
				end
				local at = rootOf(m).CFrame.Position
				if flat(at - aim).Magnitude > 7 then
					return -- (something held it on the way)
				end
				T.fx(ctx, { what = "dust", at = v3(aim), r = r, c = { 200, 190, 160 } })
				if T.area(m, aim, r, HOP.mult, ctx, { id = "hop", mech = "hop" }) == 0 then
					weak(m, ctx.now, HOP.weak, "flat")
					COUNT.flats += 1
				end
				tell(m, "hop")
			end)
		end)
		return true
	end
end
