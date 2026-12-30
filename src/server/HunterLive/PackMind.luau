--[[
	A PACK WITH A MIND (BitLeveling, server; Npcs.stepMonsters and MonsterAI ask it). The ordinary monsters
	of a hall: what they do until they notice you, and how they come at you together. It changes no
	Health and no damage.

	  BEFORE      they sleep, eat, keep the door, walk a round, quarrel. Each notices for itself: by sight in
	              0.6 to 2.5 seconds, the nearer the sooner (behind its back or asleep only close by), at
	              once when it is hit. The first one shouts, and the rest wake one after another
	  TURNS       three to five are on you, by the rank; the others go round you, wait, and feint. Whoever
	              has had its turn gives way to the one who waited longest, but never while you are at it.
	              Those who are on you strike the oftener, so the blows a minute stay what they were
	  LANDING     one blow at a time lands on one Hunter (two when there are many of them), and one from
	              behind is heard and seen half a second before it falls
	  TWO SIDES   they don't come in a heap: half of them round your left, half round your right; one of
	              them hangs back and watches, until there are few or somebody has hit it. A badly wounded
	              one falls back to the others, once, holding its side
	  ASLEEP      whoever sleeps, eats or quarrels hasn't its mind on you: the first blow of a Hunter's own counts
	              double on it, once. One that sleeps hears you only from close by, and is slower to its feet
	  THE LEADER  a pack of four and more has one: the strongest of the ordinary ones, a head taller, with a
	              crown (client/PackMoves). It keeps watch while the others sleep; then it points at you, and
	              those who wait their turn come at a run. When it falls the hall loses heart: nobody strikes
	              for a second, they shake for two or three (a blow counts a third more), one in six runs and
	              comes back, and from then on they come one fewer at a time and take a tenth more. Put down
	              first, it leaves a crystal for certain
	  NOBODY      awake, with nobody to go for, they prowl about their hall
	  HABIT       every family has one that you can learn (Pack.HABIT)
	  WAY         and a way to fight, with a weak moment in it (server/HunterLive/PackWays)

		Pack.meet(m, now)                      the first time it is stepped: is it awake
		Pack.before(m, now, ctx) -> boolean    true: it hasn't noticed anybody yet (nothing else is asked of it)
		Pack.rouse(m, now, ctx, first?, at?)   it wakes; the first one shouts
		Pack.tick(g, now, ctx)                 once a beat for a hall: has its leader fallen
		Pack.open(m, now, own) -> number       how much a blow counts on it just now (asleep, no heart left)
		Pack.fellFirst(m) -> boolean           the one with the crown fell while most of its pack still stood
		Pack.lost(m, here, pos, now) -> Vector3?    it has lost heart: where it goes (nil: it stands and shakes)
		Pack.prowl(m, now, ctx) -> Vector3     awake, and nobody there to go for
		Pack.waits(m, kind, target, lanes, dist, now, ctx) -> boolean    it isn't this one's turn
		Pack.circle(m, tgt, pos, away, dist, lanes, now, ctx) -> Vector3    where it goes meanwhile
		Pack.sweep(m, goal, away, dist) -> Vector3    from its own side, while it is still coming
		Pack.pace(lanes) -> number             how much sooner those whose turn it is strike again
		Pack.slot(lanes, land) -> boolean      nothing else lands just then
		Pack.behind(tgt, root) -> boolean      it stands where you don't look
		Pack.show(m, tgt, pos, away, now) -> Vector3?   and where it goes before it strikes: round to your side
		Pack.got(m, tgt, now, ctx)             a blow of its landed      Pack.shot(m, pos, away, now, ctx)   it shot
		Pack.inside(m, p) -> Vector3           the same place, but never in the hall's walls
	MonsterAI asks all of it through MonsterAI.ask: whatever fails in here switches it off for that hall, and
	its monsters fight as they did before there was one. `formation.plain` does the same on purpose (a break
	in the street, a class trial, practice, a Red Gate's forest: they have rules of their own).
	On the model: PackAct with PackAt ("sleep", "eat", "guard", "scrap", "shout", "start", "cower" ...),
	Feint (a counter), Eyes (whom it watches): client/PackMoves draws them on whatever body it has.
]]
local Pack: any = {}

-- by the hall's rank, E to S: how many are on one Hunter at a time, and on all who came together
-- (the first ranks' are weak: four, or a hall drags)
Pack.ON = { 4, 4, 3, 4, 4, 4 }
Pack.ALL = { 5, 5, 6, 7, 8, 8 }
Pack.NOTICE = { min = 0.35, max = 1.5, near = 14, far = 90 } -- seconds, and studs
-- (asleep: from how near it hears you, how long that takes it, and how much later than the others it is on its feet)
-- (late: struck so soon after it woke, it still counts as caught)
Pack.ASLEEP = { near = 9, takes = 0.9, up = { 0.45, 0.95 }, late = 0.4 }
Pack.TURN = { 3.2, 5.2 } -- how long a turn is, when others wait
Pack.SHAKEN = { 1.9, 3 }
Pack.BACK = 1.2 -- seconds: so long one at your back tries to come round before it strikes
Pack.BOLT = 1 / 6
Pack.LATEST = 12 -- seconds: by then a hall is awake, whoever was seen
-- (awake, they come at a run: what their sleep cost is made good, and it looks like what it is)
Pack.RUSH = { by = 1.45, time = 3, till = 3 } -- times its pace, for so long, till it is so near to striking
-- the one with the crown: in packs of so many and more; how much bigger; seconds between two of its signs;
-- how long nobody strikes after its fall; and the share of its pack still up for it to have been "first"
Pack.LEAD = { from = 4, size = 1.16, sign = { 4.5, 7 }, quiet = 1.1, first = 0.6 }
-- what a blow of a Hunter's own counts on one that lies asleep or has its nose in its food (once), on one that
-- has lost heart, and on all of them once there is nobody left to follow
Pack.OPEN = { caught = 2, shaken = 1.3, lost = 1.1 }
-- (how far out of its own reach one waits. In the street there is no wall to hold them to you: they stand nearer, and
-- come straight at you: MonsterAI.step gives them no place of their own about you)
Pack.RING = { out = 2.4, flank = 1.3 }
Pack.STREET = { out = 0.8, flank = 0.6 }
Pack.count = { roused = 0, feints = 0, swaps = 0, shaken = 0, bolts = 0, behind = 0, crowned = 0, signs = 0, caught = 0, first = 0, rounds = 0, shows = 0 }

-- ONE HABIT FOR EVERY FAMILY.
--   stalk   goes round you while you look at it, and comes when you turn your back
--   jeer    hops back and jeers at you when it has got one in
--   line    beats its chest or its shield before it comes the first time, shoulder to shoulder
--   heavy   takes its time: a long look before it moves, and it doesn't give way
--   dart    stands dead still, then rushes
--   stream  comes one close behind the other
--   march   never hurries, never steps back, never feints
--   root    is a tree, a statue, a chest until you are close
--   shift   shoots, and is somewhere else before you look
--   sway    drifts about you, never where it was
local HABIT: { [string]: string } = {
	wolves = "stalk", hounds = "stalk", great_cats = "stalk", lycans = "stalk", foldwings = "stalk", anglers = "stalk",
	goblins = "jeer", kobolds = "jeer", gremlins = "jeer", vermin = "jeer", gourdlings = "jeer", masques = "jeer", carnival = "jeer",
	orcs = "line", high_orcs = "line", dwarves = "line", lizardfolk = "line", constructs = "line", demons = "line", minotaurs = "line", cinderfolk = "line",
	ogres = "heavy", trolls = "heavy", giants = "heavy", bears = "heavy", shellbacks = "heavy", beetles = "heavy", boars = "heavy", rollbacks = "heavy", woolhorns = "heavy", gloomhorns = "heavy", basilisks = "heavy", dragonkin = "heavy",
	spiders = "dart", centipedes = "dart", scorpions = "dart", mantises = "dart", hermits = "dart",
	ants = "stream", wasps = "stream", harpies = "stream", rimemoths = "stream", drakes = "stream", skyrays = "stream",
	undead = "march", slimes = "march", marionettes = "march", glimmersnails = "march",
	plants = "root", golems = "root", totems = "root", sporefolk = "root", orreries = "root",
	ice_elves = "shift", forest_elves = "shift", dark_elves = "shift", centaurs = "shift",
	elementals = "sway", naga = "sway", aquatic = "sway", glassborn = "sway", driftjellies = "sway",
}
Pack.HABIT = HABIT
function Pack.habitOf(m: any): string
	local h = m.habit
	if not h then
		h = HABIT[tostring(m.def.family or "")] or "sway"
		m.habit = h
	end
	return h
end
-- what each kind does while nobody is there: act, how often
local IDLE: { [string]: { any } } = {
	stalk = { "sleep", 4, "eat", 3, "scrap", 2, "walk", 2 },
	jeer = { "scrap", 3, "eat", 3, "sleep", 2, "walk", 2 },
	line = { "guard", 3, "eat", 3, "scrap", 2, "walk", 2, "sleep", 1 },
	heavy = { "sleep", 5, "eat", 3, "walk", 1 },
	dart = { "still", 5, "eat", 2, "walk", 2 },
	stream = { "eat", 4, "walk", 4, "still", 1 },
	march = { "still", 4, "heap", 4, "walk", 2 },
	root = { "still", 1 },
	shift = { "guard", 4, "walk", 3, "sit", 2 },
	sway = { "walk", 5, "still", 3 },
}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function rootOf(m: any): any
	return m.model and m.model.PrimaryPart
end
local function up(m: any): boolean
	return m.model ~= nil and m.model.Parent ~= nil and m.model.PrimaryPart ~= nil and m.hum.Health > 0 -- (a body without its middle is out of it)
end
local function act(m: any, id: string?)
	if m.formation and m.formation.plain then
		return -- (this hall has no mind any more: what was on its way sets nothing on them)
	end
	m.model:SetAttribute("PackAct", id)
	m.model:SetAttribute("PackAt", workspace:GetServerTimeNow())
end
Pack.act = act
-- (the same place, but never in the hall's walls)
function Pack.inside(m: any, p: Vector3, margin: number?): Vector3
	local L = m.leash
	if not L then
		return p
	end
	local x, z = math.max(1, L.size.X / 2 - (margin or 5)), math.max(1, L.size.Y / 2 - (margin or 5))
	return Vector3.new(math.clamp(p.X, L.center.X - x, L.center.X + x), p.Y, math.clamp(p.Z, L.center.Z - z, L.center.Z + z))
end
local function facing(root: any, at: Vector3)
	local here = root.CFrame.Position
	local look = Vector3.new(at.X, here.Y, at.Z)
	if (look - here).Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(here, look)
	end
end

-- somewhere to stroll to, about a place; another one when it is there, or when something stands in its way
local function stroll(m: any, here: Vector3, about: Vector3, near: number, far: number, now: number, ctx: any): Vector3
	local held = m.goTo and now > (m.strollT or 0) and m.strollAt and flat(here - m.strollAt).Magnitude < 0.8
	if now > (m.strollT or 0) then
		m.strollAt, m.strollT = here, now + 0.9
	end
	if not m.goTo or held or flat(m.goTo - here).Magnitude < 3 or now > (m.actT or 0) then
		local ang = ctx.rand() * math.pi * 2
		m.goTo = Pack.inside(m, about + Vector3.new(math.cos(ang), 0, math.sin(ang)) * (near + ctx.rand() * (far - near)))
		m.actT = now + 3 + ctx.rand() * 3
	end
	return if ctx.steer then ctx.steer(m, here, m.goTo) else m.goTo
end

-- ══ BEFORE ══
local function ordinary(m: any): boolean
	return not (m.boss or m.mid or m.watcher or m.only or m.npcHunter or m.summoned or m.rival or m.disguised)
end
function Pack.meet(m: any, now: number)
	local g = m.formation
	m.unaware = false
	g.born = g.born or now
	g.list = g.list or {}
	table.insert(g.list, m)
	if m.boss or m.mid then
		-- (a boss is awake, and so is whoever stands with it)
		g.boss = true
		g.awake = g.awake or now
		for _, o in g.list do
			if o.unaware then
				o.unaware = false
				Pack.stride(o)
				act(o, nil)
			end
		end
	end
	-- (the ones who come later come running; the ones who hunt you through a whole forest are awake; what a
	-- hall's own rule holds still is that rule's: a sleeper, a statue)
	if g.awake or g.hot or now - g.born > 1.2 or not ordinary(m) or m.wave ~= 1 or (m.def.aggro or 90) > 200 or (m.inertUntil or 0) > now + 60 or m.leaveBe then
		-- (out of a breaking Gate they come at a run too: two sides and turns cost them time that nobody should wait for)
		if ordinary(m) and ((m.wave or 0) > 1 or g.street or g.hot) and not m.leaveBe then
			Pack.rush(m, now)
		end
		return
	end
	m.unaware, m.alarm = true, 0
	m.bornHp = m.hum.Health
	m.paceWas = m.hum.WalkSpeed
	m.paceIdle = m.paceWas * 0.42
	m.hum.WalkSpeed = m.paceIdle
end
-- (its own pace again: only what was taken from it here, never what a slow or a rage has made of it since)
function Pack.stride(m: any)
	if m.paceWas and math.abs(m.hum.WalkSpeed - m.paceIdle) < 0.05 then
		m.hum.WalkSpeed = m.paceWas
	end
	m.paceWas, m.paceIdle = nil, nil
end
function Pack.rush(m: any, now: number)
	if not m.rushWas then
		m.rushWas = m.hum.WalkSpeed
		m.rushPace = m.rushWas * Pack.RUSH.by
		m.hum.WalkSpeed = m.rushPace
	end
	m.rushTill = now + Pack.RUSH.time
end
-- (it is there, or has run long enough: its own pace again, unless something else has set it since)
function Pack.settle(m: any, now: number, dist: number?)
	if m.rushWas and (now > m.rushTill or (dist or 99) < (m.def.reach or 6) + Pack.RUSH.till) then
		if math.abs(m.hum.WalkSpeed - m.rushPace) < 0.05 then
			m.hum.WalkSpeed = m.rushWas
		end
		m.rushWas, m.rushPace, m.rushTill = nil, nil, nil
	end
end
-- the one the others follow: one whose kind leads, or the strongest of the ordinary ones (an elite has a
-- mark of its own, and is nobody's shepherd); in a small pack the elite, or whoever is strongest
local function leaderOf(g: any): any
	local best, bs, n = nil, -1, 0
	for _, m in g.list do
		if up(m) and not m.boss and not m.summoned and not m.npcHunter then
			local s = m.hum.MaxHealth
			if m.mid then
				s += 1e9
			elseif ordinary(m) and not m.elite then
				n += 1
				s += if m.def.beh == "leader" or m.def.role == "elite" then 1e8 else 1e7
			end
			if s > bs then
				best, bs = m, s
			end
		end
	end
	return best, n
end
-- (once a hall: the crown on its head, a head taller than its kind. Everything it is to the others is below)
local function crown(g: any, ctx: any)
	local L, n = leaderOf(g)
	g.leader = L
	if not L or g.crowned or g.simple or n < Pack.LEAD.from or L.mid or L.elite or not ordinary(L) then
		return
	end
	g.crowned, g.mates = true, n - 1
	L.lead = true
	L.model:SetAttribute("PackLead", true)
	if ctx.grow then
		pcall(ctx.grow, L, Pack.LEAD.size)
	end
	Pack.count.crowned += 1
end
-- (which side of you each comes round, and who hangs back: dealt out once, by turns)
local function deal(g: any)
	local n, last = 0, nil
	for _, m in g.list do
		if up(m) and not m.wing and not m.boss and not m.mid then
			g.dealt = (g.dealt or 0) + 1
			m.wing = if g.dealt % 2 == 0 then 1 else -1
			if ordinary(m) and not m.elite and m ~= g.leader then
				n, last = n + 1, m
			end
		end
	end
	if n >= 4 and last and not g.hangs then
		g.hangs, last.hangs = last, true
	end
end
-- (who does what: decided when the hall is full, so that two can share one thing)
local function parts(g: any, ctx: any)
	g.parts = true
	if not g.leader then
		crown(g, ctx)
	end
	deal(g)
	local free = {}
	for _, m in g.list do
		if m.unaware and up(m) then
			table.insert(free, m)
		end
	end
	local taken = {}
	-- (the one they follow keeps watch while the others sleep, eat and quarrel)
	if g.leader and g.leader.lead and g.leader.unaware then
		taken[g.leader] = true
		g.leader.act = if Pack.habitOf(g.leader) == "root" then "still" else "guard"
		act(g.leader, g.leader.act)
	end
	for i, m in free do
		if taken[m] then
			continue
		end
		local list = IDLE[Pack.habitOf(m)] or IDLE.sway
		local sum = 0
		for k = 2, #list, 2 do
			sum += list[k]
		end
		local r, id = ctx.rand() * sum, list[1]
		for k = 1, #list, 2 do
			r -= list[k + 1]
			if r <= 0 then
				id = list[k]
				break
			end
		end
		-- (a quarrel and a meal need two)
		if id == "scrap" or id == "eat" then
			local here = rootOf(m).CFrame.Position
			local mate, md = nil, 34
			for k = i + 1, #free do
				local o = free[k]
				local d = if taken[o] then 99 else (rootOf(o).CFrame.Position - here).Magnitude
				if d < md then
					mate, md = o, d
				end
			end
			if mate then
				local mid = (here + rootOf(mate).CFrame.Position) / 2
				local off = flat(here - mid)
				off = if off.Magnitude > 0.1 then off.Unit else Vector3.new(1, 0, 0)
				local gap = 1.6 + (m.def.size or 1) * 1.7
				taken[mate] = true
				m.act, m.actAt, m.actTo = id, mid, mid + off * gap
				mate.act, mate.actAt, mate.actTo = id, mid, mid - off * gap
				act(mate, "walk")
				act(m, "walk")
				continue
			elseif id == "scrap" then
				id = "guard"
			end
		end
		m.act = id
		act(m, id)
	end
end
local ASLEEP: { [any]: boolean } = { sleep = true, heap = true, sit = true }
function Pack.rouse(m: any, now: number, ctx: any, first: boolean?, at: Vector3?)
	if not m.unaware then
		return
	end
	m.wokeFrom, m.wokeAt = m.act, now
	m.unaware, m.act, m.rouseAt = false, nil, nil
	Pack.stride(m)
	Pack.count.roused += 1
	local root = rootOf(m)
	if root and at then
		facing(root, at)
	end
	act(m, if first then "shout" else "start")
	local wait = if first then 0.55 else 0.12 + ctx.rand() * 0.18
	m.busyUntil = math.max(m.busyUntil or 0, now + wait)
	m.cool = math.max(m.cool or 0, now + wait + 0.35)
	Pack.rush(m, now + wait)
	local g = m.formation
	if not g.awake then
		g.awake = now
		local here = root and root.CFrame.Position
		for _, o in g.list or {} do
			if o.unaware and up(o) and here then
				local late = if ASLEEP[o.act] then Pack.ASLEEP.up[1] + ctx.rand() * (Pack.ASLEEP.up[2] - Pack.ASLEEP.up[1]) else 0
				o.rouseAt = now + late + math.min(1.1, 0.16 + (rootOf(o).CFrame.Position - here).Magnitude / 95 + ctx.rand() * 0.35)
			end
		end
	end
end
-- (whoever could be noticed: looked up once a beat, for all of them)
local about = { at = -1, list = {} :: { any } }
local function hunters(ctx: any, now: number, here: Vector3): { any }
	if not ctx.hunters then
		return ctx.targets(here, Pack.NOTICE.far)
	end
	if about.at ~= now then
		about.at, about.list = now, ctx.hunters()
	end
	return about.list
end
function Pack.before(m: any, now: number, ctx: any): boolean
	local g, root = m.formation, rootOf(m)
	if not m.unaware or not root then
		return false
	end
	if not g.parts and now - g.born > 0.2 then
		parts(g, ctx)
	end
	if (m.inertUntil or 0) > now then
		-- (the hall is still being shown: they go on with what they do, and see nobody yet)
		g.born = now
		return true
	end
	local here = root.CFrame.Position
	-- whom it could notice
	local best, bd = nil, Pack.NOTICE.far
	for _, v in hunters(ctx, now, here) do
		if v.kind == "player" or v.kind == "responder" then
			local d = (v.pos - here).Magnitude
			if d < bd then
				best, bd = v.pos, d
			end
		end
	end
	if m.hum.Health < (m.bornHp or 0) - 0.5 or (m.stunUntil or 0) > now or m.disturbed then
		Pack.rouse(m, now, ctx, g.awake == nil, best) -- (hit)
		return false
	end
	if (m.rouseAt and now >= m.rouseAt) or now - g.born > Pack.LATEST then
		Pack.rouse(m, now, ctx, false, best)
		return false
	end
	local dt = math.min(0.6, now - (m.senseT or now))
	m.senseT = now
	if best then
		local N = Pack.NOTICE
		local to = flat(best - here)
		local ahead = if to.Magnitude > 0.1 then root.CFrame.LookVector:Dot(to.Unit) else 1
		local asleep = ASLEEP[m.act] == true
		local sees = if asleep then bd < Pack.ASLEEP.near elseif Pack.habitOf(m) == "root" then bd < 13 else bd < N.near or ahead > 0.1
		if sees and (bd < N.near or ctx.navigation == nil or ctx.navigation.visible(here, best)) then
			local t = if asleep then Pack.ASLEEP.takes else N.min + (N.max - N.min) * math.clamp((bd - N.near) / 58, 0, 1)
			m.alarm += dt / t
			if m.alarm >= 1 then
				Pack.rouse(m, now, ctx, g.awake == nil, best)
				return false
			end
		else
			m.alarm = math.max(0, m.alarm - dt * 0.4)
		end
	end
	-- what it does meanwhile
	local a = m.act
	if a == "walk" or (not a and now - (m.actT or 0) > 3) then
		-- (those who walk about keep to the one they follow, a few steps off)
		local lead = g.leader
		local close = if lead and lead ~= m and up(lead) and flat(rootOf(lead).CFrame.Position - here).Magnitude < 60 then rootOf(lead).CFrame.Position else nil
		ctx.move(m, stroll(m, here, close or m.home or here, 7, 16, now, ctx))
	elseif m.actTo then
		if flat(m.actTo - here).Magnitude < 2.2 or now - g.born > 5 then
			ctx.move(m, here)
			facing(root, m.actAt)
			m.actTo = nil
			act(m, a)
		elseif now > (m.actT or 0) then
			m.actT = now + 2
			ctx.move(m, m.actTo)
		end
	end
	return true
end

-- awake, and nobody there to go for (you got away, or you are down): it prowls about its hall
function Pack.prowl(m: any, now: number, ctx: any): Vector3
	local here = rootOf(m).CFrame.Position
	return stroll(m, here, m.home or here, 8, 22, now, ctx)
end

-- ══ THE LEADER ══
function Pack.tick(g: any, now: number, ctx: any)
	if g.beat == now then
		return
	end
	g.beat = now
	Pack.ctx = ctx
	g.left = 0
	for _, m in g.list or {} do
		if up(m) then
			g.left += 1
		end
	end
	if g.list and g.awake and g.dealtOf ~= #g.list then
		g.dealtOf = #g.list -- (more of them came: they get their sides too)
		deal(g)
	end
	if g.leader and up(g.leader) then
		g.leaderAt = rootOf(g.leader).CFrame.Position -- (known in its sleep too: it may be put down in it)
	end
	if g.awake and g.list then
		Pack.help(g, now, ctx) -- (half of them down: one blows the horn)
	end
	if not g.awake or not g.list or g.fell then
		return
	end
	local L = g.leader
	if not L then
		if now > (g.leaderT or 0) then
			g.leaderT = now + 1
			crown(g, ctx)
			deal(g)
		end
		return
	end
	if up(L) then
		if L.lead and now >= (g.signT or g.awake + 2.2) then
			Pack.sign(g, L, now, ctx)
		end
		return
	end
	g.fell = now
	local first = Pack.fellFirst(L)
	local at = g.leaderAt
	local near = {}
	for _, m in g.list do
		if at and up(m) and ordinary(m) and not m.elite and (rootOf(m).CFrame.Position - at).Magnitude < 130 then
			table.insert(near, m)
		end
	end
	-- (one in six or so turns and runs, at least one of four: it comes back. The dead and the slow never run, and
	-- are over it sooner: nothing holds those up for long)
	-- (in the street nobody runs: there is no wall to stop it, and you would have to go and look for it)
	local run = if #near >= 4 and not g.street then math.max(1, math.floor(#near * Pack.BOLT + ctx.rand())) else 0
	local skip = math.floor(ctx.rand() * math.max(1, #near))
	for i, m in near do
		local stolid = Pack.habitOf(m) == "march"
		m.bolts = not stolid and (i + skip) % #near < run or nil
		m.shakenUntil = now + (if m.bolts then 2.8 elseif stolid then 1.3 else Pack.SHAKEN[1] + ctx.rand() * (Pack.SHAKEN[2] - Pack.SHAKEN[1]))
		Pack.count.shaken += 1
		Pack.count.bolts += if m.bolts then 1 else 0
		act(m, if m.bolts then "bolt" else "cower")
	end
	-- (a beat in which nobody strikes, and everybody hears why)
	for _, lanes in g do
		if type(lanes) == "table" and lanes.nextSwing then
			lanes.nextSwing = math.max(lanes.nextSwing, now + Pack.LEAD.quiet)
			lanes.nextShot = math.max(lanes.nextShot or 0, now + Pack.LEAD.quiet)
		end
	end
	if L.lead and at and #near > 0 and ctx.fx then
		pcall(ctx.fx, { fx = "monster", what = "packfell", at = { at.X, at.Y, at.Z }, first = first or nil, n = #near })
	end
end
-- it points at you, and those who wait their turn come at a run: whoever has been at you a while makes room
-- (never more of them at once than without it)
function Pack.sign(g: any, L: any, now: number, ctx: any)
	local S = Pack.LEAD.sign
	if (L.busyUntil or 0) > now or (L.stunUntil or 0) > now or L.shakenUntil then
		g.signT = now + 0.6
		return
	end
	local n = 0
	for _, m in g.list do
		if n < 2 and m ~= L and m.waitsNow and not m.shakenUntil and up(m) then
			n += 1
			m.waitT, m.hangs, m.feintTill = now - 20, nil, nil -- (first in the line)
			Pack.rush(m, now)
		end
	end
	if n == 0 then
		g.signT = now + 1 -- (everybody is at it already)
		return
	end
	g.signT = now + S[1] + ctx.rand() * (S[2] - S[1])
	for _, lanes in g do
		local T = type(lanes) == "table" and lanes.turns
		for o in T and T.on or {} do
			if n > 0 and o ~= L and now - (o.hitT or -99) > 1.4 then
				T.on[o] = math.min(T.on[o], now)
				n -= 1
			end
		end
	end
	local root = rootOf(L)
	local at = nil
	local bd = math.huge
	for _, v in hunters(ctx, now, root.CFrame.Position) do
		local d = (v.pos - root.CFrame.Position).Magnitude
		if d < bd then
			at, bd = v.pos, d
		end
	end
	if at then
		facing(root, at)
	end
	ctx.move(L, root.CFrame.Position)
	L.busyUntil = now + 0.55
	act(L, "sign")
	Pack.count.signs += 1
end
-- was it put down while most of those it led were still on their feet
function Pack.fellFirst(m: any): boolean
	local g = m.formation
	if not m.lead or not g or up(m) then
		return false
	end
	if g.first == nil then
		local n = 0
		for _, o in g.list or {} do
			if o ~= m and up(o) and ordinary(o) and not o.elite then
				n += 1
			end
		end
		g.first = n >= math.max(2, (g.mates or 99) * Pack.LEAD.first)
		Pack.count.first += if g.first then 1 else 0
	end
	return g.first
end
-- how much a blow counts on this one (own: a Hunter struck it themselves, by hand or with a move)
-- (a blow is on its way for a third of a second: one that stirs in just that moment is caught all the same)
local OFF_GUARD = { sleep = true, heap = true, sit = true, eat = true, scrap = true }
function Pack.open(m: any, now: number, own: boolean): number
	local caught = if m.unaware then OFF_GUARD[m.act] else m.wokeAt and now - m.wokeAt < Pack.ASLEEP.late and OFF_GUARD[m.wokeFrom]
	if own and caught and not m.caught then
		m.caught = now
		Pack.count.caught += 1
		return Pack.OPEN.caught
	elseif own and m.feignTill and now < m.feignTill then
		-- (it only played dead, and you didn't fall for it)
		m.feignTill, m.busyUntil = nil, now + 0.6
		Pack.count.found += 1
		act(m, "tumble")
		return Pack.OPEN.caught
	elseif m.shakenUntil and now < m.shakenUntil then
		return Pack.OPEN.shaken
	elseif (m.openUntil or 0) > now then
		return Pack.WAYS.OPEN -- (its weak moment: stuck, dizzy, out of breath)
	elseif m.formation.fell and m.formation.crowned and ordinary(m) and not m.elite then
		return Pack.OPEN.lost
	end
	return 1
end
-- struck from behind: it starts, and looks round at whoever it was (one that is striking just now finishes that)
function Pack.round(m: any, from: Vector3, now: number)
	local root = rootOf(m)
	if not root or m.unaware or m.boss or m.mid or not up(m) or (m.busyUntil or 0) > now or now < (m.roundT or 0) then
		return
	end
	local off = flat(from - root.CFrame.Position)
	if off.Magnitude < 1 or flat(root.CFrame.LookVector):Dot(off.Unit) > -0.15 then
		return
	end
	m.roundT = now + 2.5
	Pack.count.rounds += 1
	act(m, "start")
	Pack.tools.schedule(now + 0.14, function()
		local r = rootOf(m)
		if r and up(m) and (m.airUntil or 0) <= now and (m.busyUntil or 0) <= now then
			facing(r, from)
		end
	end)
end
-- it has lost heart: where it goes (nil: it stands there and shakes)
function Pack.lost(m: any, here: Vector3, pos: Vector3?, now: number): Vector3?
	if now >= m.shakenUntil then
		m.shakenUntil, m.bolts = nil, nil
		act(m, nil)
		return nil
	end
	local away = if pos then flat(here - pos) else Vector3.zero
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
	if m.bolts then
		-- (never out of the hall: with a wall behind it, along it)
		local to = Pack.inside(m, here + away * 22 + Vector3.new(-away.Z, 0, away.X) * (m.flank or 0) * 12)
		if flat(to - here).Magnitude < 8 then
			to = Pack.inside(m, here + Vector3.new(-away.Z, 0, away.X) * (if (m.flank or 0) > 0 then 18 else -18))
		end
		return to
	end
	-- (in the street there is no wall behind it: it stands there and shakes, or you would run after every one of them)
	return if away.Magnitude > 0 and pos and not m.formation.street and flat(here - pos).Magnitude < 16 then Pack.inside(m, here + away * 7, 3) else nil
end

-- ══ TURNS ══ lanes: the hall's table for one Hunter (MonsterAI's approach keeps its places in it too)
local function rankOf(m: any): number
	return math.clamp(tonumber(m.rank) or tonumber(m.def.rank) or 1, 1, 6)
end
function Pack.waits(m: any, kind: string?, target: any, lanes: any, dist: number, now: number, ctx: any): boolean
	local T = lanes.turns
	if not T then
		T = { on = {}, seen = {}, pick = {}, n = 0, k = 0, most = 3 }
		lanes.turns = T
	end
	if not T.seen[m] then
		m.waitT = now - (if m.elite then 3 else 0)
	end
	T.seen[m] = now
	-- (is anybody hitting it)
	local hp = m.hum.Health
	if hp < (m.seenHp or hp) - 0.5 then
		m.hitT = now
	end
	m.seenHp = hp
	-- once a beat: who is still there, and whose turn comes next
	if T.at ~= now then
		T.at = now
		-- (with nobody to follow they come one fewer at a time)
		T.n, T.k, T.most = 0, 0, Pack.ON[rankOf(m)] - (if m.formation.fell and m.formation.crowned then 1 else 0)
		local line = {}
		for o, t in T.seen do
			if now - t > 0.9 or not up(o) then
				T.seen[o], T.on[o] = nil, nil
			else
				T.n += 1
				if T.on[o] then
					T.k += 1
				elseif not o.hangs and not (o.shakenUntil and o.shakenUntil > now) then
					table.insert(line, o)
				end
			end
		end
		table.sort(line, function(a, b)
			return (a.waitT or 0) < (b.waitT or 0)
		end)
		-- (never more than so many on all of you together: with three beside you, some of them wait too)
		local g = m.formation
		local all = 0
		for _, L in g do
			local o = type(L) == "table" and L.turns
			if o and o ~= T and now - (o.at or 0) < 0.9 then
				all += o.k
			end
		end
		local room = math.max(if T.k == 0 then 1 else 0, math.min(T.most - T.k, Pack.ALL[rankOf(m)] - all - T.k))
		T.pick = {}
		for i = 1, room do
			if line[i] then
				T.pick[line[i]] = true
			end
		end
	end
	local h = Pack.habitOf(m)
	local hit = m.hitT ~= nil and now - m.hitT < 1.4
	if m.hangs then
		-- (it watches from further off: till there are few, till you hit it, or till it has seen enough)
		m.hangTill = m.hangTill or now + 4 + ctx.rand() * 3
		if T.n > 4 and now < m.hangTill and not hit then
			T.on[m] = nil
			return true
		end
		m.hangs = nil
	end
	local mine = T.on[m]
	if mine then
		-- (its turn is over when somebody waits, and nobody is hitting it)
		if now > mine and T.n > T.k and not hit and h ~= "heavy" and not m.elite then
			T.on[m] = nil
			T.k -= 1
			m.waitT = now
			Pack.count.swaps += 1
			return true
		end
		return false
	end
	if hit then
		-- (you are at it: it answers, and one of those nobody is hitting makes room)
		if T.k >= T.most then
			for o in T.on do
				if not o.elite and now - (o.hitT or -99) > 2.4 then
					T.on[o], o.waitT = nil, now
					T.k -= 1
					Pack.count.swaps += 1
					break
				end
			end
		end
		if T.k < T.most then
			T.pick[m] = true
		end
	elseif h == "stalk" and kind == "player" and now - (m.waitT or now) < 1.8 and dist < 26 and T.n > 3 then
		-- (it stalks you: not while you look at it, unless it has waited long enough)
		if Pack.seen(target, rootOf(m)) then
			return true
		elseif T.k < T.most then
			T.pick[m] = true
		end
	end
	if T.pick[m] then
		T.pick[m] = nil
		if T.k >= T.most then
			return true -- (one you struck in this very beat was quicker: never one more at once)
		end
		T.on[m] = now + Pack.TURN[1] + ctx.rand() * (Pack.TURN[2] - Pack.TURN[1])
		T.k += 1
		m.feintTill = nil
		if h ~= "march" and dist > (m.def.reach or 6) + 5 then
			Pack.rush(m, now) -- (whose turn it is comes at a run: you needn't go after it)
		end
		if h == "line" and not m.beaten and dist > 9 and dist < 34 and not m.elite then
			-- (once: it beats its chest, and comes)
			m.beaten = true
			act(m, "beat")
			m.busyUntil = now + 0.5
			ctx.move(m, rootOf(m).CFrame.Position)
		end
		return false
	end
	return true
end
-- a player has it before their eyes
function Pack.seen(target: any, root: any): boolean
	local ch = target and target.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp or not root then
		return true
	end
	local off = flat(root.CFrame.Position - hrp.CFrame.Position)
	return off.Magnitude < 0.5 or hrp.CFrame.LookVector:Dot(off.Unit) > 0.1
end
function Pack.behind(tgt: any, root: any): boolean
	if tgt.kind ~= "player" then
		return false
	end
	local ok, ch = pcall(function()
		return tgt.victim.Character
	end)
	local hrp = ok and ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return false
	end
	local off = flat(root.CFrame.Position - hrp.CFrame.Position)
	return off.Magnitude > 0.5 and hrp.CFrame.LookVector:Dot(off.Unit) < -0.25
end
-- its arm is ready and it stands at your back: with others about you it comes round to where you see it first, for a
-- second or so (then it strikes, drawn back long enough to hear). A blow nobody could see coming is no fight
function Pack.show(m: any, tgt: any, pos: Vector3, away: Vector3, now: number): Vector3?
	if (m.formation.left or 0) < 2 or not Pack.behind(tgt, rootOf(m)) then
		return nil
	end
	if now - (m.backT or -99) > 5 then
		m.backT = now
		Pack.count.shows += 1
	end
	if now - m.backT > Pack.BACK then
		return nil
	end
	local look = tgt.victim.Character.HumanoidRootPart.CFrame.LookVector
	local side = Vector3.new(-look.Z, 0, look.X)
	side = side.Unit * (if side:Dot(away) >= 0 then 1 else -1)
	return pos + (side + Vector3.new(look.X, 0, look.Z) * 0.2).Unit * m.def.reach * 0.8
end
function Pack.circle(m: any, tgt: any, pos: Vector3, away: Vector3, dist: number, lanes: any, now: number, ctx: any): Vector3
	local root = rootOf(m)
	local reach, h = m.def.reach, Pack.habitOf(m)
	-- (whom it watches: the client turns the body to them while it goes round)
	if tgt.kind == "player" and now > (m.eyesT or 0) then
		m.eyesT = now + 1.5
		m.model:SetAttribute("Eyes", tgt.victim.UserId)
	end
	-- (some wait in a place of their own: a ram stands off, a shield goes in front of its archers)
	local spot = not m.feintTill and Pack.stand(m, pos, away, dist, now, ctx)
	if spot then
		return spot
	end
	-- (near enough that a wide blow of yours finds those who wait too)
	local R = if m.formation.street then Pack.STREET else Pack.RING
	local ring = reach + R.out + math.abs(m.flank or 0) * R.flank + (if h == "stalk" then 1.2 else 0) + (if m.hangs then 5 else 0)
	if m.feintTill then
		if now < m.feintTill then
			return pos + away * reach * 0.95
		end
		m.feintTill = nil
	elseif h ~= "march" and h ~= "heavy" and not m.hangs and now > (lanes.feintT or 0) and dist < ring + 4 and dist > reach then
		-- (one of them comes half a step while another strikes: nothing falls)
		lanes.feintT = now + 1 + ctx.rand() * 1.5
		if ctx.rand() < 0.75 then
			m.feintTill = now + 0.3
			m.model:SetAttribute("Feint", (m.model:GetAttribute("Feint") or 0) + 1)
			Pack.count.feints += 1
			return pos + away * reach * 0.95
		end
	end
	if h == "dart" and math.floor((now + (m.flank or 0) * 4) * 1.6) % 2 == 0 and dist < ring + 6 then
		return root.CFrame.Position
	end
	-- (round to where there is room: away from the nearest of its own who waits)
	if now > (m.wayT or 0) then
		m.wayT = now + 1.6 + ctx.rand() * 2.4
		local first = m.way == nil
		local side = Vector3.new(-away.Z, 0, away.X)
		local push = 0
		for o in lanes.turns and lanes.turns.seen or {} do
			local r = o ~= m and rootOf(o)
			if r then
				local off = flat(r.CFrame.Position - root.CFrame.Position)
				if off.Magnitude < 18 and off.Magnitude > 0.1 then
					push -= off.Unit:Dot(side) / off.Magnitude
				end
			end
		end
		m.way = if first and m.wing then m.wing elseif math.abs(push) > 0.02 then (if push > 0 then 1 else -1) else (if ctx.rand() < 0.5 then 1 else -1)
	end
	-- (on a pillar, or in a corner: the other way round)
	local here = root.CFrame.Position
	if now > (m.circT or 0) then
		if m.circAt and flat(here - m.circAt).Magnitude < 0.8 and m.circT and now - m.circT < 1.5 then
			m.way = -(m.way or 1)
			m.wayT = now + 1.6
		end
		m.circAt, m.circT = here, now + 0.7
	end
	-- (nothing hurries the dead, and one that hangs back takes its time: a slow step at a time)
	local a = (m.way or 1) * (if h == "stalk" or h == "stream" then 0.62 elseif h == "march" or m.hangs then 0.24 else 0.42)
	local dir = Vector3.new(away.X * math.cos(a) - away.Z * math.sin(a), 0, away.X * math.sin(a) + away.Z * math.cos(a))
	return Pack.sweep(m, pos + dir * ring, away, dist)
end
-- its turn, and its arm not ready yet: half a step at you while another of them strikes
function Pack.tease(m: any, lanes: any, dist: number, now: number, ctx: any)
	local h, T = Pack.habitOf(m), lanes.turns
	if h == "march" or h == "heavy" or h == "root" or not T or (m.formation.left or 0) < 2 or dist > m.def.reach + 4 or now < (lanes.feintT or 0) or (m.busyUntil or 0) > now then
		return
	end
	lanes.feintT = now + 1.1 + ctx.rand() * 1.8
	if ctx.rand() < 0.75 then
		m.model:SetAttribute("Feint", (m.model:GetAttribute("Feint") or 0) + 1)
		Pack.count.feints += 1
	end
end
-- while it is still coming: round its own side of you, the nearer the straighter
function Pack.sweep(m: any, goal: Vector3, away: Vector3, dist: number): Vector3
	local side = m.wing
	if not side or m.elite or dist < 13 or dist > 75 then
		return goal
	end
	local w = Vector3.new(-away.Z, 0, away.X)
	return Pack.inside(m, goal + w * side * math.min(12, (dist - 11) * 0.42), 4)
end
-- it got one in
function Pack.got(m: any, tgt: any, now: number, ctx: any)
	local h = Pack.habitOf(m)
	if h == "jeer" and tgt.kind == "player" and not m.elite and now > (m.jeerT or 0) and (m.formation.left or 0) > 3 and ctx.rand() < 0.6 then
		-- (back out of reach, and it laughs at you: never one of the last three)
		m.jeerT, m.jeerUntil = now + 7, now + 1
		act(m, "jeer")
	end
end
-- it has just shot: those who never stand where you saw them last
function Pack.shot(m: any, pos: Vector3, away: Vector3, now: number, ctx: any)
	local here = rootOf(m).CFrame.Position
	if Pack.habitOf(m) == "shift" and now > (m.shiftT or 0) and flat(here - pos).Magnitude > 14 then
		m.shiftT, m.shiftTill = now + 3.5, now + 1.2
		local side = Vector3.new(-away.Z, 0, away.X) * (if ctx.rand() < 0.5 then 1 else -1)
		m.shiftTo = Pack.inside(m, here + side * (8 + ctx.rand() * 4))
		if flat(m.shiftTo - here).Magnitude < 5 then
			m.shiftTo = Pack.inside(m, here - side * 9) -- (a wall there: the other way)
		end
	end
end
function Pack.pace(lanes: any): number
	local T = lanes.turns
	if not T or T.n <= T.most then
		return 1
	end
	return math.clamp(T.most / math.min(6, T.n), 0.85, 1)
end
-- a quarter second on the clock for every blow (the server lands them on its beats), and one free after it: two
-- blows a second are the most that a pack lands on one Hunter
function Pack.slot(lanes: any, land: number): boolean
	local S = lanes.slots
	if not S then
		S = {}
		lanes.slots = S
	end
	local k = math.ceil(land * 4)
	if (S[k] or 0) + (S[k - 1] or 0) + (S[k + 1] or 0) >= 1 then
		return false
	end
	S[k] = (S[k] or 0) + 1
	if (lanes.slotT or 0) < land - 4 then
		lanes.slotT = land
		for i in S do
			if i < k - 8 then
				S[i] = nil
			end
		end
	end
	return true
end

-- THE WAYS THEY FIGHT (server/HunterLive/PackWays): what sets a hall of boars apart from a hall of wolves
Pack.WAYS = { OPEN = 1 }
for _, name in { "way", "stand", "run", "ran", "missed", "struck", "out", "wall", "brace", "help", "unway" } do
	Pack[name] = function() end
end
do
	local ok, why = pcall(function()
		(require(script.Parent:WaitForChild("PackWays")) :: any)(Pack)
	end)
	if not ok then
		warn("[PackMind] without its ways: " .. tostring(why))
	end
end

return Pack
