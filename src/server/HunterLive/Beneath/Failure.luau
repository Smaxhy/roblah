--[[
	SYSTEM FAILURE (docs/DUNGEON_BENEATH.md; part 3 of the fight with THE SYSTEM, from a fifth of its Health). Its armor
	is off and its core bare, the dark has gone white, and it does everything faster.

	THE PLATE COMES APART: every few seconds one more slab cracks at the edge and is gone for good. What is left always
	hangs together (Failure.pick): whoever stands on it can walk to all of it. Now and then it tries to put some of it
	back, and can't.
	IT FALLS TO PIECES, and is whole again somewhere else: where the pieces gather, it stands. Nothing hurts it meanwhile.
	THE LAST SPHERE, over the middle, once it is nearly gone (TUNE.sphere.at) or after TUNE.sphere.most seconds: fifteen
	seconds to break the core. Nothing holds its Health up any more then. Not broken: everything is struck but one dark
	slab, that could be seen the whole time. Then it stands open, and somebody who lived goes on.

		local S = Failure.new(F, P)     P: Powers (its plain blows and two of the seven, faster)
		S.start()   S.step(now)   S.line() -> string   S.floor() -> 0..1   S.clear()
		Failure.pick(Lay, holds, keep) -> i?     the next slab to go: no other is cut off by it (sums only)
]]
local Failure = {}
local V3 = Vector3.new

Failure.TUNE = {
	still = 1.8, -- (it stops moving, for so long)
	every = 5.4, left = 10, -- (a slab goes, till so many are left)
	most = 2, -- (two at once while there are many)
	gap = 0.5,
	open = 2.6, -- (after it has gathered itself)
	fix = { every = 19, n = 3, holds = 4.5 },
	scatter = { gone = 1.5 },
	sphere = { at = 0.036, most = 78, again = 24, open = 7, hands = { 4.2, 8, 11.6 }, back = 6 },
}

-- which slab goes next: the farthest out, never one of `keep`, and never one that would cut another off
function Failure.pick(Lay: any, holds: { [number]: boolean }, keep: { [number]: boolean }, turn: number?): number?
	local function whole(without: number): boolean
		local first, all = nil, 0
		for i in holds do
			if i ~= without then
				first = first or i
				all += 1
			end
		end
		if not first then
			return false
		end
		local seen, queue, n = { [first] = true }, { first }, 1
		while #queue > 0 do
			local i = table.remove(queue) :: number
			for _, j in Lay.near(i) do
				if holds[j] and j ~= without and not seen[j] then
					seen[j] = true
					n += 1
					table.insert(queue, j)
				end
			end
		end
		return n == all
	end
	local list = {}
	for i in holds do
		if not keep[i] then
			local t = Lay.TILES[i]
			local a = math.atan2(t.z, t.x) + (turn or 0)
			table.insert(list, { i = i, far = t.ring * 1000 + (a % (2 * math.pi)) * 10 })
		end
	end
	table.sort(list, function(a, b)
		return a.far > b.far
	end)
	for _, e in list do
		if whole(e.i) then
			return e.i
		end
	end
	return nil
end

