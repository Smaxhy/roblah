--[[
	THE EDGE, AND THE LAST DROVER (BitLeveling, server): the end of the land and its last boss. Every number:
	Hunter/SteppeRules.DROVER; the place: Hunter/SteppeLand.EDGE; how he fights: SteppeFight; his body: Hunter/SteppePack;
	what is seen of it all: client/SteppeDroverView, client/SteppeEdgeScenes.

	A round piece of the land hangs beyond the rim. In its middle stands a crook with a bell. Whoever rings it calls the
	one it belongs to. Three parts, and he changes twice:
	  1  he keeps his ground: crook, bell, ropes, and lanes of a herd that is long gone
	  2  he rides: round on the slabs and straight through the middle. A charge from the saddle that meets him stops him
	  3  the slabs fall, one after the other, and the whole herd comes at once: two gaps are lit
	He is guarded: one turn of his costs him only so much (`most`), more while he is open. A Hunter he brings down is off
	the piece for a while, longer each time; when nobody is left on it he goes, and the bell hangs there again.

		local Z = SteppeDrover.install(X)
		Z.ring(p) -> error?   Z.wake(p) -> error?   Z.state "still" | "come" | "fight" | "turn"   Z.part 1..3
		Z.fell(p, hum) -> boolean     Z.view(p, card, root) -> boolean   Z.step(now, dt)  Z.idle(now)  Z.onTile(t)  Z.offTile(t)
		Z.play(id, p?)        one of his moves, now (tests, pictures)
]]
local V = Vector3.new
local SteppeDrover = {}

