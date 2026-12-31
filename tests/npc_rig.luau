--[[
	THE PEOPLE AND THE MONSTERS WITH BODIES THAT REALLY WALK (a rig for tests/npc_audit and
	tests/npc_sense_check). On tests/live_rig nobody moves: MoveTo does nothing and no wall is ever in
	the way. Here a body told to go somewhere goes there at its own speed, turns the way it walks, is
	stopped by walls, pillars and shut doors (it slides along them, as a Humanoid does), and a ray
	meets what stands in its way. So where they stand, how they come at you and what they walk into
	can be put in numbers.

		local R = require("./npc_rig").new({ civilians = 60 })
		R.enter({ rank = 3, class = "fighter", team = 3, kind = "gate" | "red" }) -> inst
		R.walk(inst, { seconds, onStep = function(now, dt) end, still = function() -> bool })
		R.tick(dt)              the bodies walk, the server thinks, and what it cost is counted
		R.cost()                -> { [what] = real seconds per second of the game }
		R.hits                  { { t, m, kind, victim, with } }  every blow of a monster that landed (with: which special)
		R.at(x)                 where a body is
	What only Studio can show: the push of two bodies against each other, stairs, jumps, paths.
]]
local Rig = require("./scaling_rig")
local LiveRig = require("./live_rig")

local NpcRig = {}
local clock = os.clock