function Failure.new(F: any, P: any): any
	local T = Failure.TUNE
	local S: any = { n = 0, count = {}, lost = 0, spheres = 0 }
	local X, A, Lay, B = F.X, F.A, F.Lay, F.B
	local boss, m = F.boss, F.m
	local flat, toward = F.flat, F.toward
	local DO: any = {}
	S.DO = DO
	local function floor(at: Vector3): Vector3
		return V3(at.X, F.c.Y, at.Z)
	end
	local function holding(): { [number]: boolean }
		local out = {}
		for _, t in Lay.TILES do
			local s, y, yes = F.tiles.state(t.i)
			if yes and s ~= "warn" and math.abs(y or 0) < 1 then
				out[t.i] = true
			end
		end
		return out
	end
	S.holding = holding
	local function count(list: { [number]: boolean }): number
		local n = 0
		for _ in list do
			n += 1
		end
		return n
	end
	local function mine(): number?
		return Lay.tileAt(F.b.at.X - F.c.X, F.b.at.Z - F.c.Z)
	end

	-- ── the plate ──
	local function crumble(now: number)
		if S.sphere or now < (S.nextSlab or 0) then
			return
		end
		S.nextSlab = now + T.every
		local have = holding()
		local n = count(have)
		if n <= T.left then
			return
		end
		local keep: { [number]: boolean } = {}
		local own = mine()
		if own then
			keep[own] = true
		end
		if S.goes then
			keep[S.goes] = true
		end
		keep[1] = true
		for _ = 1, if n > 20 then T.most else 1 do
			local i = Failure.pick(Lay, have, keep, S.turn)
			if not i then
				break
			end
			have[i] = nil
			S.lost += 1
			local wind = F.wind("fail_slabs")
			F.tiles.warn(i, wind, { drop = {} })
			F.cue("sysFracture", { slabs = { i }, wind = wind, last = true })
		end
	end
	-- it tries to put it back. It can't
	local function fix(now: number)
		if S.sphere or now < (S.fixAt or 0) then
			return
		end
		S.fixAt = now + T.fix.every
		local have = holding()
		local list = {}
		for _, t in Lay.TILES do
			if F.tiles.state(t.i) == "off" then
				for _, j in Lay.near(t.i) do
					if have[j] then
						table.insert(list, t.i)
						break
					end
				end
			end
		end
		F.shuffle(list)
		if #list < T.fix.n then
			return
		end
		S.count.fix = (S.count.fix or 0) + 1
		F.say(B.Words.FAILURE[3], "danger")
		local some = {}
		for k = 1, T.fix.n do
			local i = list[k]
			table.insert(some, i)
			F.tiles.mend(i, 1)
			F.after(1 + T.fix.holds, function()
				F.tiles.warn(i, F.wind("fail_slabs"), { drop = {} })
			end)
		end
		F.cue("sysCannot", { slabs = some, body = m.model })
	end

	-- ── what it does ──
	function DO.fail_hands(here: { any }): number
		local row = A.fail_hands
		local wind = F.wind("fail_hands")
		local times = row.covers.times
		local who = F.pick(here).player
		local struck = {} -- (one of the five at most: who was caught once has it behind them)
		for k = 0, times - 1 do
			F.after(k * 0.58, function()
				local all = F.people()
				local p = all[1]
				for _, q in all do
					p = if q.player == who then q else p
				end
				if p then
					F.act(m, "fail_hands", wind, p.at)
					F.mark("fail_hands", m, { at = floor(p.at), struck = struck })
					local other = #all > 1 and all[k % #all + 1]
					if other and other.player ~= p.player and flat(other.at, p.at) > 16 then
						F.mark("fail_hands", m, { at = floor(other.at), struck = struck })
					end
				end
			end)
		end
		return (times - 1) * 0.58 + wind + row.after
	end
	function DO.fail_rays(_here: { any }): number
		local row = A.fail_rays
		local cov = row.covers
		local wind = F.wind("fail_rays")
		local from = F.random() * 2 * math.pi
		local way = if F.random() < 0.5 then 1 else -1
		for k = 0, cov.turns - 1 do
			F.after(k * (wind + 0.28), function()
				F.act(m, "fail_rays", wind)
				F.cue("sysLeak", { body = m.model, secs = wind })
				local struck = {}
				for r = 0, cov.rays - 1 do
					local a = from + (r + k * 0.5 * way) / cov.rays * 2 * math.pi
					F.mark("fail_rays", m, { at = floor(F.b.at), dir = V3(math.cos(a), 0, math.sin(a)), struck = struck, tall = 24 })
				end
			end)
		end
		return cov.turns * (wind + 0.28) + row.after
	end
	-- to pieces, and whole again somewhere else
	function DO.fail_gather(here: { any }): number
		local row = A.fail_gather
		local wind = F.wind("fail_gather")
		local away = A.fail_gather and 0.9
		F.act(m, "scatter", 0)
		F.cue("sysScatter", { body = m.model, at = F.v(F.b.at), secs = away + T.scatter.gone })
		m.inertUntil = os.clock() + away + T.scatter.gone + wind
		S.away = true
		-- where: near somebody, on what is left, never the same slab
		local own = mine()
		local p = F.pick(here)
		local i = F.slab(p.at, { skip = own and { [own] = true } or nil, least = 8 }) or own or 1
		S.goes = i
		F.after(away + T.scatter.gone, function()
			local to = floor(F.top(i))
			F.put(F.b, to, toward(to, (F.nearest(to) or p).at), true)
			wind = F.windAt("fail_gather", to)
			m.inertUntil = os.clock() + wind
			F.act(m, "fail_gather", wind, to)
			F.cue("sysGather", { body = m.model, at = F.v(to), secs = wind })
			F.mark("fail_gather", m, { at = to, wind = wind, done = function()
				S.away = nil
				S.goes = nil
				m.inertUntil = nil
				F.open(m, T.open, 1.3)
			end })
		end)
		return away + T.scatter.gone + wind + T.open
	end

	-- ══ THE LAST SPHERE ══
	function S.cast(now: number)
		local row, t = A.sphere, T.sphere
		local wind = F.wind("sphere")
		F.cancel() -- (whatever else was on its way is off)
		m.inertUntil, S.away, S.goes = nil, nil, nil
		S.spheres += 1
		-- over the middle, and the middle holds: nobody has to jump for it
		if F.tiles.state(1) ~= "on" then
			F.tiles.mend(1, 0.3)
		end
		P.there(F.c, toward(F.c, (F.nearest(F.c) or { at = F.c + V3(0, 0, 9) }).at))
		local have = holding()
		have[1] = true
		-- the one that stays dark: two slabs from the middle if there is one that everybody can walk to
		local best, bw = nil, -1
		for i in have do
			local ring = Lay.TILES[i].ring
			local n = 0
			for _, j in Lay.near(i) do
				n += if have[j] then 1 else 0
			end
			if i ~= 1 and n > 0 then
				local w = (if ring == 2 then 20 elseif ring == 1 then 10 else 5) + n + F.random()
				if w > bw then
					best, bw = i, w
				end
			end
		end
		best = best or 1
		local it = { from = now, untilT = now + wind, safe = best }
		S.sphere = it
		S.sphereAt = now
		F.act(m, "sphere", wind)
		F.form(m, "broken")
		F.cue("sysSphere", { safe = best, time = wind, at = F.v(F.c), body = m.model, r = Lay.REACH })
		F.cue("sysPower", { id = "sphere", title = B.Words.SPHERE[1], line = B.Words.SPHERE[2] })
		-- (its core is all it has: no armor, no rings, nothing in the way)
		F.open(m, wind, 1.5)
		for _, at in t.hands do
			F.after(at, function()
				for k, p in F.people() do
					if k <= 4 then
						F.mark("fail_hands", m, { at = floor(p.at) })
					end
				end
			end)
		end
		F.after(wind - 6, function()
			F.say("One slab stays dark. Get onto it, or break the core!", "danger")
		end)
		F.zone("sphere", m, wind, function(p: any): boolean
			return p.over ~= best
		end, function(hit: number)
			-- almost the whole of the arena: it is back soon, in pieces
			F.cue("sysSphereEnd", { hit = hit, safe = best })
			S.sphere = nil
			S.count.landed = (S.count.landed or 0) + 1
			S.sphereAt = os.clock()
			S.nextSlab = os.clock() + t.back + 3
			local stay: { [number]: boolean } = { [best] = true, [1] = true }
			for _, j in Lay.near(best) do
				if have[j] and count(stay) < 3 then
					stay[j] = true
				end
			end
			for i in have do
				if not stay[i] then
					F.tiles.drop(i, { back = t.back })
				end
			end
			F.act(m, "stagger", 0)
			F.open(m, t.open, 1.5)
			S.nextAt = os.clock() + t.open
			F.say("It has nothing left for a moment. Now!", "good")
		end)
	end
	function S.start()
		local now = os.clock()
		S.from = now
		S.turn = F.random() * 2 * math.pi
		F.form(m, "broken")
		F.act(m, "stagger", 0)
		pcall(function()
			F.inst.layout.model:SetAttribute("SysPlace", "white")
		end)
		F.cue("sysFailure", { body = m.model, at = F.v(F.b.at) })
		-- (what hung or was gone is whole again, for the last time)
		F.tiles.mend()
		-- (its scene is on: it stands still from the end of that)
		now = math.max(now, F.room.holdUntil or 0)
		S.nextAt = now + T.still
		S.nextSlab = now + T.still + 2
		S.fixAt = now + 14
		S.sphereAt = now
	end
	local TURN = { "fail_hands", "fail_rays", "fail_gather", "execution", "fail_hands", "sys_there", "fail_gather", "command", "fail_rays", "sys_flick" }
	S.TURN = TURN
	function S.step(now: number)
		local here = F.people()
		if #here == 0 then
			return
		end
		crumble(now)
		fix(now)
		if S.sphere then
			return
		end
		if not S.away then
			P.home()
		end
		-- time for the last thing it has?
		local hp = X.hpOf(m) / boss.maxHp
		local wait = now - S.sphereAt
		if not S.away and ((S.spheres == 0 and (hp <= T.sphere.at + 0.002 or wait > T.sphere.most)) or (S.spheres > 0 and wait > T.sphere.again and now >= S.nextAt)) then
			S.cast(now)
			return
		end
		if now < S.nextAt then
			return
		end
		F.turn(F.b, F.nearest(F.b.at, here).at)
		S.n += 1
		local id = TURN[(S.n - 1) % #TURN + 1]
		-- (what it learned of you, it still knows)
		local learned = if now > (P.adaptAt or 0) then P.adapt(here) else nil
		if learned and S.n % 3 == 0 then
			id = learned
			P.adaptAt = now + 16
		end
		S.count[id] = (S.count[id] or 0) + 1
		local took = if DO[id] then DO[id](here) else P.DO[id](here)
		S.nextAt = now + took + T.gap
	end
	function S.floor(): number
		return if S.spheres == 0 then T.sphere.at else 0
	end
	function S.line(): string
		if S.sphere then
			return string.format("Break the core! %d", math.max(0, math.ceil(S.sphere.untilT - os.clock())))
		end
		return if S.away then "It is in pieces. Watch where they gather" else "Its core is bare. Mind the floor"
	end
	function S.clear()
		S.sphere, S.away, S.goes = nil, nil, nil
		m.inertUntil = nil
	end
	return S
end

return Failure