function SteppeDrover.install(X: any): any
	local L, S, E, Kit, Land = X.L, X.S, X.E, X.Kit, X.land
	local Npcs = L.Npcs
	local D = X.rules.DROVER
	local N = Land.EDGE
	local Camp = require(script.Parent:WaitForChild("SteppeCamp")) :: any
	local Fight = require(script.Parent:WaitForChild("SteppeFight")) :: any
	local M, C, A = Enum.Material, Color3.fromRGB, CFrame.Angles
	local rng = Random.new()
	local mid = Land.ORIGIN + V(N.x, N.y, N.z)
	local Z: any = { state = "still", part = 1, ready = 0, by = {}, out = {}, downs = {}, slabs = {}, mid = mid }
	for k = 1, N.n do
		Z.slabs[k] = { a = (k - 1) * math.pi * 2 / N.n }
	end
	local flat = Fight.flat

	-- who is in it: on the piece or on the rock that leads there, on their feet, not thrown off
	local function there(): { any }
		local out, now = {}, os.clock()
		for p, root in X.here do
			if p.Parent and root.Parent and (Z.out[p] or 0) <= now and flat(root.Position, mid) < D.reach and root.Position.Y > mid.Y - 60 then
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					table.insert(out, p)
				end
			end
		end
		return out
	end
	Z.there = there
	local F = Fight.new(X, Z, { key = "drover", mid = mid, there = there, tell = 1500, run = D.pace.run, serial = 500000 })
	Z.F = F
	local body = F.body
	-- a place he can stand on: the firm middle, or the slabs too while they all hold
	local function keep(at: Vector3, margin: number?): Vector3
		local most = (if Z.part >= 3 then N.inner else N.outer) - (margin or 16)
		local d = V(at.X - mid.X, 0, at.Z - mid.Z)
		return mid + (if d.Magnitude > most then d.Unit * most else d)
	end
	local function toastAll(text: string)
		for _, p in there() do
			X.toast(p, text)
		end
	end

	-- ── his moves ──
	local MOVES = {}
	local function unit(from: Vector3, to: Vector3): Vector3
		local d = V(to.X - from.X, 0, to.Z - from.Z)
		return if d.Magnitude > 1 then d.Unit else V(0, 0, 1)
	end
	function MOVES.sweep(o: any, at: Vector3, aim: Vector3): number
		F.stand()
		local dir = unit(at, aim)
		F.mark("cone", at, { radius = o.radius, angle = o.angle, dir = dir }, o.after, o.share)
		F.tell({ move = "sweep", at = Kit.v3t(at), dir = { dir.X, 0, dir.Z }, radius = o.radius, angle = o.angle, after = o.after })
		return o.after
	end
	function MOVES.bell(o: any, at: Vector3): number
		F.stand()
		F.mark("circle", at, { radius = o.inner }, o.after, o.share)
		F.later(o.after * 0.6, function()
			F.mark("ring", at, { inner = o.inner + 1, radius = o.radius }, o.after * 0.4 + o.next, o.share)
		end)
		F.tell({ move = "bell", at = Kit.v3t(at), inner = o.inner, radius = o.radius, after = o.after, next = o.next })
		return o.after + o.next
	end
	-- lanes over the whole piece, all one way. list: { { off = studs beside the middle, width } }
	local function lanes(o: any, dir: Vector3, list: { any }, word: any)
		local side = V(-dir.Z, 0, dir.X)
		local long = N.outer * 2 + 30
		local out = {}
		for _, q in list do
			local from = mid + side * q.off - dir * (long / 2)
			F.mark("line", from, { length = long, width = q.width, dir = dir }, o.after)
			table.insert(out, { q.off, q.width })
			F.later(o.after, function()
				F.run({ from = from, dir = dir, length = long, width = q.width, share = o.share, pace = o.run, other = true })
			end)
		end
		word.dir, word.lanes, word.after, word.run, word.length = { dir.X, 0, dir.Z }, out, o.after, o.run, long
		F.tell(word)
		return o.after + long / o.run * 0.7
	end
	function MOVES.herd(o: any, at: Vector3, aim: Vector3): number
		F.stand()
		local a = rng:NextNumber() * math.pi * 2
		local dir = V(math.sin(a), 0, math.cos(a))
		-- (one lane is always over whoever he looks at)
		local over = (aim.X - mid.X) * -dir.Z + (aim.Z - mid.Z) * dir.X
		local list = {}
		for i = 1, o.n do
			local off = over + (i - (o.n + 1) / 2) * o.gap
			if math.abs(off) < N.outer - 8 then
				table.insert(list, { off = off, width = o.width })
			end
		end
		local _ = at
		return lanes(o, dir, list, { move = "herd" })
	end
	function MOVES.over(o: any): number
		F.stand()
		local a = rng:NextNumber() * math.pi * 2
		local dir = V(math.sin(a), 0, math.cos(a))
		-- (both gaps lead over the firm middle)
		local first = rng:NextNumber() * 40 - 48
		local gaps = { first, first + 40 + rng:NextNumber() * 14 }
		local list, from = {}, -(N.outer - 2)
		for _, g in { gaps[1], gaps[2], math.huge } do
			local to = math.min(N.outer - 2, g - o.gap / 2)
			if to - from > 4 then
				table.insert(list, { off = (from + to) / 2, width = to - from })
			end
			from = g + o.gap / 2
		end
		return lanes(o, dir, list, { move = "over", gaps = gaps, gap = o.gap })
	end
	function MOVES.ropes(o: any): number
		F.stand()
		-- (one of them catches you, and that is that)
		local once = {}
		for i = 0, o.n + Z.part - 2 do
			local function throw()
				for k, p in there() do
					if k > 6 then
						break
					end
					local r = X.here[p]
					local v = r.AssemblyLinearVelocity
					-- (every second one where you will be)
					local at = r.Position + V(v.X, 0, v.Z) * (if i % 2 == 1 then o.after * 0.75 else 0.1)
					F.mark("circle", at, { radius = o.radius, once = once }, o.after, o.share)
					F.tell({ move = "ropes", at = Kit.v3t(V(at.X, mid.Y, at.Z)), radius = o.radius, after = o.after })
				end
			end
			if i == 0 then
				throw()
			else
				F.later(i * o.every, throw)
			end
		end
		return o.after + (o.n - 1) * o.every
	end
	function MOVES.drive(o: any, at: Vector3, aim: Vector3): number
		local dir = unit(at, aim)
		-- (through you and on to the other rim, never over it)
		local x, z = at.X - mid.X, at.Z - mid.Z
		local b = x * dir.X + z * dir.Z
		local R = (if Z.part >= 3 then N.inner else N.outer) - 13
		local length = math.max(50, -b + math.sqrt(math.max(0, b * b - (x * x + z * z) + R * R)))
		F.stand()
		F.mark("line", at, { length = length, width = o.width, dir = dir }, o.after)
		F.tell({ move = "drive", from = Kit.v3t(at), dir = { dir.X, 0, dir.Z }, length = length, after = o.after, run = D.pace.run })
		F.later(o.after, function()
			F.run({ from = at, dir = dir, length = length, width = o.width, share = o.share, open = o.open })
		end)
		return o.after + length / D.pace.run
	end
	function MOVES.round(o: any, at: Vector3): number
		local R = (N.inner + N.outer) / 2 + 2
		local a = math.atan2(at.X - mid.X, at.Z - mid.Z)
		F.go(mid + V(math.sin(a), 0, math.cos(a)) * R, 70)
		F.mark("ring", mid, { inner = N.inner + 2, radius = N.outer }, o.after)
		local s = if rng:NextNumber() < 0.5 then -1 else 1
		F.tell({ move = "round", at = Kit.v3t(mid), from = a, turn = s * math.pi * 2 * o.turn, radius = R, after = o.after, run = D.pace.round })
		F.later(o.after, function()
			F.arc({ from = a, turn = s * math.pi * 2 * o.turn, radius = R, width = o.width, share = o.share, pace = D.pace.round, open = o.open })
		end)
		-- (nobody just waits in the middle)
		local r, once = D.MOVES.ropes, {}
		for i = 1, 3 do
			F.later(o.after + i * 1.5, function()
				local p = F.aim()
				local root = p and X.here[p]
				if root then
					F.mark("circle", root.Position, { radius = r.radius, once = once }, r.after, r.share)
					F.tell({ move = "ropes", at = Kit.v3t(V(root.Position.X, mid.Y, root.Position.Z)), radius = r.radius, after = r.after })
				end
			end)
		end
		return o.after + math.pi * 2 * o.turn * R / D.pace.round
	end
	function Z.play(id: string, who: any?): number?
		local m, root = body()
		local p = who or F.aim()
		local r = p and X.here[p]
		local o = D.MOVES[id]
		if not (m and root and r and o and MOVES[id]) then
			return nil
		end
		Z.move, Z.left, Z.spent = id, m.hum.MaxHealth * D.most, nil
		F.face(r.Position)
		F.attr("Charging", id)
		F.attr("MoveLen", o.after)
		local took = MOVES[id](o, V(root.Position.X, mid.Y, root.Position.Z), V(r.Position.X, mid.Y, r.Position.Z))
		Z.busy = os.clock() + took
		Z.rest = Z.busy + o.rest
		return took
	end
	-- somebody met him: all three horses stop dead
	local function met(p: any, q: any)
		local m, root = body()
		if not m then
			return
		end
		local now = os.clock()
		F.runs = {}
		m.exposedUntil, m.exposeMult = now + q.open, math.max(m.exposeMult or 1, 1.5)
		Z.left, Z.spent = m.hum.MaxHealth * D.open, nil
		Z.busy, Z.rest = now + 0.2, now + q.open
		F.stand()
		F.attr("Charging", nil)
		L.fx("stagger", { at = Kit.v3t(root.Position) })
		F.tell({ open = q.open, at = Kit.v3t(root.Position) })
		for _, w in there() do
			X.toast(w, if w == p then "You stopped all three. He is open: strike!" else "He is open: strike!")
		end
	end
	Z.met = met

	-- ── the slabs ──
	local function slab(k: number, state: string?)
		local q = Z.slabs[k]
		if q.state == state then
			return
		end
		q.state = state
		if q.model and q.model.Parent then
			q.model:SetAttribute("Slab", state)
			for _, b in q.model:GetDescendants() do
				if b:IsA("BasePart") and b.Name == "EdgeSlab" then
					b.CanCollide = state ~= "down"
					b.CanQuery = state ~= "down"
					b.Transparency = if state == "down" then 1 else 0
				end
			end
		end
		F.tell({ slab = k, state = state or "up" })
	end
	Z.slab = slab
	local function whole()
		for k in Z.slabs do
			slab(k, nil)
		end
	end
	-- which ones go: every second one round the rock. In his scene they glow, and the one behind him, where nobody
	-- stands, falls right then: you see what is coming before it is your turn
	local function warns(way: Vector3)
		local best, most = 1, -math.huge
		for k, q in Z.slabs do
			local n = -(math.sin(q.a) * way.X - math.cos(q.a) * way.Z)
			if n > most then
				best, most = k, n
			end
		end
		Z.falls = {}
		for i = 1, D.fall.first do
			Z.falls[i] = (best - 1 + (i - 1) * 2) % N.n + 1
		end
		local a = Z.slabs[best].a
		local free = true
		for _, r in X.here do
			local x, z = r.Position.X - mid.X, r.Position.Z - mid.Z
			if x * x + z * z < (N.outer + 12) ^ 2 and x * math.sin(a) - z * math.cos(a) > N.inner * 0.75 then
				free = false
			end
		end
		-- (in the middle of his scene: F.later waits for the fight)
		local fight = Z.fight
		local function soon(after: number, k: number, state: string)
			task.delay(after, function()
				if Z.fight == fight and Z.m and Z.state ~= "still" then
					slab(k, state)
				end
			end)
		end
		for i, k in Z.falls do
			soon(if i == 1 then 0.2 else 1.3, k, "crack")
		end
		if free then
			soon(1.55, best, "down")
		end
	end
	local function breaks()
		toastAll("The glowing slabs fall. Get to the middle!")
		if not Z.falls then
			warns(V(1, 0, 0))
		end
		for i, k in Z.falls do
			F.later((i - 1) * D.fall.every + D.fall.after, function()
				slab(k, "down")
			end)
		end
		Z.falls = nil
	end

	-- ── he comes, he changes, he falls ──
	local function scene(who: { any }, d: any)
		local m = Z.m
		pcall(function()
			local cf, size = m.model:GetBoundingBox()
			d.monster, d.boss, d.rank, d.body, d.scale = D.kind, D.kind, D.rank, m.model, D.scale
			d.at, d.center, d.extent = Kit.v3t(m.model.PrimaryPart.Position), Kit.v3t(cf.Position), Kit.v3t(size)
			E.cine(who, d)
		end)
	end
	-- (each of his scenes is whole the first time somebody sees it on this visit, and only its words after that)
	Z.seen = setmetatable({}, { __mode = "k" })
	local function split(who: { any }, key: string): ({ any }, { any })
		local new, old = {}, {}
		for _, p in who do
			Z.seen[p] = Z.seen[p] or {}
			table.insert(if Z.seen[p][key] then old else new, p)
			Z.seen[p][key] = true
		end
		return new, old
	end
	local function film(who: { any }, key: string, d: any)
		local new, old = split(who, key)
		if #new > 0 then
			scene(new, table.clone(d))
		end
		if #old > 0 then
			d.seen = true
			scene(old, d)
		end
	end
	function Z.wake(p: any): string?
		if Z.state ~= "still" then
			return "He is here already."
		end
		X.tiles.need(N.x, N.z, os.clock())
		local root = X.here[p]
		local d = if root then V(mid.X - root.Position.X, 0, mid.Z - root.Position.Z) else V(1, 0, 0)
		d = if d.Magnitude > 1 then d.Unit else V(1, 0, 0)
		local at = mid + d * 40
		local ev: any = { id = "steppe_drover", rank = D.rank, monsters = {}, scores = {} }
		local m = Kit.boss(L, { trackMonster = function() end, ownIncident = E.ownIncident }, ev, D.kind, at + V(0, 5, 0), {
			rank = D.rank, scale = D.scale, hp = 1, dmg = 1, name = D.name, title = D.title,
			take = function(_, life: any): number
				if Z.state ~= "fight" then
					return 0
				end
				for q in X.here do
					local s = S.sessions[q]
					if s and L.lifeOf(s) == life then
						if (Z.out[q] or 0) > os.clock() then
							return 0 -- (thrown off: not from over there)
						end
						Z.by[q] = (Z.by[q] or 0) + 1
					end
				end
				return 1
			end,
		})
		if not m then
			return "The bell rang, and nobody came. Try again."
		end
		local who = there()
		m.steppe = Z
		m.model:SetAttribute("FilmedEnd", true) -- (he falls on camera: client/MonsterAnim lets him stand till client/LastBlow has him)
		m.onLethal = function(_, q: any, hum: any): boolean
			return X.fell(q, hum)
		end
		m.busyUntil = math.huge
		F.set(m, at)
		m.def.speed, m.baseSpeed, m.home = D.pace.walk, D.pace.walk, at
		Kit.fit(L, m, { rank = D.rank, near = who, floor = 1, times = D.hp })
		Z.budget(m)
		Z.m, Z.by, Z.out, Z.downs, Z.part, Z.hard, F.runs, Z.fight = m, {}, {}, {}, 1, nil, {}, (Z.fight or 0) + 1
		Z.state, Z.fightAt = "come", os.clock() + D.scene + 0.3
		Z.turn, Z.beat, Z.seenAt, Z.busy, Z.rest, Z.left = 0, 0, os.clock(), Z.fightAt, Z.fightAt + 1, m.hum.MaxHealth * D.most
		if root then
			F.face(root.Position)
		end
		F.tell({ come = true, at = Kit.v3t(at), t = D.scene })
		for _, q in who do
			X.safeFor(q, D.scene + 1)
		end
		film(who, "come", { kind = "worldBoss", island = "steppe_edge", title = string.upper(D.name), sub = D.title, hold = D.scene })
		-- (he takes his crook out of the ground: client/SteppeEdgeScenes)
		task.delay(D.scene * 0.6, function()
			Z.crook(false)
		end)
		return nil
	end
	-- HE IS GUARDED: one turn of his costs him `most` of his Health, `open` while he is open, and never more than what is
	-- left of this part of the fight. Whoever is strong enough to take all of that at once has the next move at once too
	function Z.budget(m: any)
		local before = m.guard
		m.guard = function(mm: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local much, c = before(mm, amount, crit, life)
			if much <= 0 or Z.m ~= m then
				return much, c
			end
			local last = (D.parts[Z.part] or 0) * m.hum.MaxHealth
			local room = math.min(math.max(0, Z.left), math.max(0, m.hum.Health - last) + (if last > 0 then 0 else 1))
			if much > room then
				-- (that hurt: you see what you hit for, and he does not wait for more of it. His next move comes at once)
				m.shown = much
				much = math.max(room, math.min(much, m.hum.MaxHealth * 0.00003, math.max(0, m.hum.Health - last)))
				if not Z.spent and Z.state == "fight" then
					Z.spent = true
					F.tell({ shut = true, at = Kit.v3t(m.model.PrimaryPart.Position) })
				end
			end
			Z.left -= much
			return much, c
		end
	end
	local function change(part: number)
		Z.part = part
		Z.fight += 1
		Z.state = "turn"
		F.runs = {}
		F.stand()
		F.attr("Charging", nil)
		F.attr("Phase", part)
		local who = there()
		for _, p in who do
			X.safeFor(p, D.turn + 0.8)
		end
		-- (he changes on the firm middle, with room between him and whoever is nearest: never on a slab that falls,
		-- and all of him in the picture)
		local m, root = body()
		local p = F.near()
		local you = p and X.here[p]
		if m and root and you then
			local off = V(you.Position.X - mid.X, 0, you.Position.Z - mid.Z)
			local way = if off.Magnitude > 1 then off.Unit else V(1, 0, 0)
			F.set(m, mid - way * math.clamp(46 - off.Magnitude, 0, 40))
			F.stand()
			F.face(you.Position)
			if part == 3 then
				warns(way)
			end
		end
		F.tell({ part = part })
		film(who, "part" .. part, { kind = "bossPhase", title = D.name, line = if part == 2 then "He rides now" else "The ground breaks", phase = part, of = 3, hold = D.turn })
		Z.fightAt = os.clock() + D.turn
		Z.beat, Z.hard = 0, if part == 2 then 1.06 else 1.12
	end
	local function over(won: boolean)
		local m = Z.m
		local fell = Z.state
		local at = mid
		pcall(function()
			at = m.model.PrimaryPart.Position
		end)
		Z.state, F.runs = "still", {}
		Z.fight += 1
		Z.ready = os.clock() + (if won then D.calm else D.soon)
		local _ = fell
		if not won then
			F.tell({ gone = true, at = Kit.v3t(V(at.X, mid.Y, at.Z)) })
			Z.m = nil
			if m then
				pcall(Npcs.removeMonster, m)
			end
			whole()
			Z.crook(true)
			return
		end
		local who = there()
		for _, p in who do
			X.safeFor(p, D.last + 1)
		end
		local by = m.felledBy
		by = if by and by.Parent and X.here[by] then by else nil
		film(who, "last", { kind = "lastBlow", title = D.name, killer = by and by.UserId or nil, who = if by then by.DisplayName else "The riders", class = by and by.Character and by.Character:GetAttribute("Class") or nil, hold = 3.75 })
		Z.m = nil
		F.tell({ gone = true, won = true, at = Kit.v3t(V(at.X, mid.Y, at.Z)), after = D.last })
		task.delay(D.last, function()
			pcall(Npcs.removeMonster, m)
			whole()
			Z.crook(true)
			for p in Z.by do
				if p.Parent and X.here[p] then
					X.prize(p, "drover", D.first, "Beat the Last Drover at the Edge of the Hollow Steppe.", "The herd runs free", "THE LAST DROVER IS DOWN")
				end
			end
		end)
	end
	Z.over = over

	-- ── you fall, or he fells you ──
	local function set(p: any, at: Vector3, look: Vector3): boolean
		local ch, root = p.Character, Kit.rootOf(p)
		if not ch or not root then
			return false
		end
		X.tiles.need(N.x, N.z, os.clock())
		ch:PivotTo(CFrame.lookAt(at, V(look.X, at.Y, look.Z)))
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		X.here[p] = root
		return true
	end
	Z.set = set
	function Z.fell(p: any, hum: any?): boolean
		local root = X.here[p]
		if not root or flat(root.Position, mid) > D.reach or (Land.of(root.Position)) < N.x - N.outer - 20 and hum == nil and Z.state == "still" then
			return false
		end
		local now = os.clock()
		if hum then
			-- he brought them down: off the piece, for longer each time
			hum.Health = math.max(1, hum.MaxHealth * 0.7)
			Z.downs[p] = (Z.downs[p] or 0) + 1
			local wait = D.out * Z.downs[p]
			Z.out[p] = now + wait
			X.put(p, N.come.x, N.come.z, mid)
			X.safeFor(p, 5)
			X.toast(p, string.format("He threw you off the rock. You can go back in %d seconds.", wait))
			return true
		end
		-- (a fall is never the end: back on the middle, a little sore while he is there)
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if h and Z.state == "fight" then
			h.Health = math.max(1, h.Health - h.MaxHealth * 0.1)
		end
		local _, him = body()
		local away = if him then unit(him.Position, mid) else V(-1, 0, 0)
		set(p, mid + away * 26 + V(0, 4.5, 0), mid)
		X.safeFor(p, 2.5)
		return true
	end

	-- ── what stands there with the ground ──
	local function shape(B: any, kind: string, turn: number, stand: () -> ()): any
		return Camp.host(B, kind, V(N.x, N.y, N.z), turn, 1, stand)
	end
	function Z.onTile(t: any)
		local ti, tj = Land.tileOf(N.x, N.z)
		if ti ~= t.ti or tj ~= t.tj then
			return
		end
		local B = Camp.builder(t.model)
		local at = V(N.x, N.y, N.z)
		local turf = C(120, 124, 98) -- art: worn turf at dusk
		shape(B, "plate", 0, function()
			B.drum("EdgeRock", at - V(0, 6, 0), N.inner * 2 + 1.4, 12, turf, M.Grass, true)
			B.drum("EdgeRock", at - V(0, 26, 0), N.inner * 1.5, 28, C(96, 92, 112), M.Slate, false)
			B.drum("EdgeRock", at - V(0, 60, 0), N.inner * 0.8, 40, C(76, 74, 96), M.Slate, false)
		end)
		-- (each slab in two halves of three blocks: their flat ends keep close to the round of the rock)
		local half = math.pi / N.n / 2
		local wide = math.tan(half) * 2
		local first = N.inner * math.cos(half) - 1.5
		for k, q in Z.slabs do
			q.model = shape(B, "plateslab", -q.a, function()
				local step = (N.outer - first) / 3
				for s = -1, 1, 2 do
					local cf = A(0, -q.a + s * half, 0)
					for i = 1, 3 do
						local r1 = first + step * i
						B.put("EdgeSlab", at + cf:VectorToWorldSpace(V(0, -5, -(r1 - step / 2))), V(r1 * wide, 10, step + 0.2), turf, M.Grass, true, cf)
					end
				end
			end)
			q.model:SetAttribute("SlabOf", k)
			local was = q.state
			q.state = nil
			slab(k, was)
		end
		Z.tile = t.model
		Z.crook(Z.state == "still" or Z.state == "come")
		-- the way home, where the trail ends
		local h = N.home
		Camp.posts(t.model, h.x, h.z, 8.4)
		Kit.board(t.model, {
			name = "EdgeHome", at = CFrame.new(Land.at(h.x, h.z, 5.2)) * A(0, math.pi / 2, 0), size = V(7.4, 4.2, 0.4), fixed = true, text = "WIND GATE\nBack to the city",
			color = C(80, 156, 255), action = "Go back", object = "The city", hold = 0.4, reach = 11, onUse = function(p: any)
				X.home(p, "The wind gate brings you back to the city.")
			end,
		})
	end
	function Z.offTile(t: any)
		if Z.tile == t.model then
			Z.tile, Z.staff = nil, nil
			for _, q in Z.slabs do
				q.model = nil
			end
		end
	end
	-- his crook in the middle, with the bell to ring; not there while he has it
	function Z.crook(up: boolean)
		if Z.staff then
			Z.staff:Destroy()
			Z.staff = nil
		end
		if not up or not Z.tile or not Z.tile.Parent then
			return
		end
		local B = Camp.builder(Z.tile)
		local at = V(N.x, N.y, N.z)
		Z.staff = B.within("Crook", function()
			shape(B, "crook", math.pi / 2, function()
				B.put("CrookPost", at + V(0, 10, 0), V(1.5, 20, 1.5), C(122, 90, 70), M.Wood, true)
				B.put("CrookPost", at + V(-2.6, 24, 0), V(7, 1.6, 1.6), C(232, 222, 200), M.Limestone, false)
				B.drum("CrookBell", at + V(-5.2, 21.6, 0), 5, 4.6, C(232, 178, 88), M.Metal, false)
			end)
			shape(B, "crookglow", math.pi / 2, function() end)
			local p = B.put("BellSpot", at + V(0, 4.5, 0), V(1, 1, 1), C(255, 255, 255), M.SmoothPlastic, false, nil, { clear = 1 })
			local pp = Instance.new("ProximityPrompt")
			pp.Name, pp.ActionText, pp.ObjectText = "BellPrompt", "Ring it", "The last bell"
			pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = 0.8, 15, false
			pp.Parent = p
			pcall(function()
				pp.Triggered:Connect(function(q)
					local why = Z.ring(q)
					if why then
						X.toast(q, why)
					end
				end)
			end)
		end)
	end
	function Z.ring(p: any): string?
		local root, now = X.here[p], os.clock()
		if not root or flat(root.Position, mid) > 30 then
			return "Go closer to the bell."
		elseif Z.state ~= "still" then
			return "He is here already."
		elseif now < Z.ready then
			local s = Z.ready - now
			return if s > 90 then string.format("The bell is silent. Try again in %d minutes.", math.ceil(s / 60)) else string.format("The bell still swings. Try again in %d seconds.", math.ceil(s))
		end
		return Z.wake(p)
	end

	-- the card on the right
	function Z.has(p: any): boolean
		local r = X.here[p]
		return Z.state ~= "still" and r ~= nil and r.Parent ~= nil and flat(r.Position, mid) < D.reach + 260
	end
	function Z.view(p: any, card: any, root: any): boolean
		local far = flat(root.Position, mid)
		if far > 420 and not Z.has(p) then
			return false
		end
		local now = os.clock()
		card.title, card.at = Land.PLACES.edge.name, Kit.v3t(mid)
		if Z.state == "still" then
			card.at = if far > N.inner then card.at else nil -- (you stand on it)
			card.sub = Land.PLACES.edge.line
			card.objective = if now < Z.ready then "The bell is silent now" else "A bell hangs on the broken rock. Ring it when you are ready"
			return true
		end
		local out = (Z.out[p] or 0) - now
		-- (no mark over a goal that stands before you)
		card.at = if out > 0 then card.at else nil
		card.sub = string.format("%s  ·  part %d of 3", D.name, Z.part)
		if Z.state == "come" then
			card.sub, card.objective = Land.PLACES.edge.line, "Somebody heard the bell"
		elseif out > 0 then
			card.objective = string.format("Thrown off. Back in %d seconds", math.ceil(out))
		elseif Z.m and Z.left <= Z.m.hum.MaxHealth * 0.0005 then
			card.objective = "He is guarded. Wait for his next move"
		else
			card.objective = if Z.part == 1 then "Every blow is marked before it lands" elseif Z.part == 2 then "He runs. Ride and charge at him to stop him" else "The herd comes over all of it. Stand in the lit gaps"
		end
		return true
	end

	function Z.gone(p: any)
		Z.out[p], Z.downs[p] = nil, nil
	end
	function Z.step(now: number, _dt: number)
		if Z.state == "still" then
			return
		end
		local m, root = body()
		if not m then
			over(Z.m ~= nil and Z.m.hum.Health <= 0)
			return
		end
		if #there() > 0 then
			Z.seenAt = now
		elseif now - Z.seenAt > D.alone then
			for p, r in X.here do
				if r.Parent and flat(r.Position, mid) < 700 then
					X.toast(p, "Nobody was left on the rock. He is gone, and the bell hangs there again.")
				end
			end
			over(false)
			return
		end
		if Z.state ~= "fight" then
			if now >= Z.fightAt then
				local first = Z.state == "come"
				Z.state = "fight"
				Z.busy, Z.rest = now, now + (if first then 0.6 else 0.9)
				Z.left, Z.spent = m.hum.MaxHealth * D.most, nil
				F.tell({ fight = true, part = Z.part })
				if Z.part == 3 then
					breaks()
				end
			end
			return
		end
		-- (he never leaves the rock)
		if flat(root.Position, mid) > N.outer - 4 or root.Position.Y < mid.Y - 16 then
			root.CFrame = CFrame.new(keep(root.Position, 24) + V(0, (m.hum.HipHeight or 4) + root.Size.Y / 2, 0))
			root.AssemblyLinearVelocity = Vector3.zero
		end
		local share = m.hum.Health / math.max(1, m.hum.MaxHealth)
		if D.parts[Z.part] and share <= D.parts[Z.part] + 1e-4 then
			change(Z.part + 1)
			return
		end
		F.stepRuns(now, met)
		if now < Z.busy then
			return
		end
		F.attr("Charging", nil)
		if Z.spent then
			Z.rest = math.min(Z.rest, now + 0.5)
			Z.spent = nil
			m.exposedUntil = math.min(m.exposedUntil or 0, now + 0.5)
		end
		local p, d = F.near()
		if not p then
			F.stand()
			return
		end
		if now >= Z.rest then
			local list = if Z.part == 1 then D.ONE elseif Z.part == 2 then D.TWO else D.THREE
			Z.beat += 1
			Z.play(list[(Z.beat - 1) % #list + 1])
			return
		end
		-- between two moves: he turns to you and comes on, slowly
		local at = X.here[p].Position
		if d > 30 and now - Z.busy > 0.7 then
			F.go(keep(at + unit(at, root.Position) * 26), D.pace.walk)
		else
			F.face(at)
			F.stand()
		end
	end
	function Z.idle(_: number)
		if Z.state ~= "still" then
			over(false)
		end
		Z.out, Z.downs = {}, {}
	end
	return Z
end

return SteppeDrover