function NpcRig.new(o: any?): any
	o = o or {}
	local boot = LiveRig.boot
	local pathOf: any = nil -- (set below: the way round what stands in a Gate)
	LiveRig.boot = function(b: any)
		b.civilians, b.players = o.civilians or b.civilians, o.players or b.players
		local env = boot(b)
		-- (PathfindingService: a way over the same boxes the bodies bump into)
		local game_ = env.Loader.globals.game
		local real = game_.GetService
		local Enum_ = env.roblox.Enum
		local PATHS = { CreatePath = function(_, how: any)
			local list = nil
			local path: any = { Status = Enum_.PathStatus.NoPath }
			function path.ComputeAsync(_, from: any, goal: any)
				list = pathOf and pathOf(from, goal, how and how.AgentRadius or 2)
				path.Status = if list then Enum_.PathStatus.Success else Enum_.PathStatus.NoPath
			end
			function path.GetWaypoints(_)
				local out = {}
				for i, p in list or {} do
					out[i] = { Position = p, Action = Enum_.PathWaypointAction.Walk }
				end
				return out
			end
			function path.Destroy() end
			return path
		end }
		game_.GetService = function(self: any, name: string)
			return if name == "PathfindingService" then PATHS else real(self, name)
		end
		return env
	end
	local rig = Rig.new({ cframe = true })
	LiveRig.boot = boot
	local env = rig.env
	local S = env.S
	local R: any = { rig = rig, env = env, S = S, hits = {}, spent = {}, simulated = 0 }
	local V3, CF = env.roblox.Vector3, env.Loader.globals.CFrame
	R.V3, R.CF = V3, CF
	local Npcs = rig.Npcs
	local Allies = env.Loader.require(env.server.HunterLive.Allies)
	local D = S.HunterLive.dungeons
	local Fall = env.Loader.require(env.server.HunterLive.DungeonFall)
	local Feel = env.Loader.require(env.shared.Hunter.WeaponFeel)
	R.Npcs, R.Allies, R.D = Npcs, Allies, D
	local HW, sim = env.Engine.HunterWorld, env.sim
	D.forceGoal, D.salt = "clear", 11
	env.sessions[1].openingFinished = true
	local unwrap = env.unwrap
	local function flat(v: any): any
		return V3.new(v.X, 0, v.Z)
	end
	R.flat = flat
	function R.at(x: any): any
		local root = x and x.model and x.model.PrimaryPart
		return root and root.CFrame.Position
	end

	-- ── what it costs (real time; the test's own clock is a real one) ──
	local function timed(tbl: any, key: string, word: string)
		local real = tbl[key]
		if not real then
			return
		end
		tbl[key] = function(...)
			local t = clock()
			local out = table.pack(real(...))
			R.spent[word] = (R.spent[word] or 0) + clock() - t
			return table.unpack(out, 1, out.n)
		end
	end
	do
		local real = Npcs.stepMonsters
		Npcs.stepMonsters = function(onHit: any)
			local t = clock()
			local r = real(function(m: any, kind: string, victim: any, ...)
				table.insert(R.hits, { t = env.now(), m = m, kind = kind, victim = victim, dmg = (m.def.dmg or 0) * (tonumber((...)) or 1), with = m.hitWith })
				return onHit(m, kind, victim, ...)
			end)
			R.spent.monsters = (R.spent.monsters or 0) + clock() - t
			return r
		end
	end
	-- (who each one is really after: a boss keeps no `target` of its own)
	do
		local AI = Npcs.MonsterAI
		local real = AI.step
		AI.step = function(m: any, target: any, ...)
			m._after = target
			return real(m, target, ...)
		end
	end
	timed(Npcs, "stepCivilians", "civilians")
	timed(Allies, "step", "allies")
	function R.cost(): any
		local out = {}
		for k, v in R.spent do
			out[k] = v / math.max(0.001, R.simulated)
		end
		return out
	end
	function R.resetCost()
		R.spent, R.simulated = {}, 0
	end

	-- ── what stands in the way: boxes, by the sixteen studs they stand in ──
	local CELL = 16
	local grid: { [number]: { any } } = {}
	R.solids = 0
	function R.clearSolids()
		grid = {}
		R.solids = 0
	end
	function R.solid(model: any, skip: ((any) -> boolean)?)
		local real = unwrap(model)
		for _, p in real:GetDescendants() do
			if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Ramp" and not p:GetAttribute("Floor") and not (skip and skip(p)) then
				local cf, h = p.CFrame, p.Size / 2
				local rx, ry, rz = cf.RightVector, cf.UpVector, cf.LookVector
				local up = math.abs(rx.Y) * h.X + math.abs(ry.Y) * h.Y + math.abs(rz.Y) * h.Z
				local ex = math.abs(rx.X) * h.X + math.abs(ry.X) * h.Y + math.abs(rz.X) * h.Z
				local ez = math.abs(rx.Z) * h.X + math.abs(ry.Z) * h.Y + math.abs(rz.Z) * h.Z
				local q = { part = p, cf = cf, h = h, y0 = cf.Position.Y - up, y1 = cf.Position.Y + up, ex = ex, ez = ez, x = cf.Position.X, z = cf.Position.Z, name = p.Name }
				R.solids += 1
				for i = math.floor((q.x - ex - 3) / CELL), math.floor((q.x + ex + 3) / CELL) do
					for k = math.floor((q.z - ez - 3) / CELL), math.floor((q.z + ez + 3) / CELL) do
						local id = i * 8192 + k
						local list = grid[id]
						if not list then
							list = {}
							grid[id] = list
						end
						table.insert(list, q)
					end
				end
			end
		end
	end
	-- (a body of radius r with its feet at `feet`: what it would stand in there)
	function R.blocked(x: number, z: number, feet: number, r: number): any?
		for _, q in grid[math.floor(x / CELL) * 8192 + math.floor(z / CELL)] or {} do
			if q.y1 > feet + 1.7 and q.y0 < feet + 4.6 and math.abs(x - q.x) < q.ex + r and math.abs(z - q.z) < q.ez + r and q.part.Parent then
				local l = q.cf:PointToObjectSpace(V3.new(x, math.clamp(feet + 3, q.y0, q.y1), z))
				local ax, ay, az = math.max(0, math.abs(l.X) - q.h.X), math.max(0, math.abs(l.Y) - q.h.Y), math.max(0, math.abs(l.Z) - q.h.Z)
				if ax * ax + ay * ay + az * az < r * r then
					return q
				end
			end
		end
		return nil
	end
	-- (the first box a ray meets)
	function R.ray(from: any, dir: any): any?
		local len = dir.Magnitude
		if len < 0.01 then
			return nil
		end
		local best, bt = nil, 1
		local seen = {}
		local steps = math.max(1, math.ceil(flat(dir).Magnitude / (CELL * 0.45)))
		for s = 0, steps do
			local p = from + dir * (s / steps)
			for _, q in grid[math.floor(p.X / CELL) * 8192 + math.floor(p.Z / CELL)] or {} do
				if not seen[q] then
					seen[q] = true
					if q.part.Parent then
						local a, d = q.cf:PointToObjectSpace(from), q.cf:VectorToObjectSpace(dir)
						local t0, t1, ok = 0, 1, true
						for _, ax in { "X", "Y", "Z" } do
							local pa, da, h = (a :: any)[ax], (d :: any)[ax], (q.h :: any)[ax]
							if math.abs(da) < 1e-7 then
								if math.abs(pa) > h then
									ok = false
									break
								end
							else
								local u, v = (-h - pa) / da, (h - pa) / da
								if u > v then
									u, v = v, u
								end
								t0, t1 = math.max(t0, u), math.min(t1, v)
								if t0 > t1 then
									ok = false
									break
								end
							end
						end
						if ok and t0 < bt and t0 > 0 then
							best, bt = q, t0
						end
					end
				end
			end
			if best then
				break
			end
		end
		if best then
			return { Position = from + dir * bt, Normal = V3.new(0, 1, 0), Distance = len * bt, Instance = best.part }
		end
		return nil
	end
	-- the way from here to there round what stands between (cells of 2.5 studs, eight ways)
	local STEP = 2.5
	local free: { [number]: { [number]: boolean } } = {}
	local shutParts = 0
	function R.path(from: any, goal: any, radius: number?): { any }?
		local r = math.clamp(radius or 1.6, 1, 4)
		-- (by height too: what is open to somebody up on a ledge is the ledge's own side to those below)
		local rk = math.floor(r * 2) + 100 * math.floor((from.Y - 3) / 2 + 0.5)
		local known = free[rk]
		if not known then
			known = {}
			free[rk] = known
		end
		local feet = from.Y - 3
		local function open(i: number, k: number): boolean
			local id = (i + 20000) * 65536 + (k + 20000)
			local v = known[id]
			if v == nil then
				v = R.blocked(i * STEP, k * STEP, feet, r) == nil
				known[id] = v
			end
			return v
		end
		local function near(x: number, z: number): (number?, number?)
			local i, k = math.floor(x / STEP + 0.5), math.floor(z / STEP + 0.5)
			for ring = 0, 4 do
				for a = -ring, ring do
					for b = -ring, ring do
						if math.max(math.abs(a), math.abs(b)) == ring and open(i + a, k + b) then
							return i + a, k + b
						end
					end
				end
			end
			return nil, nil
		end
		local si, sk = near(from.X, from.Z)
		local gi, gk = near(goal.X, goal.Z)
		if not si or not gi then
			return nil
		end
		-- (A*, on a heap)
		local function h(i: number, k: number): number
			local a, b = math.abs(i - gi), math.abs(k - gk)
			return math.max(a, b) + 0.414 * math.min(a, b)
		end
		local heap: { any } = {}
		local function push(f: number, i: number, k: number)
			local n = #heap + 1
			heap[n] = { f, i, k }
			while n > 1 do
				local p = n // 2
				if heap[p][1] <= heap[n][1] then
					break
				end
				heap[p], heap[n] = heap[n], heap[p]
				n = p
			end
		end
		local function pop(): any
			local top = heap[1]
			local last = table.remove(heap)
			if #heap > 0 then
				heap[1] = last
				local n = 1
				while true do
					local c = n * 2
					if c > #heap then
						break
					end
					if c < #heap and heap[c + 1][1] < heap[c][1] then
						c += 1
					end
					if heap[n][1] <= heap[c][1] then
						break
					end
					heap[n], heap[c] = heap[c], heap[n]
					n = c
				end
			end
			return top
		end
		local function key(i: number, k: number): number
			return (i + 20000) * 65536 + (k + 20000)
		end
		local cost, came, shut = { [key(si, sk)] = 0 }, {}, {}
		push(h(si, sk), si, sk)
		local tries = 0
		while #heap > 0 and tries < 14000 do
			tries += 1
			local q = pop()
			local i, k = q[2], q[3]
			local id = key(i, k)
			if shut[id] then
				continue
			end
			shut[id] = true
			if i == gi and k == gk then
				local list = {}
				local at: any = { i, k }
				while at do
					table.insert(list, 1, V3.new(at[1] * STEP, from.Y, at[2] * STEP))
					at = came[key(at[1], at[2])]
				end
				-- (straightened: every third, and the corners)
				local out = {}
				for n, p in list do
					local keep = n == 1 or n == #list
					if not keep then
						local a, b = list[n] - list[n - 1], list[n + 1] - list[n]
						keep = a.X ~= b.X or a.Z ~= b.Z or n % 3 == 0
					end
					if keep then
						table.insert(out, p)
					end
				end
				return out
			end
			for a = -1, 1 do
				for b = -1, 1 do
					if a ~= 0 or b ~= 0 then
						local ni, nk = i + a, k + b
						local nid = key(ni, nk)
						if not shut[nid] and open(ni, nk) and (a == 0 or b == 0 or (open(ni, k) and open(i, nk))) then
							local g = cost[id] + (if a ~= 0 and b ~= 0 then 1.414 else 1)
							if g < (cost[nid] or math.huge) then
								cost[nid] = g
								came[nid] = { i, k }
								push(g + h(ni, nk), ni, nk)
							end
						end
					end
				end
			end
		end
		return nil
	end
	-- (a door that has opened since: the cells are asked again)
	function R.opened()
		free = {}
	end
	pathOf = function(from: any, goal: any, r: number)
		return R.path(from, goal, r)
	end
	-- (the ground: a Gate's own floors, or the street)
	R.groundAt = nil
	env.ray = function(from: any, dir: any): any?
		local flatLen = flat(dir).Magnitude
		if dir.Y < -1 and flatLen < 0.5 then
			local y = if R.groundAt then R.groundAt(from) else nil
			if y and y <= from.Y and y >= from.Y + dir.Y then
				return { Position = V3.new(from.X, y, from.Z), Normal = V3.new(0, 1, 0), Distance = from.Y - y, Instance = nil }
			end
			return nil
		end
		return R.ray(from, dir)
	end

	-- ── the walking ──
	env.METHODS.MoveTo = function(real: any, to: any)
		if typeof(to) == "Vector3" then
			real:SetAttribute("Goal", to)
			real:SetAttribute("GoalAt", env.now())
		end
	end
	env.METHODS.Move = function(real: any, dir: any)
		real:SetAttribute("Goal", nil)
	end
	-- (read off a Humanoid that was never told: an error here, false in Roblox)
	local function lying(hum: any): boolean
		local ok, v = pcall(function()
			return hum.PlatformStand
		end)
		return ok and v == true
	end
	local function stepBody(m: any, dt: number, ground: boolean?)
		local model = m.model
		local real = unwrap(model)
		if not real or not real.Parent then
			return
		end
		local root = real.PrimaryPart
		local hum = unwrap(m.hum)
		if not root or root.Anchored then
			return
		end
		m._moved, m._wall, m._want = 0, nil, 0
		if hum.Health <= 0 or m.knocked or lying(hum) then
			return
		end
		local goal = hum:GetAttribute("Goal")
		-- (a Humanoid gives up on a goal it wasn't told again for eight seconds)
		if not goal or env.now() - (hum:GetAttribute("GoalAt") or 0) > 8 then
			return
		end
		local cf = root.CFrame
		local at = cf.Position
		local dx, dz = goal.X - at.X, goal.Z - at.Z
		local d = math.sqrt(dx * dx + dz * dz)
		if d <= 1 then
			return
		end
		local speed = hum.WalkSpeed
		local step = math.min(d, speed * dt)
		if step <= 0 then
			return
		end
		m._want = step
		local ux, uz = dx / d, dz / d
		local half = if m.def then math.clamp(math.min(root.Size.X, root.Size.Z) / 2, 0.8, 3.2) else 1
		local feet = m._feet or at.Y - 3
		local nx, nz = at.X + ux * step, at.Z + uz * step
		local hit = R.blocked(nx, nz, feet, half)
		-- (a jump: up onto whatever is no higher than it carries)
		local jumps, power = false, 50
		if hit and m.ally then
			pcall(function()
				jumps, hum.Jump = hum.Jump == true, false
				power = tonumber(hum.JumpPower) or 50
			end)
		end
		if jumps and hit.y1 - feet < power ^ 2 / 392.4 and not R.blocked(nx, nz, hit.y1, half) then
			m._moved = step
			root.CFrame = CF.lookAt(V3.new(nx, hit.y1 + 3, nz), V3.new(nx + ux, hit.y1 + 3, nz + uz))
			return
		end
		if hit and not R.blocked(at.X, at.Z, feet, half) then
			if math.abs(ux) > 0.15 and not R.blocked(nx, at.Z, feet, half) then
				nz = at.Z
			elseif math.abs(uz) > 0.15 and not R.blocked(at.X, nz, feet, half) then
				nx = at.X
			else
				nx, nz = at.X, at.Z
			end
			m._wall = hit
		end
		local mx, mz = nx - at.X, nz - at.Z
		m._moved = math.sqrt(mx * mx + mz * mz)
		local y = at.Y
		if R.groundAt and (ground or m.ally or m.fighter) then
			local g = R.groundAt(V3.new(nx, at.Y + 2, nz))
			if g and math.abs(g + 3 - y) < 6 then
				y = g + 3
			end
		end
		if m._moved > 0.01 then
			root.CFrame = CF.lookAt(V3.new(nx, y, nz), V3.new(nx + ux, y, nz + uz))
		end
	end
	function R.march(dt: number, people: boolean?)
		for _, list in { Npcs.monsters, Npcs.responders, if people then Npcs.civilians else {} } do
			for _, m in list do
				stepBody(m, dt)
			end
		end
	end
	function R.tick(dt: number, people: boolean?)
		R.march(dt, people)
		R.simulated += dt
		env.tick(dt)
	end

	-- ── into a Gate ──
	-- o: { rank, class, team = how many of the guild (or a list of { class, name, rank, rel }), kind }
	local LETTER = Rig.LETTER
	function R.enter(o2: any): any
		local rank, class = o2.rank, o2.class or "fighter"
		local player, session = rig.player, rig.session
		local life = rig.dress({ class = class, rank = rank, kind = o2.dress or "typical" })
		life.year, life.flags.awakened = 8, true
		HW.state(life).mode = "normal"
		local counts = HW.state(life).counts or {}
		HW.state(life).counts = counts
		counts.raids = 5
		local _, mode = HW.modeOf(sim, life)
		local inc = HW.spawn(life, { cfg = HW.config(env.pack), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
		inc.n = (HW.state(life).serial or 0) + 1
		inc.rank, inc.readRank, inc.kind = rank, rank, o2.kind or "gate"
		inc.dungeon = o2.place or inc.dungeon
		life.pending, life.queue, life.scheduled = nil, {}, {}
		local id = "hw_raid_" .. string.lower(LETTER[rank])
		if not sim.eventsById[id] then
			id = "hw_raid_" .. LETTER[rank]
		end
		HW.queueCard(sim, life, id, inc, "raider")
		sim:advance(life, sim.newReport(), true)
		local go = nil
		for i, c in sim.eventsById[id].choices do
			go = if c.go then i else go
		end
		sim:choose(life, go, nil)
		assert(life.battle, "no raid")
		local team = o2.team
		if type(team) == "number" then
			local list = {}
			for k = 1, team do
				list[k] = { class = ({ "tanker", "healer", "ranger", "assassin", "mage", "fighter" })[k] }
			end
			team = list
		end
		if team then
			life.battle.allies = {}
			for k, a in team do
				life.battle.allies[k] = { key = "ally:" .. k, name = a.name or ({ "Baek", "Hana", "Rho", "Seo", "Min", "Dal" })[k], rank = a.rank or rank, class = a.class, hp = 100, maxHp = 100, rel = a.rel }
			end
		end
		assert(D.enter(player, session), "never got in")
		local inst = D.of(player)
		if not inst.forest then
			R.clearSolids()
			R.solid(inst.layout.model)
			local floors = Fall.ground(inst)
			R.groundAt = function(p: any): number?
				return Fall.under(Fall.ground(inst), p) or Fall.under(floors, p)
			end
		else
			R.clearSolids()
			R.groundAt = function(p: any): number?
				return if inst.groundAt then inst.groundAt(p) else nil
			end
		end
		R.inst, R.life = inst, life
		R.player = player
		return inst
	end

	-- ── a Hunter who plays: runs, swings at the weapon's tempo, casts what is ready ──
	-- o: { seconds, hold = function(inst, room, now) -> "still" | goal | nil, onStep, sprint, keep (Health never under this share), boss (halls cleared at once) }
	function R.walk(inst: any, o3: any): any
		local player = rig.player
		local send = env.serverLog.onServer
		local SLOTS = { "Q", "E", "R", "G" }
		local class = rig.o.class
		local swingAt, castAt, pick, beat = 0, 0, 1, 0
		local dt = o3.dt or 0.1
		local spent = 0
		local lost = 0
		if o3.sprint ~= false then
			send(player, "sprint", { on = true })
		end
		R.me = R.me or {}
		while not inst.done and spent < (o3.seconds or 300) do
			local ch = player.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if not (hum and root) then
				break
			end
			if hum.Health < hum.MaxHealth * (o3.keep or 0.12) then
				hum.Health = hum.MaxHealth * (o3.keepTo or 0.6)
			end
			local at = root.CFrame.Position
			local room = inst.rooms[inst.at]
			local now = env.now()
			if o3.boss and room.kind ~= "boss" and room.state == "active" then
				for _, m in table.clone(room.monsters) do
					if D.hpOf(m) > 0 then
						m.hum.Health = 0
					end
				end
			end
			local speed = math.max(hum.WalkSpeed, 1)
			local held = if o3.hold then o3.hold(inst, room, now) else nil
			local foe, gap = nil, math.huge
			if room.state == "active" and not room.holdUntil then
				for _, m in room.monsters do
					if D.hpOf(m) > 0 and m.model.PrimaryPart and not m.watcher then
						local d = flat(m.model.PrimaryPart.CFrame.Position - at).Magnitude
						if d < gap then
							foe, gap = m, d
						end
					end
				end
			end
			local goal, fighting = nil, false
			if held == "still" then
				goal = nil
			elseif held then
				goal = held
			elseif foe then
				lost = 0
				local reach = (if class == "ranger" or class == "mage" then 20 else 5.5) + foe.def.size
				local fp = foe.model.PrimaryPart.CFrame.Position
				if gap > reach then
					goal = fp
				else
					fighting = true
					root.CFrame = CF.lookAt(at, V3.new(fp.X, at.Y, fp.Z))
					local aim = { fp.X, fp.Y, fp.Z }
					if now >= swingAt then
						if now >= castAt then
							send(player, "skill", { slot = SLOTS[pick], aim = aim })
							pick = pick % #SLOTS + 1
							castAt = now + 1.5
						end
						local family, haste = ch:GetAttribute("WeaponFamily"), ch:GetAttribute("AttackHaste") or 1
						beat = beat % 4 + 1
						local heavy = beat == 4
						send(player, if heavy then "heavy" else "attack", { aim = aim })
						swingAt = now + (if heavy then Feel.heavy(family, ch:GetAttribute("WeaponBase"), haste) else Feel.blow(family, ch:GetAttribute("Combo") or 1, haste)).wait + 0.06
					end
				end
			elseif room.state == "active" then
				goal = room.layout.center
			else
				local L = room.layout
				local near = L.near or L.center
				local inside = D.insideRoom(L, at)
				goal = if inside or flat(near - at).Magnitude < 8 then L.center else near
				lost = if inside then 0 else lost + dt
				if lost > 25 then
					lost = 0
					root.CFrame = CF.new(near.X, L.floorY + 3, near.Z)
					at = root.CFrame.Position
				end
				if inside and flat(L.center - at).Magnitude < 6 then
					goal = nil
				end
			end
			R.me.fighting, R.me.goal, R.me.at = fighting, goal, at
			R.me.moved = 0
			-- (a Hunter goes through doorways and round pillars, not through walls)
			if room.state ~= R.me.state or inst.at ~= R.me.room then
				R.me.state, R.me.room, R.me.way = room.state, inst.at, nil
				R.opened()
			end
			local turn = false -- (on its way to a corner of the way, not to where it is going)
			if goal and flat(goal - at).Magnitude > 3 then
				local to = flat(goal - at)
				local clear = R.ray(at - V3.new(0, 1, 0), V3.new(to.X, 0, to.Z)) == nil
				if clear then
					R.me.way = nil
				else
					local W = R.me.way
					if not W or now > W.till or flat(W.goal - goal).Magnitude > 7 then
						local list = R.path(at, goal, 1.6)
						W = { goal = goal, till = now + 1.5, list = list or {}, i = 2 }
						R.me.way = W
						if not list then
							R.me.noWay = (R.me.noWay or 0) + 1
						end
					end
					while W.list[W.i] and flat(W.list[W.i] - at).Magnitude < 2.5 do
						W.i += 1
					end
					turn = W.list[W.i] ~= nil
					goal = W.list[W.i] or goal
				end
			end
			if goal and R.blocked(at.X, at.Z, at.Y - 3, 0.6) then
				R.me.inWall = (R.me.inWall or 0) + dt
			end
			if goal then
				local d = flat(goal - at)
				if d.Magnitude > 0.5 then
					local step = math.min(d.Magnitude, speed * dt)
					local x, z = at.X + d.Unit.X * step, at.Z + d.Unit.Z * step
					local y = R.groundAt and R.groundAt(V3.new(x, at.Y + 4, z))
					local floor = room.layout.floorY or at.Y - 3
					if not y or (not turn and d.Magnitude < 3 and math.abs(y - floor) > 3.5) then
						y = floor
					end
					-- (up onto a ledge with a jump; what is higher than that stops it. It walked into the ledge's side, and
					-- those who came with it were left before a trail that went on inside the stone)
					local wall = R.blocked(x, z, at.Y - 3, 0.6)
					if wall and not R.blocked(at.X, at.Z, at.Y - 3, 0.6) then
						if wall.y1 - (at.Y - 3) < 7.6 then
							y = wall.y1
						else
							x, y, z, step = at.X, at.Y - 3, at.Z, 0
						end
					end
					root.CFrame = CF.lookAt(V3.new(x, y + 3, z), V3.new(x + d.X, y + 3, z + d.Z))
					R.me.moved = step
				end
			end
			R.tick(dt)
			spent += dt
			if o3.onStep then
				if o3.onStep(env.now(), dt, room) == "stop" then
					break
				end
			end
		end
		return spent
	end
	return R
end

return NpcRig
