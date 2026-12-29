--[[
	THE HOLLOW RIDER ON THE SALT MIRROR (BitLeveling, server). Hunter/SteppeRules.RIDER has every number, his body is
	Hunter/SteppePack, his arrival client/SteppeScene, the one in the water client/SteppeRiderView.

	Nobody is on the lake but a reflection, riding rings under the water. Come near the middle and he steps up. He is
	fought from the saddle or on foot: between his moves he rides round you, and after each he stands and turns his
	horse. The other one, the one in the water, does every move first: that is how you see it coming, with the mark on
	the ground. From half his Health on it rides too.

		local Z = SteppeRider.install(X)
		Z.wake(player) -> error?        he comes now
		Z.state                         "still" | "come" | "fight"
		Z.has(player), Z.left(player), Z.view(player, card), Z.step(now, dt), Z.idle(now), Z.onTile(t)
		Z.play(id, aim?)                one of his moves, now (tests, pictures)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local V = Vector3.new
local SteppeRider = {}

function SteppeRider.install(X: any): any
	local L, S, E, Kit, Land = X.L, X.S, X.E, X.Kit, X.land
	local Npcs = L.Npcs
	local D = X.rules.RIDER
	local lake = Land.LAKE
	local rng = Random.new()
	local Z: any = { state = "still", ready = 0, by = {}, serial = 0 }
	local mid = Land.at(lake.x, lake.z, 0)

	local function flat(a: Vector3, b: Vector3): number
		return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
	end
	-- a place kept on the lake: his horse stands on nothing else
	local function onLake(at: Vector3, margin: number?): Vector3
		local x, z = Land.of(at)
		local m = margin or 40
		for _ = 1, 24 do
			if Land.offLake(x, z) < -m then
				break
			end
			x, z = x + (lake.x - x) * 0.08, z + (lake.z - z) * 0.08
		end
		return Land.at(x, z, 0)
	end
	-- who is in it: on the lake or beside it, on their feet
	local function there(): { any }
		local out = {}
		for p, root in X.here do
			if p.Parent and root.Parent then
				local x, z = Land.of(root.Position)
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if Land.offLake(x, z) < D.edge and hum and hum.Health > 0 then
					table.insert(out, p)
				end
			end
		end
		return out
	end
	Z.there = there
	local function tell(d: any)
		for p, root in X.here do
			if root.Parent and flat(root.Position, mid) < 1400 then
				X.tell(p, { rider = d })
			end
		end
	end
	local function body(): (any, any)
		local m = Z.m
		local root = m and m.model and m.model.PrimaryPart
		if root and root.Parent and not m.removed and m.hum.Health > 0 then
			return m, root
		end
		return nil, nil
	end
	local function attr(name: string, v: any)
		pcall(function()
			Z.m.model:SetAttribute(name, v)
		end)
	end

	-- ── what he marks and what it does ──
	local function inside(shape: string, at: Vector3, o: any, pos: Vector3): boolean
		local dx, dz = pos.X - at.X, pos.Z - at.Z
		local d = math.sqrt(dx * dx + dz * dz)
		if shape == "circle" then
			return d <= o.radius + 1
		elseif shape == "ring" then
			return d >= o.inner and d <= o.radius
		elseif shape == "cone" then
			return d <= o.radius and d > 3 and (dx * o.dir.X + dz * o.dir.Z) / math.max(d, 1e-3) >= math.cos(math.rad(o.angle / 2))
		end
		local along = dx * o.dir.X + dz * o.dir.Z
		local side = math.abs(-dx * o.dir.Z + dz * o.dir.X)
		return along >= -3 and along <= o.length and side <= o.width / 2 + 1
	end
	Z.inside = inside
	local function strike(p: any, share: number): boolean
		local m = body()
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if not m or not h or h.Health <= 0 then
			return false
		end
		return (L.strikePlayer(m, p, h.MaxHealth * share * (if Z.two then 1.15 else 1) * (if m.open then m.open.ease else 1)) or 0) > 0
	end
	local function mark(shape: string, at: Vector3, o: any, after: number, share: number?, run: boolean?): number
		Z.serial += 1
		local id = 7100000 + Z.serial
		local ground = V(at.X, mid.Y, at.Z)
		local msg: any = { fx = "telegraph", id = id, shape = shape, at = Kit.v3t(ground), time = after, source = "boss", radius = o.radius, length = o.length, width = o.width, angle = o.angle, inner = o.inner }
		if o.dir then
			msg.dir = { o.dir.X, 0, o.dir.Z }
		end
		for _, p in there() do
			E.send(p, msg)
		end
		pcall(function()
			table.insert(Npcs.MonsterAI.zones, { shape = if shape == "cone" or shape == "line" then shape else "circle", at = ground, r = if shape == "line" then o.width / 2 else o.radius, dir = o.dir, len = o.length or o.radius, angle = (o.angle or 90) / 2, untilT = os.clock() + after + 0.1 })
		end)
		local fight = Z.fight
		task.delay(after, function()
			local hit = false
			if share and Z.fight == fight and Z.state == "fight" and body() then
				for _, p in there() do
					local r = X.here[p]
					if r and inside(shape, ground, o, r.Position) and strike(p, share) then
						hit = true
					end
				end
			end
			for _, p in there() do
				E.send(p, { fx = "telegraphEnd", id = id, hit = hit, shape = shape, at = msg.at, dir = msg.dir, length = o.length, width = o.width, radius = o.radius, inner = o.inner, angle = o.angle })
			end
		end)
		local _ = run
		return id
	end

	-- ── he rides ──
	local function face(to: Vector3)
		local _, root = body()
		if root then
			local d = V(to.X - root.Position.X, 0, to.Z - root.Position.Z)
			if d.Magnitude > 1 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + d)
			end
		end
	end
	local function go(to: Vector3, speed: number)
		local m = body()
		if m then
			m.hum.WalkSpeed = speed
			m.hum:MoveTo(V(to.X, mid.Y, to.Z))
		end
	end
	local function stand()
		local _, root = body()
		if root then
			go(root.Position, 0)
		end
	end
	local function near(): (any, number)
		local _, root = body()
		local best, bd = nil, 1e9
		if root then
			for _, p in there() do
				local d = flat(X.here[p].Position, root.Position)
				if d < bd then
					best, bd = p, d
				end
			end
		end
		return best, bd
	end
	-- (each move at another of them, when there are several)
	local function aimAt(): any
		local list = there()
		if #list == 0 then
			return nil
		end
		Z.turn = (Z.turn or 0) + 1
		return list[1 + Z.turn % #list]
	end

	-- a run along a line: whoever is beside him as he comes through is struck once. `other`: not he, the one from
	-- the water; it has no body here, only a place
	local function run(from: Vector3, dir: Vector3, length: number, o: any, other: boolean?)
		Z.runs = Z.runs or {}
		table.insert(Z.runs, { from = from, dir = dir, length = length, o = o, other = other, t0 = os.clock(), struck = {}, long = length / D.pace.run })
	end
	local function line(o: any, from: Vector3, to: Vector3): (Vector3, number)
		local d = V(to.X - from.X, 0, to.Z - from.Z)
		local dir = if d.Magnitude > 1 then d.Unit else V(0, 0, 1)
		-- (he turns before the shore)
		local length = math.max(70, d.Magnitude + o.past)
		while length > 60 and Land.offLake(Land.of(from + dir * length)) > -14 do
			length -= 8
		end
		return dir, length
	end
	local MOVES = {}
	function MOVES.lance(o: any, at: Vector3, aim: Vector3): number
		local dir, length = line(o, at, aim)
		face(at + dir * 50)
		mark("line", at, { length = length, width = o.width, dir = dir }, o.after, nil)
		tell({ move = "lance", from = Kit.v3t(at), dir = { dir.X, 0, dir.Z }, length = length, after = o.after, run = D.pace.run })
		local fight = Z.fight
		task.delay(o.after, function()
			if Z.fight == fight and Z.state == "fight" then
				run(at, dir, length, o)
			end
		end)
		return o.after + length / D.pace.run
	end
	function MOVES.cross(o: any, at: Vector3, aim: Vector3): number
		local took = MOVES.lance(o, at, aim)
		-- (the other comes from the side: across his line, over the same place)
		local d = V(aim.X - at.X, 0, aim.Z - at.Z)
		local ahead = if d.Magnitude > 1 then d.Unit else V(0, 0, 1)
		local side = V(-ahead.Z, 0, ahead.X) * (if (Z.turn or 0) % 2 == 0 then 1 else -1)
		local from = onLake(aim + side * 95 - ahead * 20, 20)
		local dir, length = line(o, from, aim)
		mark("line", from, { length = length, width = o.width, dir = dir }, o.after + 0.35, nil)
		tell({ move = "other", from = Kit.v3t(from), dir = { dir.X, 0, dir.Z }, length = length, after = o.after + 0.35, run = D.pace.run })
		local fight = Z.fight
		task.delay(o.after + 0.35, function()
			if Z.fight == fight and Z.state == "fight" then
				run(from, dir, length, o, true)
			end
		end)
		return took + 0.35
	end
	function MOVES.ring(o: any, at: Vector3): number
		stand()
		mark("ring", at, { inner = o.inner, radius = o.radius }, o.after, o.share)
		tell({ move = "ring", at = Kit.v3t(at), inner = o.inner, radius = o.radius, after = o.after })
		return o.after
	end
	function MOVES.shards(o: any, at: Vector3, aim: Vector3): number
		stand()
		local a0 = math.atan2(aim.X - at.X, aim.Z - at.Z)
		local each = 180 / o.n
		for turn = 0, 1 do
			local after = o.after + turn * o.next
			for i = 0, o.n - 1 do
				local a = a0 + math.rad(i * 2 * each + turn * each)
				local dir = V(math.sin(a), 0, math.cos(a))
				local fight = Z.fight
				task.delay(if turn == 0 then 0 else o.after * 0.75, function()
					if Z.fight == fight and Z.state == "fight" then
						mark("cone", at, { radius = o.radius, angle = each, dir = dir }, after - (if turn == 0 then 0 else o.after * 0.75), o.share)
					end
				end)
			end
			tell({ move = "shards", at = Kit.v3t(at), a = a0 + math.rad(turn * each), n = o.n, radius = o.radius, after = after })
		end
		return o.after + o.next
	end
	function MOVES.fall(o: any): number
		stand()
		local fight = Z.fight
		for i = 0, o.n + (if Z.two then 2 else 0) - 1 do
			task.delay(i * o.every, function()
				if Z.fight ~= fight or Z.state ~= "fight" or not body() then
					return
				end
				for k, p in there() do
					if k > 6 then
						break
					end
					local r = X.here[p]
					local v = r.AssemblyLinearVelocity
					-- (every second one where you will be, the others where you are)
					local lead = if i % 2 == 1 then o.after * 0.75 else 0.1
					local at = r.Position + V(v.X, 0, v.Z) * lead
					mark("circle", at, { radius = o.radius }, o.after, o.share)
					tell({ move = "fall", at = Kit.v3t(V(at.X, mid.Y, at.Z)), radius = o.radius, after = o.after })
				end
			end)
		end
		return o.after + o.n * o.every
	end
	function Z.play(id: string, who: any?): number?
		local m, root = body()
		local p = who or aimAt()
		local r = p and X.here[p]
		local o = D.MOVES[id]
		if not (m and root and r and o and MOVES[id]) then
			return nil
		end
		Z.move, Z.last = id, id
		local at = V(root.Position.X, mid.Y, root.Position.Z)
		face(r.Position)
		attr("Charging", id)
		attr("MoveLen", o.after)
		local took = MOVES[id](o, at, V(r.Position.X, mid.Y, r.Position.Z))
		Z.busy = os.clock() + took
		Z.rest = Z.busy + o.rest
		return took
	end

	-- met by a charge from the saddle, or his run is over
	local function thrown(p: any, o: any)
		local m, root = body()
		if not m then
			return
		end
		local now = os.clock()
		Z.runs = {}
		m.exposedUntil, m.exposeMult = now + o.open, math.max(m.exposeMult or 1, 1.5)
		Z.busy, Z.rest = now + 0.2, now + o.open
		stand()
		attr("Charging", nil)
		L.fx("stagger", { at = Kit.v3t(root.Position) })
		tell({ open = o.open, at = Kit.v3t(root.Position) })
		for _, q in there() do
			X.toast(q, if q == p then "You met his run. He is open: strike!" else "He is open: strike!")
		end
	end
	Z.thrown = thrown
	local function stepRuns(now: number)
		local keep = {}
		for _, r in Z.runs or {} do
			local gone = (now - r.t0) * D.pace.run
			local k = math.min(gone, r.length)
			local m, root = body()
			if not m then
				break
			end
			if not r.other then
				go(r.from + r.dir * (r.length + 6), D.pace.run)
			end
			local open = false
			for _, p in there() do
				local pr = X.here[p]
				local dx, dz = pr.Position.X - r.from.X, pr.Position.Z - r.from.Z
				local along = dx * r.dir.X + dz * r.dir.Z
				local side = math.abs(-dx * r.dir.Z + dz * r.dir.X)
				if not r.struck[p] and side <= r.o.width / 2 + 1 and along >= (r.k or -4) - 6 and along <= k + 6 then
					local w = L.walking[p]
					-- your own charge, at him, a moment ago
					local v = pr.AssemblyLinearVelocity
					if not r.other and w and now - (w.chargedAt or -99) < 1.1 and v.X * r.dir.X + v.Z * r.dir.Z < 5 then
						open = true
						r.struck[p] = true
						thrown(p, r.o)
						break
					end
					r.struck[p] = true
					strike(p, r.o.share)
				end
			end
			if open then
				return
			end
			r.k = k
			if gone < r.length then
				table.insert(keep, r)
			elseif not r.other then
				stand()
				attr("Charging", nil)
				local _ = root
			end
		end
		Z.runs = keep
	end

	-- ── he comes ──
	function Z.wake(p: any?): string?
		if Z.state ~= "still" then
			return "He is here already."
		end
		local at = Land.at(lake.x, lake.z, 0)
		for _, d in { { 0, 0 }, { 300, 0 }, { -300, 0 }, { 0, 300 }, { 0, -300 } } do
			X.tiles.need(lake.x + d[1], lake.z + d[2])
		end
		local who = there()
		if p and #who == 0 then
			table.insert(who, p)
		end
		local toward = who[1] and X.here[who[1]]
		-- (in front of whoever came, never on top of them)
		if toward and flat(toward.Position, at) < 60 then
			local d = V(at.X - toward.Position.X, 0, at.Z - toward.Position.Z)
			at = onLake(toward.Position + (if d.Magnitude > 2 then d.Unit else V(1, 0, 0)) * 66)
		end
		local ev: any = { id = "steppe_rider", rank = D.rank, monsters = {}, scores = {} }
		local m = Kit.boss(L, { trackMonster = function() end, ownIncident = E.ownIncident }, ev, D.kind, at + V(0, 5, 0), {
			rank = D.rank, scale = D.scale, hp = 1, dmg = 1, name = D.name, title = D.title,
			take = function(_, life: any): number
				-- (nobody strikes him while he comes up; and only from where he can strike back)
				if Z.state ~= "fight" then
					return 0
				end
				for q in X.here do
					local s = S.sessions[q]
					if s and L.lifeOf(s) == life then
						Z.by[q] = (Z.by[q] or 0) + 1
					end
				end
				return 1
			end,
		})
		if not m then
			return "He didn't come. Try again."
		end
		m.steppe = Z
		m.onLethal = function(_, q: any, hum: any): boolean
			return X.fell(q, hum)
		end
		-- (what he does is all here: nothing of the common mind)
		m.busyUntil = math.huge
		m.def.speed = D.pace.circle
		m.baseSpeed = D.pace.circle
		m.home = at
		Kit.fit(L, m, { rank = D.rank, near = who })
		Z.m, Z.by, Z.two, Z.runs, Z.fight = m, {}, false, {}, (Z.fight or 0) + 1
		Z.state, Z.fightAt = "come", os.clock() + D.scene + 0.3
		Z.turn, Z.beat, Z.seen, Z.busy, Z.rest = 0, 0, os.clock(), Z.fightAt, Z.fightAt + 0.8
		X.light("mirror")
		if toward then
			face(toward.Position)
		end
		tell({ come = true, at = Kit.v3t(at) })
		for _, q in who do
			X.safeFor(q, D.scene + 0.8)
		end
		pcall(function()
			local cf, size = m.model:GetBoundingBox()
			E.cine(who, { kind = "worldBoss", island = Land.ID, title = string.upper(D.name), sub = D.title, rank = D.rank, hold = D.scene, scale = D.scale, body = m.model, at = Kit.v3t(m.model.PrimaryPart.Position), center = Kit.v3t(cf.Position), extent = Kit.v3t(size) })
		end)
		return nil
	end
	-- he goes: beaten (won), or left alone
	local function over(won: boolean)
		local m = Z.m
		local at = mid
		pcall(function()
			at = m.model.PrimaryPart.Position
		end)
		Z.state, Z.m, Z.runs = "still", nil, {}
		Z.fight += 1
		Z.ready = os.clock() + (if won then D.calm else D.soon)
		X.light(nil)
		tell({ gone = true, won = won, at = Kit.v3t(V(at.X, mid.Y, at.Z)) })
		if not won then
			if m then
				pcall(Npcs.removeMonster, m)
			end
			return
		end
		L.fx("kill", { at = Kit.v3t(at), rank = D.rank, kind = m.kind, boss = true })
		task.delay(1.2, function()
			pcall(Npcs.removeMonster, m)
		end)
		for p in Z.by do
			if p.Parent and X.here[p] then
				local worth = X.worth(p, "rider")
				local pay = if worth == 1 then D.first else D.again
				X.pay(p, { money = pay.money, xp = pay.xp, shards = pay.shards, title = "THE HOLLOW RIDER IS DOWN", text = "The lake is only a lake again", key = "rider", level = "headline", log = "Beat the Hollow Rider on the Salt Mirror.", stats = { bosses = 1 } })
				if X.play then
					X.play.count(p, "rider")
				end
			end
		end
	end
	Z.over = over

	function Z.has(p: any): boolean
		if Z.state == "still" then
			return false
		end
		local r = X.here[p]
		if not r or not r.Parent then
			return false
		end
		return Land.offLake(Land.of(r.Position)) < D.edge
	end
	function Z.left(_: any) end
	function Z.onTile(_: any) end
	-- the card: his bar is on the screen already; this is what to do
	function Z.view(p: any, out: any): boolean
		if not Z.has(p) then
			return false
		end
		out.goal = if Z.state == "come" then "Somebody comes up out of the water" elseif Z.two then "Two of them ride now. Never stand where their lines cross" else "The one in the water moves first. Watch it"
		return true
	end
	function Z.step(now: number, dt: number)
		if Z.state == "still" then
			if now < Z.ready then
				return
			end
			for p, root in X.here do
				if root.Parent and flat(root.Position, mid) < D.wake then
					local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 and not (X.play and X.play.racers[p]) then
						Z.wake(p)
						return
					end
				end
			end
			return
		end
		local m, root = body()
		if not m then
			over(Z.state == "fight" and Z.m ~= nil and Z.m.hum.Health <= 0)
			return
		end
		-- (whoever fights him is in the water, and he too)
		if #there() > 0 then
			Z.seen = now
		elseif now - Z.seen > D.alone then
			over(false)
			return
		end
		if Z.state == "come" then
			if now >= Z.fightAt then
				Z.state = "fight"
				tell({ fight = true })
			end
			return
		end
		local x, z, y = Land.of(root.Position)
		if Land.offLake(x, z) > 6 or y < lake.y - 30 then
			root.CFrame = CFrame.new(onLake(root.Position) + V(0, (m.hum.HipHeight or 4) + root.Size.Y / 2, 0))
			root.AssemblyLinearVelocity = Vector3.zero
		end
		if not Z.two and m.hum.Health <= m.hum.MaxHealth * D.half then
			Z.two = true
			Z.beat = 0
			Z.rest = math.max(Z.rest, now + 1.6)
			tell({ two = true })
			attr("Phase", 2)
			for _, p in there() do
				X.toast(p, "The one in the water rides too.")
			end
		end
		stepRuns(now)
		if now < Z.busy then
			return
		end
		attr("Charging", nil)
		local p, d = near()
		if not p then
			stand()
			return
		end
		if now >= Z.rest then
			local list = if Z.two then D.TWO else D.ONE
			Z.beat += 1
			Z.play(list[(Z.beat - 1) % #list + 1])
			return
		end
		-- between two moves: first he stands and turns his horse, then he rides round you
		local at = X.here[p].Position
		if Z.rest - now > 0.9 and now - Z.busy < 1.5 then
			face(at)
			stand()
		else
			local a = math.atan2(root.Position.X - at.X, root.Position.Z - at.Z) + 0.55 * (if (Z.turn or 0) % 2 == 0 then 1 else -1)
			local reach = math.clamp(d, 30, 58)
			go(onLake(V(at.X + math.sin(a) * reach, mid.Y, at.Z + math.cos(a) * reach), 24), if d > 90 then D.pace.circle * 1.4 else D.pace.circle)
		end
		local _ = dt
	end
	-- nobody is on the steppe at all
	function Z.idle(_: number)
		if Z.state ~= "still" then
			over(false)
		end
	end
	return Z
end
local _ = ReplicatedStorage
return SteppeRider
