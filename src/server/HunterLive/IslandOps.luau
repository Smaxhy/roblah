--[[
	WHAT AN ISLAND ARC IS TO PLAY (BitLeveling, server): one operation, from the first boat to the
	boss. The words, tasks and numbers are data (Games/BitLeveling/IslandArcs); where things stand
	is the island's own (SaltwindIsland / Jeju .spots); when it runs is IslandArcs'.

	  board    the camp fills; the first wave waits a few seconds after the first Hunter is ashore
	  landing  Saltwind: hold the square against three waves. Jeju: put out the fires
	  island   tasks all over the island, in any order, each with a place of its own that wakes when
	           a Hunter comes near and sleeps when everyone has gone. What gets done changes the
	           finale. Meanwhile patrols walk the roads, elite packs hunt, the camp is attacked, and
	           (Jeju) the mountain breathes ash. Enough tasks, or enough time, opens the way in
	  nest     Saltwind: clear the nest on the way down. Jeju: break the magma hearts on the stair
	  queen    the boss, at the end of it: her entrance, her own dances (EncounterScore.island), her
	           guard, a call for help in each of her four parts, and what IslandHard asks of the crew.
	           The tasks done are what she is short of; the ones lost make her stronger
	It is an S-rank operation, for a full crew (Hunter/Scaling.ISLAND; IslandHard has the rest of it).

	Task kinds: nest (guards, then burn the heart), many (use each of several things), hold (start
	it, then keep standing near it), people (clear a place, send them down), elites (packs that walk
	the roads), socket (carry a heartstone to a grandfather). Everything is done by the players'
	own prompts at the place; the server checks who, where and when.

	Points are the live events' own (Events.scoreOf); the ranking and the pay are theirs, and what
	only an island gives (its material, its named weapons, its title, its mantle, the chests) is
	added here, once for each arc on each record, whatever server it was played on.

		Ops.new(L, tools, R, run) -> ops
			ops.start() -> ev?      ops.arrived(player) -> line     ops.skip() -> what's next
			ops.timeUp()            ops.doctor() -> bool            ops.dropped(player)
			ops.stageName()         ops.clear()                     ops.use(player, thing) -> bool
			ops.goals               { { def, state = "open" | "busy" | "done", n, have, at } }
]]

local Drops = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Drops")) :: any
local Ops = {}

local V = Vector3.new

function Ops.new(L: any, tools: any, R: any, run: any): any
	local Kit, E = tools.Kit, tools.E
	local S, Npcs, Map = L.S, L.Npcs, L.Map
	local Data, def = R.data, run.def
	local W = Kit.data()
	local Monsters = Npcs.Monsters
	local Score = require(script.Parent:WaitForChild("EncounterScore"))
	local inside = require(script.Parent:WaitForChild("WorldBoss")).inside
	local Scaling = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Scaling")) :: any
	local HARD = Scaling.ISLAND
	local X: any = nil -- (IslandHard: packs, calls and what the lord asks)
	local I = require(script.Parent:WaitForChild(def.module)) :: any
	local P = Data.POINTS
	local rng = Random.new(math.floor(run.t0) % 100000 + 91)
	local ops: any = { goals = {}, things = {}, groups = {}, stage = 0, squads = {}, chests = {}, wards = {}, carry = {}, doctorIn = false, stageLog = {} }
	local ev: any = nil

	local function at(p: any, up: number?): Vector3
		return run.at(p[1], p[2], up, p.y)
	end
	local function lifeOfPlayer(p: any): any
		local s = S.sessions[p]
		return s and L.lifeOf(s) or nil
	end
	local function ashore(): { any }
		return R.players(run.arc)
	end
	ops.players = ashore
	local function near(pos: Vector3, r: number): { any }
		local out = {}
		for _, p in ashore() do
			local root = Kit.rootOf(p)
			if root and (root.Position - pos).Magnitude <= r then
				table.insert(out, p)
			end
		end
		return out
	end
	-- (how: it says what to do, so somebody in a fight hears it at once and not when it's over)
	local function say(text: string, tone: string?, how: boolean?)
		for _, p in ashore() do
			pcall(S.pushTo, p, { toast = text, toastLevel = tone, toastHow = how })
		end
	end
	-- (about the fight they are in: on the screen while it lasts)
	local function note(title: string, text: string, tone: string?, seconds: number?, who: { any }?)
		Kit.notice(L, who or near(ev.at, 280), { key = "island:fight", level = "fight", title = title, text = text, tone = tone or "info", ends = workspace:GetServerTimeNow() + (seconds or 5) })
	end
	local function points(p: any, n: number)
		if ev then
			E.scoreOf(ev, p).pts += n
		end
	end
	-- (away from the pier, and from anybody standing there)
	local function clearOf(pos: Vector3, r: number): boolean
		if Kit.flat(pos, run.entry) < 90 then
			return false
		end
		return #near(pos, r) == 0
	end

	-- ── monsters: always in a group with a place of its own ──
	-- g = { id, at, leash, list, kinds, rank?, round?, step? }
	local function alive(list: { any }): number
		local n = 0
		for _, m in list do
			n += if not Kit.gone(m.model) and m.hum.Health > 0 then 1 else 0
		end
		return n
	end
	local function group(id: string, pos: Vector3, leash: number): any
		local g = { id = id, at = pos, leash = leash, list = {} }
		ops.groups[id] = g
		return g
	end
	local function mayFight(g: any, m: any, kind: string, who: any): boolean
		if kind == "player" then
			local root = Kit.rootOf(who)
			if not root or Kit.flat(root.Position, run.entry) < 60 then
				return false -- (the pier is safe ground)
			end
			return Kit.flat(root.Position, g.at) < g.leash or Kit.flat(root.Position, m.home) < g.leash * 0.6
		end
		return kind == "responder"
	end
	local function spawnIn(g: any, kind: string?, pos: Vector3, rank: number?, o: any?): any?
		if #ev.monsters >= def.cap + 4 * #ashore() and not (o and o.must) then
			return nil
		end
		local k = if kind and Monsters.DEFS[kind] then kind else nil
		local r = math.clamp(rank or ev.rank, 1, 6)
		local ok, m = pcall(Npcs.spawnMonster, r, pos, ev.ownInc, k, k ~= nil)
		if not ok or not m then
			return nil
		end
		E.trackMonster(ev, m)
		tools.scaleTo(m, r)
		m.home = pos
		m.group = g
		if L.tuneMob then
			L.tuneMob(m, r)
		end
		m.def.aggro = math.max(m.def.aggro or 90, 80)
		m.hum.MaxHealth = math.floor(m.hum.MaxHealth * (g.hp or Scaling.islandCrew(#ashore()).pack))
		m.hum.Health = m.hum.MaxHealth
		m.def.dmg *= g.bite or Scaling.islandCrew(#ashore()).bite -- (hp, bite: a pack of a quiet day, IslandWild)
		if ops.acts then
			ops.acts.kin.arm(m) -- (a shell that shuts, a wick that burns down: LavaKinWays, on Kettlehorn)
		end
		X.guard(m)
		m.only = function(kind2, who)
			return mayFight(g, m, kind2, who)
		end
		m.onLethal = function(_, player, hum)
			return R.fell(player, hum)
		end
		table.insert(g.list, m)
		return m
	end
	-- an elite: bigger, much tougher, and it hits harder
	local function elite(g: any, kind: string, pos: Vector3): any?
		local m = spawnIn(g, kind, pos, math.min(6, ev.rank + 1), { must = true })
		if not m then
			return nil
		end
		m.elite = true
		m.hum.MaxHealth *= HARD.elite * 3.4 + 0.8 * math.max(0, #near(pos, 220) - 1)
		m.hum.Health = m.hum.MaxHealth
		m.def.dmg *= 1.25
		m.def.reach = (m.def.reach or 6) * 1.35
		pcall(function()
			m.model:ScaleTo(1.45)
			m.model:SetAttribute("Elite", true)
			m.hum.DisplayName = def.elites
		end)
		return m
	end
	ops.spawnIn, ops.elite = spawnIn, elite
	local function ring(g: any, kinds: { string }, n: number, r0: number, r1: number, ats: { Vector3 }?)
		local made, pack = 0, {}
		for k = 1, n * 3 do
			if made >= n then
				break
			end
			local pos
			if ats then
				local base = ats[(k - 1) % #ats + 1]
				pos = base + V(rng:NextNumber(-9, 9), 0, rng:NextNumber(-9, 9))
			else
				local a = k * 2.4 + rng:NextNumber() * 0.6
				local r = r0 + (r1 - r0) * rng:NextNumber()
				pos = g.at + V(math.cos(a) * r, 0, math.sin(a) * r)
			end
			local lx, lz = pos.X - run.origin.X, pos.Z - run.origin.Z
			local y = run.land.floor(lx, lz) + run.origin.Y
			-- (on the same ground as its place: not down a cliff from it)
			if ats == nil and math.abs(y - g.at.Y) > 13 then
				continue
			end
			pos = V(pos.X, y + 1, pos.Z)
			if clearOf(pos, 20) or k > n * 2 and clearOf(pos, 9) then
				local m = spawnIn(g, kinds[made % #kinds + 1], pos, g.rank)
				if m then
					made += 1
					table.insert(pack, m)
				end
			end
		end
		X.pack(g, pack)
		return made
	end
	local function drop(g: any)
		for _, m in g.list do
			if not Kit.gone(m.model) and m.hum.Health > 0 then
				local i = table.find(ev.monsters, m)
				if i then
					table.remove(ev.monsters, i)
				end
				Npcs.removeMonster(m)
			end
		end
		g.list = {}
	end
	-- THE GROUND HAS LEDGES, and a monster only walks: one that wants a Hunter and gets nowhere for
	-- two looks leaps up (or down) the step in its way; if that didn't do it, it is put on top of it
	local function climb(m: any, root: any)
		local now = os.clock()
		if m.raidBoss or m.lookAt and now - m.lookAt < 1.2 then
			return
		end
		local pos = root.Position
		local was = m.lookPos
		m.lookAt, m.lookPos = now, pos
		if not was or Kit.flat(pos, was) > 2 then
			m.held = 0
			return
		end
		local to, best = nil, 90
		for _, p in ashore() do
			local r = Kit.rootOf(p)
			local d = r and Kit.flat(r.Position, pos) or math.huge
			if d < best and d > 12 then
				to, best = r.Position, d
			end
		end
		if not to then
			m.held = 0
			return
		end
		m.held = (m.held or 0) + 1
		if m.held < 2 then
			return
		end
		local dir = V(to.X - pos.X, 0, to.Z - pos.Z).Unit
		local land = run.land
		local lx, lz = pos.X - run.origin.X, pos.Z - run.origin.Z
		for _, reach in { 10, 16 } do
			local x, z = lx + dir.X * reach, lz + dir.Z * reach
			if land.isLand(x, z) and land.roofed(x, z) == land.roofed(lx, lz) then
				local rise = land.floor(x, z) - land.floor(lx, lz)
				if math.abs(rise) > 2 and math.abs(rise) <= 18 then
					if m.held < 4 then
						local up = math.sqrt(2 * 196.2 * (math.max(0, rise) + 5))
						m.hum.Jump = true
						root.AssemblyLinearVelocity = dir * (reach / (up / 196.2 * 1.5)) + V(0, up, 0)
					else
						m.held = 0
						m.model:PivotTo(CFrame.new(run.origin + V(x, land.floor(x, z) + 4, z)) * m.model:GetPivot().Rotation)
					end
					return
				end
			end
		end
	end
	ops.climb = climb
	local function prune(g: any)
		for i = #g.list, 1, -1 do
			local m = g.list[i]
			if Kit.gone(m.model) or m.hum.Health <= 0 then
				table.remove(g.list, i)
				if m.elite then
					g.eliteDown = true
				end
			else
				-- (nothing is led away from its place for good)
				local root = m.model.PrimaryPart
				if root and (Kit.flat(root.Position, m.home) > g.leash + 70 or root.Position.Y < -60) then
					pcall(function()
						m.model:PivotTo(CFrame.new(m.home + V(0, 5, 0)))
					end)
				elseif root and ev then
					pcall(climb, m, root)
				end
			end
		end
	end

	-- ── things to use: a part with a prompt, checked by the server ──
	-- (what stands round it: a few blocks of the island's own stuff, gone when it goes)
	local DRESS: { [string]: { any } } = {
		-- { how many, how far out, how high its middle, size, lean in, colour, material }
		NestHeart = { { 6, 6, 4, { 2.6, 13, 3 }, 0.32, { 128, 84, 44 }, "SmoothPlastic" }, { 1, 0, 0.3, { 17, 2.4, 16 }, 0, { 110, 72, 40 }, "SmoothPlastic" }, { 3, 7.4, 1.6, { 5, 4.4, 5 }, 0.2, { 196, 142, 70 }, "SmoothPlastic" } },
		EggCluster = { { 1, 0, 0.3, { 15, 1.8, 14 }, 0, { 120, 80, 42 }, "SmoothPlastic" }, { 5, 5.2, 1.5, { 3.6, 4.6, 3.6 }, 0.16, { 214, 226, 160 }, "Glass" } },
		HouseFire = { { 5, 4, 2.4, { 1.4, 11, 1.4 }, 0.62, { 44, 36, 34 }, "Wood" }, { 1, 0, 0.3, { 12, 1.4, 11 }, 0, { 38, 34, 34 }, "Slate" } },
		Heartstone = { { 4, 3.6, 0.7, { 3, 2.8, 2.4 }, 0.3, { 64, 66, 74 }, "Basalt" } },
		MagmaHeart = { { 5, 5.6, 4, { 3, 13, 3.4 }, 0.36, { 50, 50, 58 }, "Basalt" }, { 1, 0, 0.3, { 16, 2.4, 15 }, 0, { 58, 54, 58 }, "Slate" } },
		FrontRunner = { { 1, 0, 0.5, { 9, 1.2, 9 }, 0, { 70, 78, 90 }, "Metal" }, { 4, 4.4, 4, { 0.7, 9, 0.7 }, 0.08, { 58, 64, 74 }, "Metal" } },
		ArcSwitch = { { 1, 0, 0.7, { 7, 1.8, 6 }, 0, { 70, 78, 90 }, "Metal" }, { 2, 3, 4.6, { 0.7, 9, 0.7 }, 0, { 58, 64, 74 }, "Metal" } },
	}
	local function dress(p: any, at: Vector3, ground: number)
		for i, d in DRESS[p.Name] or {} do
			for k = 1, d[1] do
				local a = k / d[1] * math.pi * 2 + i * 0.5
				local x, z = at.X + math.sin(a) * d[2], at.Z + math.cos(a) * d[2]
				local q = Instance.new("Part")
				q.Name = "Dress"
				q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery = true, false, false, false
				q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				q.Size = V(d[4][1], d[4][2] * (1 + (k % 3 - 1) * 0.12), d[4][3])
				q.CFrame = CFrame.new(x, ground + d[3], z) * CFrame.Angles(0, a, 0) * CFrame.Angles(-d[5], 0, 0)
				q.Color = Color3.fromRGB(d[6][1], d[6][2], d[6][3]):Lerp(Color3.new(0, 0, 0), (k % 2) * 0.1)
				q.Material = Enum.Material[d[7]]
				q.Parent = p
			end
		end
	end
	-- (a thing rests on the ground it is put down on, whatever its shape)
	local function rest(at: Vector3, size: Vector3, turn: CFrame, ball: boolean): (Vector3, number)
		local ground = run.land.floor(at.X - run.origin.X, at.Z - run.origin.Z) + run.origin.Y
		local half = if ball then math.min(size.X, size.Y, size.Z) / 2 else (math.abs(turn.RightVector.Y) * size.X + math.abs(turn.UpVector.Y) * size.Y + math.abs(turn.LookVector.Y) * size.Z) / 2
		if at.Y - half > ground - 0.3 and at.Y - ground < 14 then
			at = V(at.X, ground - 0.3 + half, at.Z)
		end
		return at, ground
	end
	-- a stage never eats the finale's time, however late the first crew came ashore: the boss is awake
	-- at least four minutes before the boats have to leave (and they wait `grace` more for a fight)
	local function longest(st: any): number
		if run.forced or not st.max then
			return st.max or math.huge
		end
		local begun = R.now() - (os.clock() - ev.stageAt)
		local left = run.t0 + R.clock.open - 240 - begun
		return math.min(st.max, math.max(90, if st.id == "landing" then left / 2 else left))
	end
	local function thing(o: any): any
		local p = Instance.new("Part")
		p.Name = o.name or "ArcThing"
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Shape = o.shape or Enum.PartType.Block
		p.Size = o.size or V(3, 3, 3)
		local stand, ground = o.at, nil
		if (o.clear or 0) < 1 and not o.float then
			stand, ground = rest(o.at, p.Size, o.turn or CFrame.identity, p.Shape == Enum.PartType.Ball)
		end
		p.CFrame = CFrame.new(stand) * (o.turn or CFrame.identity)
		p.Color = o.color or Color3.fromRGB(255, 206, 110)
		p.Material = o.mat or Enum.Material.Neon
		p.Transparency = o.clear or 0
		p.Parent = run.root
		if ground then
			dress(p, stand, ground)
		end
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText, pp.ObjectText = o.verb, o.object
		pp.HoldDuration = o.hold or 1
		pp.MaxActivationDistance = o.reach or 12
		pp.RequiresLineOfSight = false
		pp.Enabled = o.enabled ~= false
		pp.Parent = p
		if o.light then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = p.Color, o.light, 1.5, p
		end
		local t = { part = p, prompt = pp, at = o.at, reach = (o.reach or 12) + 5, on = o.on, goal = o.goal, keep = o.keep, used = false }
		table.insert(ops.things, t)
		pcall(function()
			pp.Triggered:Connect(function(who)
				ops.use(who, t)
			end)
		end)
		return t
	end
	local function spend(t: any)
		t.used = true
		pcall(function()
			t.part:Destroy()
		end)
	end
	-- a player used something: near it, on their feet, while the operation runs
	function ops.use(player: any, t: any): boolean
		if t.used or not ev or (ev.state ~= "running" and not t.keep) or t.prompt.Enabled == false then
			return false
		end
		local root = Kit.rootOf(player)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 or (root.Position - t.at).Magnitude > t.reach + 4 or R.on(root.Position) ~= run.arc then
			return false
		end
		if L.arena and L.arena.of(player) then
			return false
		end
		return t.on(player, t) == true
	end

	-- ── the tasks ──
	local function doneCount(): number
		local n = 0
		for _, g in ops.goals do
			if g.state == "done" then
				n += 1
			end
		end
		return n
	end
	ops.doneCount = doneCount
	local function finishGoal(g: any)
		if g.state == "done" or g.state == "lost" then
			return
		end
		g.state = "done"
		for _, p in near(g.at, 170) do
			points(p, P.goal)
		end
		if g.def.doctor then
			ops.doctorIn = true
		end
		if g.def.squad then
			ops.helpers = (ops.helpers or 0) + 1
		end
		if g.def.opens then
			ops.unseal(g.def.opens)
		end
		ops.acts.done(g)
		say(string.format("DONE: %s. %s", g.def.name, g.def.effect), "good")
		E.announce(string.format("%s: %s is done (%d of %d).", def.name, g.def.name, doneCount(), def.need), "good", false)
		if g.ward then
			g.ward.lit = true
		end
	end
	local function partOf(g: any, player: any, n: number?)
		g.have += 1
		points(player, n or P.part)
		if g.have >= g.n then
			finishGoal(g)
			return true
		end
		return false
	end
	local BUILD: { [string]: (any) -> () } = {}
	-- NEST: an elite and its brood; when they are down the heart can be burned
	BUILD.nest = function(g)
		g.n, g.have = 1, 0
		g.guards = 8
		g.heart = thing({
			name = "NestHeart", at = g.at + V(0, 5, 0), size = V(8, 11, 8), shape = Enum.PartType.Ball, color = Color3.fromRGB(255, 176, 70), mat = Enum.Material.Glass, clear = 0.1, light = 34,
			verb = "Burn the heart", object = g.def.name, hold = 2.2, reach = 15, enabled = false, goal = g,
			on = function(player, t)
				if alive(g.group.list) > 0 then
					pcall(S.pushTo, player, { toast = "Its guards are still standing." })
					return false
				end
				spend(t)
				partOf(g, player, P.part)
				return true
			end,
		})
	end
	-- MANY: each of several things, used once; each wakes a few
	BUILD.many = function(g)
		g.n, g.have = #g.spots, 0
		g.guards = 7
		g.marks = {}
		for _, s in g.spots do
			local pos = at(s, 3)
			g.marks[pos] = true
			thing({
				name = "EggCluster", at = pos, size = V(8, 8, 8), shape = Enum.PartType.Ball, color = Color3.fromRGB(226, 236, 170), mat = Enum.Material.Glass, clear = 0.08,
				verb = g.def.verb, object = g.def.object, hold = g.def.hold, reach = 13, goal = g,
				on = function(player, t)
					g.marks[pos] = nil
					spend(t)
					ring(g.group, g.def.swarm or def.swarm, g.def.wake, 12, 30, { pos })
					if not partOf(g, player, P.part) then
						pcall(S.pushTo, player, { toast = string.format("Burning (%d of %d). They felt that.", g.have, g.n) })
					end
					return true
				end,
			})
		end
	end
	-- HOLD: start it, then somebody has to stay near it while they come
	BUILD.hold = function(g)
		g.n, g.have = g.def.seconds, 0
		g.guards = 6
		g.start = thing({
			name = "ArcSwitch", at = g.at + V(0, 3, 0), size = V(3.4, 4, 3.4), color = Color3.fromRGB(150, 224, 255), clear = 0.15, light = 22,
			verb = g.def.verb, object = g.def.object, hold = g.def.hold, reach = 14, goal = g,
			on = function(player, t)
				if g.state == "busy" then
					return false
				end
				g.state, g.nextWave, g.lastNear = "busy", os.clock() + 3, os.clock()
				t.prompt.Enabled = false
				points(player, P.part)
				say(string.format("%s: started. Stay close to it for %d seconds.", g.def.name, g.n))
				return true
			end,
		})
	end
	-- PEOPLE: a few at each place; clear it, then send them down
	BUILD.people = function(g)
		g.n, g.have = #g.spots, 0
		g.marks = {}
		g.sites = {}
		for i, s in g.spots do
			local pos = at(s, 2.4)
			g.marks[pos] = true
			local site = { at = pos, group = group("people" .. i, pos, 90), n = 3 }
			table.insert(g.sites, site)
			site.thing = thing({
				name = "Survivors", at = pos, size = V(4, 5, 4), clear = 1, verb = g.def.verb, object = "Survivors", hold = g.def.hold, reach = 13, goal = g,
				on = function(player, t)
					if alive(site.group.list) > 0 then
						pcall(S.pushTo, player, { toast = "Not yet: it isn't safe here." })
						return false
					end
					g.marks[pos] = nil
					spend(t)
					site.gone = true
					for _, r in site.folk or {} do
						pcall(function()
							r.hum:MoveTo(run.camp)
						end)
					end
					task.delay(7, function()
						for _, r in site.folk or {} do
							pcall(Npcs.removeResponder, r)
						end
						site.folk = nil
					end)
					local c = E.scoreOf(ev, player)
					c.escort += site.n
					if not partOf(g, player, P.person * site.n) then
						pcall(S.pushTo, player, { toast = string.format("They're on their way to the boats (%d of %d places).", g.have, g.n) })
					end
					return true
				end,
			})
		end
	end
	-- ELITES: packs that walk the roads. Seen on the map while they live
	BUILD.elites = function(g)
		g.n, g.have = g.def.need, 0
		g.packs = {}
		for i, s in g.spots do
			table.insert(g.packs, { at = at(s, 1), group = group("pack" .. i, at(s, 1), 120), down = false })
		end
	end
	-- SOCKET: a grandfather, and the heartstone he wants (any of the five will do)
	BUILD.socket = function(g)
		g.n, g.have = 1, 0
		g.ward = { at = g.at, r = def.ash.shelter, lit = false, goal = g }
		table.insert(ops.wards, g.ward)
		g.socket = thing({
			name = "StoneSocket", float = true, at = g.at + V(0, 5.2, 0) + (run.camp - g.at).Unit * V(1, 0, 1) * 10, size = V(4, 4, 4), shape = Enum.PartType.Ball, color = Color3.fromRGB(96, 92, 90), mat = Enum.Material.Slate,
			verb = "Set the heartstone", object = g.def.name, hold = 1.6, reach = 16, goal = g,
			on = function(player, t)
				if not ops.carry[player] then
					pcall(S.pushTo, player, { toast = "He needs a heartstone. The map shows where they lie." })
					return false
				end
				ops.setDown(player, true)
				t.used = true
				t.prompt.Enabled = false
				pcall(function()
					t.part.Color, t.part.Material = Color3.fromRGB(255, 176, 88), Enum.Material.Neon
					local l = Instance.new("PointLight")
					l.Color, l.Range, l.Brightness, l.Parent = Color3.fromRGB(255, 190, 110), def.ash.shelter, 1.6, t.part
				end)
				ops.wake(g)
				points(player, P.stone)
				partOf(g, player, P.part)
				return true
			end,
		})
	end
	-- (his eyes open, and a ring of light on the ground shows how far his shelter reaches)
	function ops.wake(g: any)
		pcall(function()
			local model = run.root:FindFirstChild("Grandfather" .. g.def.spot[2])
			for _, p in model:GetChildren() do
				if p.Name == "Eye" then
					p.Color, p.Material = Color3.fromRGB(255, 196, 104), Enum.Material.Neon
				end
			end
		end)
		local circle = Instance.new("Part")
		circle.Name = "ShelterRing"
		circle.Shape = Enum.PartType.Cylinder
		circle.Anchored, circle.CanCollide, circle.CanTouch, circle.CanQuery = true, false, false, false
		circle.Size = V(0.4, def.ash.shelter * 2, def.ash.shelter * 2)
		circle.CFrame = CFrame.new(g.at + V(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		circle.Color, circle.Material, circle.Transparency = Color3.fromRGB(255, 196, 110), Enum.Material.ForceField, 0.35
		circle.Parent = run.root
	end

	-- ── the heartstones: carried on the shoulder; dropped if you fall ──
	local function stoneAt(pos: Vector3, name: string, guarded: any?)
		local s: any = { at = pos, name = name, group = guarded }
		s.thing = thing({
			name = "Heartstone", at = pos + V(0, 3, 0), size = V(4.4, 4.4, 4.4), color = Color3.fromRGB(255, 150, 70), light = 26, turn = CFrame.Angles(0.6, 0.4, 0.3),
			verb = "Lift the heartstone", object = name, hold = 1.2, reach = 13,
			on = function(player, t)
				if ops.carry[player] then
					pcall(S.pushTo, player, { toast = "One is all anybody can carry." })
					return false
				end
				if s.group and alive(s.group.list) > 0 then
					pcall(S.pushTo, player, { toast = "Its keeper is still standing." })
					return false
				end
				spend(t)
				local i = table.find(ops.stones, s)
				if i then
					table.remove(ops.stones, i)
				end
				ops.carry[player] = { name = name }
				local ch = player.Character
				pcall(function()
					local host = ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
					local p = Instance.new("Part")
					p.Name = "CarriedHeartstone"
					p.Size = V(1.8, 1.8, 1.8)
					p.Color, p.Material = Color3.fromRGB(255, 150, 70), Enum.Material.Neon
					p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
					p.CFrame = host.CFrame * CFrame.new(0, 1.1, 1.3) * CFrame.Angles(0.6, 0.4, 0.3)
					local w = Instance.new("WeldConstraint")
					w.Part0, w.Part1, w.Parent = host, p, p
					p.Parent = ch
					ops.carry[player].part = p
					ch:SetAttribute("Carrying", "heartstone")
				end)
				points(player, P.stone)
				pcall(S.pushTo, player, { toast = "You have a heartstone. Carry it to a sleeping grandfather." })
				return true
			end,
		})
		table.insert(ops.stones, s)
		return s
	end
	ops.stones = {}
	-- (the story has brought one of them somewhere else: IslandActs)
	function ops.stoneMoved(name: string, pos: Vector3): boolean
		for i, s in ops.stones do
			if string.find(s.name, name, 1, true) then
				spend(s.thing)
				table.remove(ops.stones, i)
				stoneAt(pos, s.name)
				return true
			end
		end
		return false
	end
	function ops.setDown(player: any, used: boolean?)
		local c = ops.carry[player]
		if not c then
			return
		end
		ops.carry[player] = nil
		pcall(function()
			if c.part then
				c.part:Destroy()
			end
			if player.Character then
				player.Character:SetAttribute("Carrying", nil)
			end
		end)
		if not used and ev and ev.state == "running" then
			local pos = c.last or run.camp
			stoneAt(pos, "A dropped heartstone")
		end
	end
	function ops.dropped(player: any)
		local root = Kit.rootOf(player)
		if ops.carry[player] and root then
			ops.carry[player].last = root.Position - V(0, 3, 0)
		end
		ops.setDown(player)
	end

	-- ── the seals that keep the finale shut ──
	local seals: { [string]: { any } } = {}
	function ops.unseal(name: string?)
		for n, list in seals do
			if name == nil or n == name then
				for _, p in list do
					pcall(function()
						if p.Name == "SealShard" then
							-- (it breaks: the pieces jump out of the way, fall through the ground and are gone)
							p.Anchored = false
							p.AssemblyLinearVelocity = V(rng:NextNumber(-30, 30), rng:NextNumber(20, 60), rng:NextNumber(-30, 30))
							p.AssemblyAngularVelocity = V(rng:NextNumber(-5, 5), rng:NextNumber(-5, 5), rng:NextNumber(-5, 5))
							task.delay(2.6, function()
								p:Destroy()
							end)
						else
							p:Destroy()
						end
					end)
				end
				seals[n] = {}
			end
		end
	end
	local function seal(only: string?)
		for _, s in I.seals or {} do
			if only and s.name ~= only then
				continue
			end
			local p = Instance.new("Part")
			p.Name = s.name
			p.Anchored, p.CanTouch = true, false
			p.Size = s.size
			p.CFrame = CFrame.new(run.origin + V(s.at[1], s.at[2] + s.size.Y * 0.4, s.at[3])) * CFrame.Angles(0, s.turn or 0, 0)
			local look = def.seal
			p.Color = Color3.fromRGB(look.color[1], look.color[2], look.color[3])
			p.Material = Enum.Material[look.mat]
			p.Transparency = look.clear
			p.Parent = run.root
			seals[s.name] = seals[s.name] or {}
			table.insert(seals[s.name], p)
			-- (what makes it a barrier of glass, or of basalt, and not a pane: shards driven in all along it)
			if s.size.Y > 12 then
				local long = math.max(s.size.X, s.size.Z)
				local across = s.size.X >= s.size.Z
				local n = math.clamp(math.floor(long / 6.5), 4, 14)
				for k = 0, n - 1 do
					local h = s.size.Y * rng:NextNumber(0.55, 1.02)
					local w = long / n * rng:NextNumber(1, 1.5)
					local off = (k + 0.5) / n * long - long / 2
					local out = (k % 2 * 2 - 1) * rng:NextNumber(1, 2.6)
					local q = Instance.new("Part")
					q.Name = "SealShard"
					q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
					q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
					q.Size = V(w, h, rng:NextNumber(3, 5))
					q.CFrame = p.CFrame * CFrame.new(if across then off else out, h / 2 - s.size.Y * 0.5 - 1.5, if across then out else off) * CFrame.Angles(0, if across then 0 else math.pi / 2, 0) * CFrame.Angles(rng:NextNumber(-0.14, 0.14), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.22, 0.22))
					local one, two = Color3.fromRGB(table.unpack(look.shard[1])), Color3.fromRGB(table.unpack(look.shard[2]))
					if look.shard[3] then
						q.Color, q.Material = one:Lerp(two, rng:NextNumber()), Enum.Material[look.shard[3]]
					else
						q.Color, q.Material, q.Reflectance = one:Lerp(two, rng:NextNumber(0.1, 0.8)), if k % 3 == 0 then Enum.Material.Glass else Enum.Material.SmoothPlastic, 0.12
					end
					q.Parent = run.root
					table.insert(seals[s.name], q)
				end
			end
		end
	end

	-- ── the camp: it is attacked, and it can be overrun and taken back ──
	local camp: any = { hp = 100, lost = false, next = nil, n = 0 }
	ops.camp = camp
	local function campAttack(now: number)
		camp.n += 1
		local g = ops.groups.camp
		local spots = {}
		for _, s in I.spots.campSpawns do
			table.insert(spots, at(s, 1))
		end
		local n = math.min(18, 6 + camp.n + #ashore())
		ring(g, def.swarm, n, 0, 0, spots)
		say("THE CAMP IS UNDER ATTACK. Anybody near: hold the square.", "danger")
	end

	-- ── NPC Hunter teams ──
	local solid = OverlapParams.new()
	solid.RespectCanCollide = true
	-- (each on the ground where they are to stand, and not inside a tent or a rock: the next place round it then)
	local function stand(pos: Vector3, i: number): Vector3
		local o = run.origin
		local y0 = pos.Y
		for try = 0, 5 do
			local a = i * 2.1 + try * 1.1
			local p = pos + V((i - 2) * 6, 0, (i % 2) * 5) + (if try == 0 then V(0, 0, 0) else V(math.cos(a), 0, math.sin(a)) * (4 + try * 1.6))
			local y = run.land.floor(p.X - o.X, p.Z - o.Z) + o.Y
			if math.abs(y - y0) < 9 then
				local at = V(p.X, y, p.Z)
				local ok, free = pcall(function()
					return #workspace:GetPartBoundsInBox(CFrame.new(at + V(0, 4, 0)), V(4, 4.5, 4), solid) == 0
				end)
				if not ok or free then
					return at
				end
			end
		end
		return pos
	end
	local function squad(name: string, pos: Vector3, n: number?): any
		local sq = { name = name, members = {}, at = pos }
		if Npcs.hunters and Npcs.hunters.squad then
			local ok, list = pcall(Npcs.hunters.squad, math.clamp(ev.rank, 1, 6), n or 3, pos + V(0, 3, 0), { tag = name, name = name })
			if ok and type(list) == "table" then
				sq.members = list
				for i, r in list do
					r.follow = stand(pos, i)
				end
			end
		end
		table.insert(ops.squads, sq)
		return sq
	end
	local function send(sq: any, pos: Vector3)
		sq.at = pos
		for i, r in sq.members do
			r.follow = stand(pos, i)
		end
	end
	local function dismiss(sq: any)
		for _, r in sq.members do
			pcall(Npcs.removeResponder, r)
		end
		sq.members = {}
	end

	X = require(script.Parent:WaitForChild("IslandHard")).install({ L = L, R = R, run = run, ops = ops, def = def, rng = rng, Kit = Kit, Scaling = Scaling, near = near, ashore = ashore, alive = alive, say = say, note = note, ring = ring, drop = drop })
	ops.hard = X
	-- (the story it is played as: four acts, the people in it, the films)
	local A: any = require(script.Parent:WaitForChild("IslandActs")).install({ L = L, R = R, run = run, ops = ops, def = def, rng = rng, Kit = Kit, E = E, tools = tools, near = near, ashore = ashore, alive = alive, thing = thing, group = group, ring = ring, drop = drop, points = points, lifeOf = lifeOfPlayer })
	ops.acts = A

	-- ── hidden chests ──
	local function chests()
		local Props = require(script.Parent:WaitForChild("IslandProps"))
		local B = run.B
		B.group("Chests")
		-- (a quiet day's are filled again each day, not each time the island goes up)
		local stamp = if run.quiet then math.floor(run.t0 / 86400) else run.t0
		for i, s in I.spots.chests do
			local y = s.y or run.land.floor(s[1], s[2])
			Props.chest(B, V(s[1], y, s[2]), i * 1.3)
			local pos = at(s, 2)
			local c = { at = pos, got = {} }
			table.insert(ops.chests, c)
			c.thing = thing({
				name = "HiddenChest", keep = true, at = pos, size = V(5.6, 4, 3.8), clear = 1, verb = "Open", object = "Old chest", hold = 1, reach = 10,
				on = function(player)
					local life = lifeOfPlayer(player)
					if not life then
						return false
					end
					local key = "isleChest_" .. run.arc .. i
					if c.got[player.UserId] or life.flags[key] == stamp then
						pcall(S.pushTo, player, { toast = "You've emptied this one." })
						return false
					end
					c.got[player.UserId] = true
					life.flags[key] = stamp
					local own = math.clamp(math.max(1, E.rankOfPlayer(player)), 1, 6)
					-- (the material: in the day's first one here. The crystals: in full until this
					-- island's day is paid, then a share: Hunter/Drops ISLAND)
					local first = ops.full(player, "chest", true)
					local n = math.max(1, math.floor(Data.LOOT.chestCrystals[own] * (if first or ops.full(player, "won") then 1 else Data.LOOT.again) + 0.5))
					local had = S.opened.have(life)
					if first then
						ops.material(life, Data.LOOT.chest)
					end
					L.Forge.gain(life, n, own, 0)
					points(player, P.chest)
					Kit.grant(L, player, { log = string.format("You found a chest hidden on %s.", def.name) }, nil, nil, { title = "OLD CHEST", rank = own }, had)
					return true
				end,
			})
		end
	end

	-- ── the ash (Jeju): a warning, then it falls on all the open ground ──
	local ash: any = { next = nil, state = "clear" }
	ops.ash = ash
	local function sheltered(p: any, pos: Vector3): boolean
		if Kit.flat(pos, run.camp) < 96 or Kit.flat(pos, run.entry) < 90 then
			return true
		end
		local lx, lz = pos.X - run.origin.X, pos.Z - run.origin.Z
		local roof = run.land.ceiling(lx, lz)
		if roof and pos.Y - run.origin.Y < roof then
			return true
		end
		for _, w in ops.wards do
			if w.lit and (Kit.flat(pos, w.at) < w.r or w.finale and Kit.flat(pos, w.finale) < w.fr) then
				return true
			end
		end
		return false
	end
	ops.sheltered = sheltered
	local function stepAsh(now: number, dt: number)
		local cfg = def.ash
		if not cfg or ops.stage < 2 then
			return
		end
		ash.next = ash.next or now + cfg.first
		local warn = cfg.warn * (ops.effect("warn", 1) or 1)
		if ash.state == "clear" and now >= ash.next then
			ash.state, ash.untilT = "warn", now + warn
			for _, p in ashore() do
				tools.tell(p, { islandAsh = { state = "warn", left = warn } })
			end
			say(string.format("ASHFALL in %d seconds. Get under a roof, into a cave, or to a waking grandfather.", math.floor(warn)), "danger", true)
		elseif ash.state == "warn" and now >= ash.untilT then
			ash.state, ash.untilT = "fall", now + cfg.seconds
			R.light(run.arc, "ash")
			for _, p in ashore() do
				tools.tell(p, { islandAsh = { state = "fall", left = cfg.seconds } })
			end
		elseif ash.state == "fall" then
			if now >= ash.untilT then
				ash.state, ash.next = "clear", now + cfg.every
				R.light(run.arc, if ops.stage < 4 then (A.sky or nil) else "finale")
				for _, p in ashore() do
					tools.tell(p, { islandAsh = { state = "clear" } })
				end
			else
				for _, p in ashore() do
					local root = Kit.rootOf(p)
					local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					local w = L.walking[p]
					if root and hum and hum.Health > 0 and not sheltered(p, root.Position) and not (w and (w.invulnUntil or 0) > os.clock()) then
						local cut = hum.MaxHealth * cfg.share * dt
						if hum.Health - cut <= 1 then
							R.fell(p, hum)
						else
							hum.Health -= cut
						end
					end
				end
			end
		end
	end

	-- what the finished tasks add up to: hp, dmg, adds, guards...
	function ops.effect(key: string, base: any): any
		local v = base
		for _, g in ops.goals do
			if g.state == "done" and g.def[key] ~= nil then
				if key == "hp" or key == "dmg" then
					v -= g.def[key]
				elseif key == "adds" or key == "warn" then
					v *= g.def[key]
				else
					v = g.def[key]
				end
			end
		end
		-- (and what the crew's choices did to her: IslandActs)
		return if key == "hp" then v - (A.bonus.hp or 0) else v
	end
	function ops.doctor(): boolean
		return ops.doctorIn and not camp.lost
	end

	-- ── the stages, in order ──
	local begin
	local function setObjective()
		local st = def.stages[ops.stage]
		if not st then
			return
		end
		local s = st.objective
		local d = ev.data
		s = string.gsub(s, "{n}", tostring(d.n or 0))
		s = string.gsub(s, "{need}", tostring(def.need))
		s = string.gsub(s, "{done}", tostring(if st.id == "island" then math.min(def.need, doneCount()) else d.done or 0))
		s = string.gsub(s, "{left}", tostring(d.left or 0))
		ev.objective = s
		ev.sub = string.format("Part %d of %d: %s", ops.stage, #def.stages, st.name)
	end
	-- the way to the front: from the third stage on, a runner in the camp takes whoever asks (late, or
	-- just fallen) to where the fighting is. Only by the Hunter's own press, once a minute
	local function openFront(id: string)
		local to = I.spots.front and I.spots.front[id]
		if not to then
			return
		end
		ops.front = at(to, 3)
		if ops.runner then
			ops.runner.prompt.Enabled = true
			return
		end
		ops.rode = {}
		ops.runner = thing({
			name = "FrontRunner", at = run.camp + V(I.spots.runner[1], 3, I.spots.runner[2]), size = V(4, 5, 4), color = Color3.fromRGB(129, 233, 225), light = 24,
			verb = "Go to the front", object = "Relief runner", hold = 1.5, reach = 12,
			on = function(player, _t)
				local last = ops.rode[player.UserId]
				if last and os.clock() - last < 60 then
					pcall(S.pushTo, player, { toast = string.format("The runner is back in %d s.", math.ceil(60 - (os.clock() - last))) })
					return false
				end
				local busy = L.busy and L.busy(player)
				if busy then
					pcall(S.pushTo, player, { toast = busy })
					return false
				end
				ops.rode[player.UserId] = os.clock()
				return R.lead(player, ops.front, ev.at)
			end,
		})
	end
	local function advance()
		for _, p in near(ev.at, 320) do
			points(p, P.stage)
		end
		if ops.stage < #def.stages then
			begin(ops.stage + 1)
		end
	end
	begin = function(n: number)
		ops.stage = n
		local st = def.stages[n]
		ev.stage = n
		ev.stageAt = os.clock()
		table.insert(ops.stageLog, st.id)
		local now = os.clock()
		A.begin(st.id)
		if st.id == "landing" then
			ev.at = run.camp
			ev.data = { n = st.waves or st.fires, done = 0, wave = 0 }
			if st.fires then
				ops.fires = {}
				local houses = table.clone(I.spots.fires)
				for _, s in A.blaze() or {} do
					table.insert(houses, s)
				end
				ev.data.n = #houses
				for k, s in houses do
					local pos = at(s, 3)
					ops.fires[k] = thing({
						name = "HouseFire", at = pos, size = V(5, 4, 5), color = Color3.fromRGB(255, 130, 50), clear = 0.2, light = 40,
						verb = "Smother the fire", object = "Burning house", hold = 2.4, reach = 15,
						on = function(player, t)
							spend(t)
							ops.fires[k] = nil
							ev.data.done += 1
							points(player, P.part)
							setObjective()
							return true
						end,
					})
					pcall(function()
						local f = Instance.new("Fire")
						f.Size, f.Heat, f.Parent = 16, 12, ops.fires[k].part
					end)
				end
			end
		elseif st.id == "island" then
			ev.at = run.camp
			ev.data = { n = def.need }
			camp.next = now + 210
			if run.def.news.island then
				E.announce(run.def.news.island, "good", false)
			end
			say("The operation is open: any task, any order. The markers show the way.", "good")
		elseif st.id == "nest" then
			ops.unseal(nil)
			openFront("nest")
			E.announce(def.news.nest, "danger", false)
			if st.hearts then
				ev.data = { n = st.hearts, done = 0, left = st.hearts }
				ops.hearts = {}
				for k, s in I.spots.hearts do
					local pos = at(s, 5)
					local g = group("heart" .. k, at(s, 1), 90)
					ops.hearts[k] = { at = pos, group = g }
					ops.hearts[k].thing = thing({
						name = "MagmaHeart", at = pos, size = V(8, 10, 8), shape = Enum.PartType.Ball, color = Color3.fromRGB(255, 96, 40), mat = Enum.Material.CrackedLava, light = 40,
						verb = "Break the heart", object = "Magma heart", hold = 2.4, reach = 15,
						on = function(player, t)
							if alive(g.list) > 0 or not g.woke then
								pcall(S.pushTo, player, { toast = "Clear the stair around it first." })
								return false
							end
							spend(t)
							ops.hearts[k].broken = true
							ev.data.done += 1
							ev.data.left = st.hearts - ev.data.done
							points(player, P.goal)
							setObjective()
							return true
						end,
					})
				end
				ev.at = ops.hearts[1].at
			else
				local total = st.total + 4 * math.max(0, #ashore() - 1)
				ev.data = { n = total, left = total, toSpawn = total }
				local s = I.spots
				ops.nestPath = { at(s.gate, 1), at(s.nursery, 1), at(s.comb, 1) }
				ops.nestStep = 1
				ev.at = ops.nestPath[1]
				group("nest", ops.nestPath[1], 130)
			end
			-- (a way in for whoever comes late: the squads hold the door)
			for _, sq in ops.squads do
				if sq.free then
					send(sq, if I.spots.gate then at(I.spots.gate, 1) else ev.at)
				end
			end
		elseif st.id == "queen" then
			ops.unseal(nil)
			ops.finale(now)
			openFront("queen")
		end
		if ev.state == "running" then
			setObjective()
			for _, p in ashore() do
				pcall(S.pushTo, p, { toast = string.format("%s  •  %s: %s", string.upper(def.name), st.name, ev.objective) })
			end
		end
	end

	-- ── the boss ──
	local fight: any = nil
	local serial = 9200000
	local function pack3(p: Vector3): { number }
		return { p.X, p.Y, p.Z }
	end
	-- one of an island's great ones, as strong as the crew that meets it needs it. B: what it is (def.boss, or the one
	-- in the middle of an arc: def.beat). from, hall: where it stands, and the middle of its ground. g: its group
	function ops.lord(B: any, from: Vector3, hall: Vector3, g: any, o: any): (any, number)
		local people = if ops.crew then #ops.crew() else #ashore()
		local helpers = o.helpers or 0
		local met = people + helpers
		local C = Scaling.islandCrew(met) -- (as hard as those who are there can take, not as a full crew could)
		-- (as strong as the strongest here needs, not only the middle of the crowd)
		local top = 1
		for _, p in if ops.crew then ops.crew() else ashore() do
			top = math.max(top, E.rankOfPlayer(p))
		end
		local rank = math.clamp(math.max(ev.rank, top), 1, 6)
		local q = Kit.boss(L, E, ev, B.kind, from, {
			rank = rank, incident = ev.ownInc, hp = B.hp * (1 + B.perHunter * math.max(0, people - 1)) * ops.effect("hp", 1), dmg = B.dmg * ops.effect("dmg", 1) * C.dmg * (1 + HARD.toll[2] * X.lost), scale = B.scale or 1,
			name = B.name, title = o.title or "ISLAND BOSS · bring a team",
			take = function(mm: any, life: any): number
				return (if ops.wild then 1 else Scaling.islandTake(#near(hall, 220) + helpers, met)) * (if o.take then o.take(mm, life) else 1)
			end,
		})
		if not q then
			return nil, rank
		end
		tools.scaleTo(q, rank)
		if L.tuneMob then
			L.tuneMob(q, rank)
		end
		-- (its Health: a crowd's fight, by how many of them start it. Hunter/Scaling.OPEN)
		-- (on a quiet day, by who dared: Hunter/Scaling.BELLOWS)
		local lone = if ops.wild then Scaling.BELLOWS else nil
		Kit.fit(L, q, { rank = rank, near = near(hall, if lone then 130 else 260), floor = if lone then lone.floor else C.n, times = if lone then lone.hp else ops.effect("hp", 1) * C.hp * (o.times or 1) * (1 + HARD.toll[1] * X.lost), extra = function()
			return helpers - (if lone then (1 - lone.each) * math.max(0, #near(hall, 130) - 1) else 0)
		end })
		q.home = from
		q.group = g
		q.def.aggro = 170
		q.only = function(kind, who)
			return mayFight(g, q, kind, who)
		end
		q.onLethal = function(_, player, hum)
			return R.fell(player, hum)
		end
		table.insert(g.list, q)
		return q, rank
	end
	function ops.finale(now: number)
		local B = def.boss
		local s = I.spots
		local hall = at(s.hall or s.crater, 1)
		local from = at(s.bossFrom, 4)
		ev.at = hall
		local g = group("queen", hall, 170)
		if ops.wild then
			g.hp, g.bite = Scaling.BELLOWS.adds.hp, Scaling.BELLOWS.adds.bite
		end
		local helpers = 0
		for k = 1, if B.own then 0 else math.min(2, ops.helpers or 0) do -- (own: a lake of lava is no place for a squad)
			local sq = squad("Hunter team " .. (k + 2), hall + V((k * 2 - 3) * 24, 0, 58))
			helpers += if #sq.members > 0 then 0.5 else 0
		end
		local q, rank = ops.lord(B, from, hall, g, { helpers = helpers, times = B.times, take = function(): number
			return X.take(fight) * A.bellows.take(fight)
		end })
		if not q then
			if ops.wild then
				ops.wild.over("over")
			else
				E.finish(ev, "over", def.words.over)
			end
			return
		end
		fight = { m = q, max = q.hum.MaxHealth, phase = 1, castAt = now + 10, home = from, hall = hall, rank = rank, openAt = now + 7 }
		fight.score = Score.island(Score.bind(q.model, B.score, B.kind, rank, nil), false)
		pcall(function()
			q.model:SetAttribute("Dance", fight.score.script)
		end)
		ops.fight = fight
		ev.queen, ev.queenMax = q, q.hum.MaxHealth
		ev.data = { n = 1, phase = 1 }
		-- (the grandfathers who woke lend their shelter to the crater: a circle each, round the edge)
		local lit = 0
		for _, w in ops.wards do
			if w.lit then
				lit += 1
				local a = lit * math.pi * 2 / 5
				w.finale, w.fr = hall + V(math.cos(a) * 56, 0, math.sin(a) * 56), 15
				local c = Instance.new("Part")
				c.Name = "ShelterRing"
				c.Shape = Enum.PartType.Cylinder
				c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = true, false, false, false
				c.Size = V(0.4, w.fr * 2, w.fr * 2)
				c.CFrame = CFrame.new(w.finale) * CFrame.Angles(0, 0, math.pi / 2)
				c.Color, c.Material, c.Transparency = Color3.fromRGB(255, 196, 110), Enum.Material.ForceField, 0.3
				c.Parent = run.root
			end
		end
		local guards = if ops.wild or B.own then 0 else ops.effect("guards", B.guards)
		if guards > 0 then
			ring(g, { def.elite, def.deep[1] }, guards, 26, 46)
		end
		R.light(run.arc, "finale")
		if not ops.wild then
			E.announce(def.news.queen, "danger", false)
		end
		-- (one who does all of it his own way, and comes up in a film of his own: IslandBellows)
		if A.bellows.begin(now, fight) then
			return
		end
		-- her entrance: everybody in the hall watches it, nobody is hit in it
		q.busyUntil = math.max(q.busyUntil or 0, now + 5.6)
		q.cool = math.max(q.cool or 0, now + 6)
		for _, p in ashore() do
			local w = L.walking[p]
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, now + 5.6)
			end
		end
		pcall(function()
			local cf, size = q.model:GetBoundingBox()
			E.cine(near(hall, 260), { kind = "worldBoss", island = def.route, title = string.upper(B.name), sub = B.line, rank = rank, hold = 5.4, scale = B.scale, body = q.model, at = pack3(q.model.PrimaryPart.Position), center = pack3(cf.Position), extent = pack3(size), score = fight.score })
		end)
	end
	-- her dances: marked on the ground first, each hit once
	local function perform(now: number)
		local m = fight.m
		local root = m.model.PrimaryPart
		local here = root.Position
		local team = near(here, 130)
		local target = team[rng:NextInteger(1, math.max(1, #team))]
		local focus = target and Kit.rootOf(target)
		if not focus then
			return
		end
		local hot = m.hum.Health <= m.hum.MaxHealth * 0.45
		local score = Score.island(fight.score, hot)
		pcall(function()
			m.model:SetAttribute("Dance", score.script)
			m.model:SetAttribute("BossMotion", "overture")
			m.model:SetAttribute("BossImpact", workspace:GetServerTimeNow() + score.speed)
		end)
		fight.castAt = now + (if hot then 5.5 else 7.5) * (if X.wild(fight) then HARD.frenzy.pace else 1)
		m.busyUntil = now + 3
		for _, p in team do
			tools.tell(p, { fx = "overture", score = score, at = pack3(here) })
		end
		local function live(): boolean
			return ops.fight == fight and not Kit.gone(m.model) and m.hum.Health > 0 and ev.state == "running"
		end
		Score.perform(score, here, focus.Position, V(0, 0, -1), function()
			local aim = live() and Kit.rootOf(target)
			if not aim or R.on(aim.Position) ~= run.arc then
				return nil
			end
			local far = aim.Position
			for _, p in team do
				local r = Kit.rootOf(p)
				if r and (r.Position - here).Magnitude > (far - here).Magnitude then
					far = r.Position
				end
			end
			return aim.Position, aim.AssemblyLinearVelocity * V(1, 0, 1), far
		end, function(shape, pos, o, delay)
			serial += 1
			local id = serial
			local ground = V(pos.X, run.land.floor(pos.X - run.origin.X, pos.Z - run.origin.Z) + run.origin.Y + 0.4, pos.Z)
			local msg = { fx = "telegraph", shape = shape, at = pack3(ground), source = "boss", time = delay, id = id, dir = o.dir and pack3(o.dir), width = o.width, radius = o.radius, inner = o.inner, angle = o.angle, length = o.length }
			local warned = near(here, 180)
			for _, p in warned do
				tools.tell(p, msg)
			end
			task.delay(delay, function()
				if not live() then
					return
				end
				for _, p in warned do
					local r = Kit.rootOf(p)
					local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					if r and h and h.Health > 0 then
						tools.tell(p, { fx = "telegraphEnd", id = id, at = msg.at, shape = shape, beat = o.beat, score = score, motion = "overture", dir = msg.dir, width = o.width, radius = o.radius, length = o.length, inner = o.inner, angle = o.angle, hit = true })
						if not o.struck[p] and math.abs(r.Position.Y - ground.Y) < 26 and inside(shape, ground, o, r.Position) then
							o.struck[p] = true
							pcall(L.strikePlayer, m, p, h.MaxHealth * X.share(fight) * ops.effect("dmg", 1) * (1 + HARD.toll[2] * X.lost))
						end
					end
				end
			end)
		end)
	end
	local function stepBoss(now: number)
		local m = fight and fight.m
		if not m then
			return
		end
		if Kit.gone(m.model) or m.hum.Health <= 0 then
			if A.bellows.dying(now, fight) then
				return -- (it goes slowly, and everybody sees it)
			end
			for _, p in near(fight.hall, 260) do
				points(p, P.stage)
			end
			ops.fight = nil
			if ops.wild then
				fight = nil
				ops.wild.over("won")
				return
			end
			E.finish(ev, "won", def.news.won)
			return
		end
		local root = m.model.PrimaryPart
		if root and Kit.flat(root.Position, fight.hall) > 150 then
			pcall(function()
				m.model:PivotTo(CFrame.new(fight.home + V(0, 6, 0)))
			end)
		end
		fight.max = math.max(1, m.hum.MaxHealth)
		local share = m.hum.Health / fight.max
		fight.low = math.min(fight.low or 1, share)
		local want = math.clamp(1 + math.floor((1 - share) * def.boss.phases), 1, def.boss.phases)
		if want > fight.phase then
			fight.phase = want
			ev.data.phase = want
			pcall(function()
				m.model:SetAttribute("Overture", workspace:GetServerTimeNow())
			end)
			X.phase(fight)
			A.bellows.phase(now, fight)
			local n = math.floor((def.boss.adds + math.min(8, (if ops.crew then #ops.crew() else #ashore()) - 1)) * ops.effect("adds", 1) + 0.5)
			if ops.wild then
				n = ops.wild.adds(n)
			end
			if def.boss.own then
				n = 0
			end
			if n > 0 then
				ring(ops.groups.queen, def.deep, n, 30, 62)
			end
			for _, p in near(fight.hall, 260) do
				tools.tell(p, { fx = "bossPhase", phase = want, name = def.boss.name, line = def.words.phases[math.min(want - 1, #def.words.phases)] })
			end
		end
		X.boss(now, fight)
		if not ops.wild then
			A.fight(now, fight) -- (whoever was saved does their part: IslandActs)
		end
		if A.bellows.step(now, fight) then
			return
		end
		if ops.fight == fight and now >= fight.castAt and now >= (m.busyUntil or 0) then
			perform(now)
		end
	end

	-- ── loot only an island gives ──
	function ops.material(life: any, n: number)
		local ok, Craft = pcall(function()
			return require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Crafting"))
		end)
		if ok and Craft.PARTS[def.material] then
			Craft.addPart(life, def.material, n)
			ops.craft = Craft
		end
	end
	function ops.materialWords(n: number): string
		local C = ops.craft
		local name = C and C.PARTS[def.material] and C.PARTS[def.material].name or "island glass"
		return n .. " " .. string.lower(name) .. (if n == 1 then "" else "s")
	end
	-- the full spoils: once a day for each island, on the player's own record (Hunter/Drops ISLAND).
	-- what: "won", "lost", "chest", "duty". take: they are taken now. (One from the mod menu is always
	-- full, and uses nothing up.)
	function ops.full(player: any, what: string, take: boolean?): boolean
		local session = S.sessions[player]
		local data = session and session.profile and session.profile.Data
		if not data then
			return false
		elseif run.forced then
			return true
		end
		data.islandDay = type(data.islandDay) == "table" and data.islandDay or {}
		local key = run.arc .. "_" .. what
		local full = Drops.islandFull(data.islandDay, key, run.t0)
		if full and take then
			data.islandDay[key] = math.floor(run.t0 / 86400)
		end
		return full
	end
	local function pay(outcome: string): { [any]: string }
		local lines: { [any]: string } = {}
		local LOOT = Data.LOOT
		local ranked = {}
		for _, e in E.standings(ev) do
			if e.c.pts >= 1 then
				table.insert(ranked, e.player)
			end
		end
		-- (once for each arc on each record: the same evening on two servers pays once)
		local function fresh(p: any): boolean
			local session = S.sessions[p]
			local data = session and session.profile and session.profile.Data
			if not data then
				return false
			end
			data.islandPaid = type(data.islandPaid) == "table" and data.islandPaid or {}
			return (tonumber(data.islandPaid[run.arc]) or -1) < run.t0
		end
		local paidNow = {}
		for _, p in ranked do
			if fresh(p) and ev.scores[p].pts >= LOOT.minPoints then
				table.insert(paidNow, p)
				S.sessions[p].profile.Data.islandPaid[run.arc] = run.t0
			end
		end
		-- (whose day here is paid already gets the lesser share of everything: Hunter/Drops ISLAND.
		-- A day's lost arc doesn't use up the win's; a win does for a loss after it)
		local full: { [any]: boolean } = {}
		ev.less = {}
		for _, p in ranked do
			full[p] = ops.full(p, "won", false) and (outcome == "won" or ops.full(p, "lost", false))
			if table.find(paidNow, p) then
				ops.full(p, if outcome == "won" then "won" else "lost", true)
			end
			if not full[p] then
				ev.less[p] = LOOT.again
			end
		end
		if outcome == "won" then
			-- (first pick goes by place among those who still have it coming)
			local fresh1 = {}
			for _, p in paidNow do
				if full[p] then
					table.insert(fresh1, p)
				end
			end
			local first = Kit.topLoot(L, fresh1, LOOT.top, ev.rank, "the operation on " .. def.name)
			for p, line in first do
				lines[p] = line
			end
		end
		for place, p in paidNow do
			local life = lifeOfPlayer(p)
			if not life then
				continue
			end
			-- (a lost arc pays for what was held; the crew that got further than any before, a little more)
			local n = if outcome == "won" then LOOT.material[math.min(place, #LOOT.material)] else math.floor(LOOT.lost[1] + (LOOT.lost[2] - LOOT.lost[1]) * ops.result.score / 100 + 0.5) + (if ops.result.beaten then LOOT.best else 0)
			if not full[p] then
				n = if outcome == "won" then 1 else 0
			end
			local had = S.opened.have(life)
			if n > 0 then
				ops.material(life, n)
			end
			local bits = if n > 0 then { ops.materialWords(n) } else {}
			local kept = S.sessions[p].profile.Data
			kept.islandBest = type(kept.islandBest) == "table" and kept.islandBest or {}
			kept.islandBest[run.arc] = math.max(tonumber(kept.islandBest[run.arc]) or 0, ops.result.score)
			local found = nil
			if outcome == "won" then
				life.flags[run.arc .. "_won"] = true
				if full[p] and rng:NextNumber() < LOOT.weapon[math.min(place, #LOOT.weapon)] then
					found = ops.arm(p, life, LOOT.stars[math.min(place, #LOOT.stars)])
				end
				if found then
					table.insert(bits, found)
				end
				-- the island's mantle: the first time this record wins its arc
				local data = S.sessions[p].profile.Data
				data.islandWear = type(data.islandWear) == "table" and data.islandWear or {}
				if not data.islandWear[run.arc] and L.sim.pack.gear and L.sim.pack.gear[def.wear] then
					local okG, got = pcall(function()
						return L.sim:giveGear(life, def.wear, {})
					end)
					if okG and got then
						data.islandWear[run.arc] = true
						table.insert(bits, L.sim.pack.gear[def.wear].name)
					end
				end
				if place == 1 then
					local session = S.sessions[p]
					life.flags["title_" .. def.title1] = true
					if L.progress and L.progress.count then
						pcall(L.progress.count, p, session, def.title1, 1)
					end
				end
			end
			if not full[p] then
				table.insert(bits, "less than the first time (each island's full spoils are once a day)")
			end
			Kit.grant(L, p, { log = string.format("You brought home from %s: %s.", def.name, table.concat(bits, ", ")) }, if n > 0 or found then nil else "FROM " .. string.upper(def.name) .. "  •  " .. table.concat(bits, ", ") .. ".", nil, if n > 0 or found then { title = "FROM " .. string.upper(def.name), what = "hoard", rank = ev.rank } else nil, had)
			lines[p] = (if lines[p] then lines[p] .. " " else "") .. "Also " .. table.concat(bits, ", ") .. "."
		end
		return lines
	end
	-- one of the island's own weapons: the one your class holds, if there is one
	function ops.arm(player: any, life: any, stars: number): string?
		local Weapons = nil
		pcall(function()
			Weapons = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Weapons"))
		end)
		if not Weapons then
			return nil
		end
		local pick = nil
		for _, id in def.weapons do
			local w = Weapons.byId[id]
			if w and life.flags["class_" .. w.class] then
				pick = id
			end
		end
		if not pick then
			-- (this island has none for that class: more of what the craft bench can use)
			ops.material(life, 3)
			return "3 more to work with"
		end
		local id = Weapons.byId[pick] and Weapons.gearId(pick, stars, false)
		if not id or not (L.sim.pack.gear and L.sim.pack.gear[id]) then
			return nil
		end
		life.stash = life.stash or {}
		if (life.gear and life.gear.weapon == id) or table.find(life.stash, id) then
			ops.material(life, 3)
			return "3 more of it (you already carry " .. Weapons.byId[pick].name .. ")"
		end
		table.insert(life.stash, id)
		return Weapons.byId[pick].name .. " " .. string.rep("★", stars)
	end

	-- ── each second ──
	local function stepGoals(now: number, dt: number)
		local threat = 1 + math.floor((now - ev.stageAt) / 420) + math.floor(doneCount() / 2)
		ops.threat = threat
		for _, g in ops.goals do
			local d = g.def
			if d.kind == "elites" then
				-- (three packs broken is enough; the ones left still walk)
				for i, pk in g.packs do
					prune(pk.group)
					if not pk.down then
						local close = #near(pk.at, 240) > 0
						if not pk.out and close then
							pk.out = true
							elite(pk.group, def.elite, pk.at)
							ring(pk.group, def.swarm, 5 + math.min(4, #near(pk.at, 240) - 1), 8, 18)
						elseif pk.out and pk.group.eliteDown then
							pk.down = true
							if g.state ~= "done" and g.state ~= "lost" then
								local who = near(pk.at, 200)[1]
								if who then
									partOf(g, who, P.part)
								else
									g.have += 1
									if g.have >= g.n then
										finishGoal(g)
									end
								end
								say(string.format("A pack is broken (%d of %d).", math.min(g.have, g.n), g.n), "good")
							end
						elseif pk.out and not close and #near(pk.at, 330) == 0 then
							drop(pk.group)
							pk.out = false
						end
					end
				end
			elseif d.kind == "people" then
				for _, site in g.sites do
					prune(site.group)
					if not site.gone then
						local close = #near(site.at, 190) > 0
						if close and not site.out then
							site.out = true
							ring(site.group, def.swarm, 5 + math.min(6, threat + #near(site.at, 190) - 1), 12, 30)
							site.folk = {}
							for k = 1, site.n do
								local ok, r = pcall(Npcs.responder, "civilian", site.at + V(k * 4 - 8, 0, 4), site.at)
								if ok and r then
									table.insert(site.folk, r)
								end
							end
						elseif not close and site.out and #near(site.at, 290) == 0 then
							drop(site.group)
							for _, r in site.folk or {} do
								pcall(Npcs.removeResponder, r)
							end
							site.folk = nil
							site.out = false
						end
					end
				end
			elseif g.state ~= "done" and g.state ~= "lost" then
				prune(g.group)
				local close = #near(g.at, 190) > 0
				if close and not g.out and g.guards then
					g.out = true
					if d.kind == "nest" then
						elite(g.group, def.elite, g.at + V(12, 1, 0))
					end
					ring(g.group, d.swarm or def.swarm, g.guards + math.min(9, threat - 1 + #near(g.at, 190) - 1), 16, 42)
				elseif not close and g.out and g.state == "open" and #near(g.at, 300) == 0 then
					drop(g.group)
					g.group.eliteDown = nil
					g.out = false
				end
				if d.kind == "nest" and g.heart and not g.heart.used then
					g.heart.prompt.Enabled = g.out == true and alive(g.group.list) == 0
				elseif d.kind == "hold" and g.state == "busy" then
					local who = near(g.at, d.radius)
					if #who > 0 then
						g.lastNear = now
						g.have = math.min(g.n, g.have + dt)
						for _, p in who do
							points(p, P.hold * dt)
						end
						if now >= g.nextWave then
							g.nextWave = now + 17
							ring(g.group, d.swarm or def.swarm, 3 + math.min(4, threat) + #who - 1, d.radius + 14, d.radius + 34)
						end
						if g.have >= g.n then
							finishGoal(g)
						end
					elseif now - g.lastNear > 14 then
						-- (left alone: it stops, and has to be started again)
						g.state, g.have = "open", 0
						g.start.prompt.Enabled = true
						say(g.def.name .. " was left alone, and it stopped.", "danger")
					end
				end
			end
		end
		-- the stones' keepers
		for _, s in ops.stones do
			if s.group then
				prune(s.group)
				local close = #near(s.at, 170) > 0
				if close and not s.out then
					s.out = true
					elite(s.group, def.elite, s.at + V(14, 1, 6))
					ring(s.group, def.swarm, 2 + math.min(3, threat), 14, 34)
				elseif not close and s.out and #near(s.at, 280) == 0 then
					drop(s.group)
					s.out = false
				end
			end
		end
		-- the patrols: they walk their rounds while there is somebody to meet
		for i, round in I.rounds do
			local g = ops.groups["round" .. i]
			if not g then
				g = group("round" .. i, at(round[1], 1), 110)
				g.leg, g.rest = 1, now + 20 + i * 14
			end
			prune(g)
			if #g.list == 0 then
				if g.walking then
					g.walking = false
					g.rest = now + 75 -- (another comes by after a while)
				elseif now >= g.rest then
					local k = rng:NextInteger(1, #round)
					local pos = at(round[k], 1)
					local seen = #near(pos, 260) > 0
					if seen and clearOf(pos, 70) then
						g.leg, g.at = k, pos
						ring(g, def.swarm, 3 + math.min(3, threat - 1), 2, 12)
						g.walking = #g.list > 0
						g.nextLeg = now + 8
					end
				end
			else
				if #near(g.at, 340) == 0 then
					drop(g)
					g.walking = false
					g.rest = now + 20
				elseif now >= g.nextLeg then
					local busy = false
					for _, m in g.list do
						busy = busy or m.target ~= nil
					end
					if not busy then
						g.dir = g.dir or 1
						if g.leg + g.dir > #round or g.leg + g.dir < 1 then
							g.dir = -g.dir
						end
						g.leg += g.dir
						g.at = at(round[g.leg], 1)
						for k, m in g.list do
							m.home = g.at + V((k % 3 - 1) * 7, 0, math.floor(k / 3) * 7)
						end
						g.nextLeg = now + 14
					end
				end
			end
		end
		-- the camp
		local g = ops.groups.camp
		prune(g)
		if now >= (camp.next or math.huge) and #ashore() > 0 and ops.stage == 2 then
			camp.next = now + math.max(170, 270 - threat * 14)
			campAttack(now)
		end
	end
	local function stepCamp(now: number, dt: number)
		local g = ops.groups.camp
		local on = 0
		for _, m in g.list do
			local r = not Kit.gone(m.model) and m.hum.Health > 0 and m.model.PrimaryPart
			if r and Kit.flat(r.Position, run.camp) < 46 then
				on += 1
			end
		end
		if on > 0 and not camp.lost and ops.stage == 2 then
			camp.hp = math.max(0, camp.hp - math.min(5, on) * 0.55 * dt * (if #near(run.camp, 80) > 0 then 1 else 0.35))
			if camp.hp <= 0 then
				camp.lost = true
				for _, sq in ops.squads do
					if not sq.free then
						dismiss(sq)
					end
				end
				say("THE CAMP HAS FALLEN. Until it's taken back nobody can be treated there.", "danger")
			end
		elseif camp.lost and alive(g.list) == 0 and #near(run.camp, 70) > 0 then
			camp.lost, camp.hp = false, 60
			for _, p in near(run.camp, 90) do
				points(p, P.goal)
			end
			squad("Relief Squad One", run.camp + V(20, 0, 10))
			say("The camp is ours again.", "good")
		elseif on == 0 and not camp.lost then
			camp.hp = math.min(100, camp.hp + dt * 1.2)
		end
		-- (the camp mends whoever rests in it out of the fight)
		if not camp.lost and on == 0 then
			for _, p in near(run.camp, 40) do
				local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 and h.Health < h.MaxHealth then
					h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * 0.03 * dt)
				end
			end
		end
	end

	local lastDt = 0
	local function step(now: number, dt: number)
		E.sweep(ev)
		lastDt += dt
		if lastDt < 0.9 then
			if fight then
				stepBoss(now)
			end
			return
		end
		dt, lastDt = lastDt, 0
		for p in ops.carry do
			local root = Kit.rootOf(p)
			if not root or R.on(root.Position) ~= run.arc then
				ops.setDown(p)
			else
				ops.carry[p].last = root.Position - V(0, 3, 0)
			end
		end
		local here = ashore()
		if ev.phase == "call" then
			-- the boats are filling: it starts a little after the first Hunter is ashore
			if #here > 0 and not ops.firstAt then
				ops.firstAt = now
			end
			local wait = run.call or 40
			local left = if ops.firstAt then math.max(0, ops.firstAt + wait - now) else nil
			ev.sub = if left then string.format("The first wave is %d s out (%d ashore)", math.ceil(left), #here) else "The boats are waiting at the ferry harbor"
			-- (an island with a story: the crossing itself is played, IslandActs)
			local sails = A.sail(now)
			if sails then
				left = math.max(0, sails)
				ev.sub = string.format("The crossing (%d aboard)", #here)
			end
			if left and left <= 0 then
				A.land(now)
				ev.phase = "raid"
				ev.rank = math.clamp(run.rank or HARD.rank, 1, 6)
				ops.squads = {}
				squad("Relief Squad One", run.camp + V(22, 0, 14))
				local two = squad("Relief Squad Two", run.camp + V(-22, 0, 10))
				two.free = true
				begin(1)
			elseif not ops.firstAt and R.now() > run.t0 + R.clock.open - R.clock.least and not run.forced then
				ops.nobody = true
				E.finish(ev, "over", def.news.none)
			end
			return
		end
		-- (a film runs: every clock of the operation waits for it)
		if A.hush(now, dt) then
			return
		end
		-- nobody left on it for a while: the force pulls back
		if #here == 0 then
			ops.empty = (ops.empty or 0) + dt
			if ops.empty > (if next(run.out) then 45 else 240) then
				E.finish(ev, "lost", def.news.lost)
				return
			end
		else
			ops.empty = 0
		end
		local st = def.stages[ops.stage]
		local age = now - ev.stageAt
		if st.id == "landing" then
			local g = ops.groups.camp
			prune(g)
			local d = ev.data
			local spots = {}
			for _, s in I.spots.campSpawns do
				table.insert(spots, at(s, 1))
			end
			if A.early(now) then
				ev.stageAt += dt -- (they are still on their way up from the boats)
			elseif st.waves then
				if alive(g.list) == 0 or d.waveAt and now - d.waveAt > 75 then
					if d.wave >= st.waves and alive(g.list) == 0 then
						advance()
						return
					elseif d.wave < st.waves then
						if d.wave > 0 then
							for _, p in here do
								points(p, P.wave)
							end
						end
						d.wave += 1
						d.done = d.wave - 1
						d.waveAt = now
						ring(g, def.swarm, st.per + 2 * (#here - 1) + d.wave + (A.extra(d.wave) or 0), 0, 0, spots)
						say(string.format("Wave %d of %d.", d.wave, st.waves))
					end
				end
			else
				if not d.woke then
					d.woke = true
					ring(g, def.swarm, st.per * 2 + 2 * (#here - 1) + (A.extra(1) or 0), 0, 0, spots)
				elseif not d.second and d.done >= 2 then
					d.second = true
					ring(g, def.swarm, st.per + 2 * #here + (A.extra(2) or 0), 0, 0, spots)
				end
				if d.done >= d.n and alive(g.list) == 0 then
					advance()
					return
				end
			end
			if age > longest(st) then
				advance()
				return
			end
		elseif st.id == "island" then
			stepGoals(now, dt)
			stepCamp(now, dt)
			X.calls(now)
			local by = if run.forced then age > def.finaleBy else R.now() >= run.t0 + def.finaleBy
			by = by or X.outOfTasks()
			if (doneCount() >= def.need or by) and not A.waits(now) then -- (somebody in the middle of it still has to be stopped: IslandDrum)
				X.call = nil
				if by and doneCount() < def.need then
					say(def.words.finale, "danger", true)
				end
				for i in I.rounds do
					local g = ops.groups["round" .. i]
					if g then
						drop(g)
					end
				end
				advance()
				return
			end
		elseif st.id == "nest" then
			stepGoals(now, dt)
			stepCamp(now, dt)
			if ops.hearts then
				local best = nil
				for k, h in ops.hearts do
					prune(h.group)
					if not h.broken then
						best = best or h
						if not h.group.woke and #near(h.at, 95) > 0 then
							h.group.woke = true
							ring(h.group, def.deep, st.per + k + #here - 1, 8, 22)
							if not A.blow.keeper(k, h) then -- (one with a name stands on this one: IslandBlow)
								elite(h.group, def.elite, h.group.at + V(0, 1, 4))
							end
						end
					end
				end
				if best then
					ev.at = best.at
				elseif not A.below(now) then -- (the sixth grandfather may still be on his way up: IslandSixth)
					advance()
					return
				end
			else
				local g = ops.groups.nest
				local d = ev.data
				prune(g)
				local deep = 1
				for k, pos in ops.nestPath do
					if #near(pos, 78) > 0 then
						deep = k
					end
				end
				ops.nestStep = math.max(ops.nestStep, deep)
				g.at = ops.nestPath[ops.nestStep]
				ev.at = g.at
				if d.toSpawn > 0 and alive(g.list) <= math.floor(st.per / 2) and #near(g.at, 170) > 0 then
					local made = ring(g, def.deep, math.min(st.per + #here - 1, d.toSpawn), 6, 40)
					d.toSpawn -= math.max(1, made)
					if ops.nestStep < #ops.nestPath and d.toSpawn < d.n * (1 - ops.nestStep / #ops.nestPath) then
						ops.nestStep += 1
					end
				end
				d.left = math.max(0, d.toSpawn) + alive(g.list)
				if d.left <= 0 and not A.below(now) then -- (the story may still ask something down there: IslandActs)
					advance()
					return
				end
			end
			if age > longest(st) then
				advance()
				return
			end
		elseif st.id == "queen" then
			prune(ops.groups.queen)
			stepBoss(now)
			if ev.state ~= "running" then
				return
			end
		end
		X.callers(now)
		stepAsh(now, dt)
		setObjective()
	end

	-- ── what the HUD shows ──
	local function view(player: any, v: any)
		v.arc = run.arc
		v.stage, v.stages = ops.stage, #def.stages
		v.left = if run.forced then nil else math.max(0, math.floor(run.t0 + R.clock.open + (if run.grace then R.clock.grace else 0) - R.now()))
		local root = Kit.rootOf(player)
		v.onIsland = (root ~= nil and R.on(root.Position) == run.arc) or nil
		if not v.onIsland and R.duty and R.duty.view(player, v) then
			return
		end
		if not v.onIsland then
			v.canJoin = (R.can(run.arc))
			v.at = nil
			v.objective = if v.canJoin then "Boats leave from the ferry harbor, any travel desk or the taxi." else "The last boats have left."
			return
		end
		if ev.phase == "call" then
			v.objective = "Get up to the camp. " .. def.words.call
			A.view(player, v)
			return
		end
		-- (names beside them, in a list of its own: a remote can't carry a point with a name in it)
		local marks, names = {}, {}
		local st = def.stages[ops.stage]
		if st.id == "landing" then
			v.progress = { have = ev.data.done, need = ev.data.n, label = if st.fires then "Fires out" else "Waves broken" }
			if ops.fires then
				for _, t in ops.fires do
					table.insert(marks, Kit.v3t(t.at))
				end
			end
		elseif st.id == "island" then
			v.progress = { have = math.min(def.need, doneCount()), need = def.need, label = "Tasks done" }
			-- the open tasks, nearest first: three on the HUD, all of them in the list
			local list = {}
			for _, g in ops.goals do
				if g.state == "lost" then
					continue
				end
				local pos = g.at
				if g.state ~= "done" then
					if g.marks then
						local best = math.huge
						for m in g.marks do
							local d = root and (m - root.Position).Magnitude or 0
							if d < best then
								best, pos = d, m
							end
						end
					elseif g.packs then
						local best = math.huge
						for _, pk in g.packs do
							local d = root and (pk.at - root.Position).Magnitude or 0
							if not pk.down and d < best then
								best, pos = d, pk.at
							end
						end
					end
				end
				table.insert(list, { id = g.def.id, name = g.def.name, task = g.def.task, effect = g.def.effect, done = g.state == "done", busy = g.state == "busy" or nil, have = math.floor(g.have), need = g.n, at = Kit.v3t(pos), far = root and math.floor((pos - root.Position).Magnitude) or 0, call = X.callOf(g, os.clock()) })
			end
			table.sort(list, function(a, b)
				if a.done ~= b.done then
					return not a.done
				elseif (a.call ~= nil) ~= (b.call ~= nil) then
					return a.call ~= nil
				end
				return a.far < b.far
			end)
			v.goals = list
			v.lost = X.lost
			if X.call then
				local c1, c2 = X.call.goals[1], X.call.goals[2]
				local left = math.max(0, math.floor(X.call.untilT - os.clock()))
				local names2 = {}
				for _, g in { c1, c2 } do
					if g.state ~= "done" and g.state ~= "lost" then
						table.insert(names2, g.def.name)
					end
				end
				if #names2 > 0 then
					v.objective = string.format("CALLING NOW: %s. %d:%02d, then what isn't done is lost.", table.concat(names2, " and "), math.floor(left / 60), left % 60)
				end
			end
			if ops.carry[player] then
				-- (carrying a stone: only the grandfathers still asleep)
				for _, g in list do
					if not g.done and string.sub(g.id, 1, 6) == "statue" then
						table.insert(marks, g.at)
						names[#marks] = g.name
					end
				end
				v.objective = "Carry the heartstone to a sleeping grandfather."
			else
				for i = 1, math.min(3, #list) do
					if not list[i].done then
						table.insert(marks, list[i].at)
						names[#marks] = list[i].name
					end
				end
				for _, s in ops.stones do
					table.insert(marks, Kit.v3t(s.at))
					names[#marks] = "Heartstone"
				end
			end
			v.camp = { hp = math.floor(camp.hp), lost = camp.lost or nil }
		elseif st.id == "nest" then
			v.progress = { have = ev.data.n - (ev.data.left or ev.data.n), need = ev.data.n, label = if ops.hearts then "Hearts broken" else "Nest cleared" }
			table.insert(marks, Kit.v3t(ev.at))
		elseif st.id == "queen" and fight and fight.m then
			v.boss = { name = def.boss.name, hp = math.max(0, math.floor(fight.m.hum.Health)), maxHp = math.floor(fight.max), phase = fight.phase, phases = def.boss.phases }
			if fight.split then
				v.progress = { have = fight.split.held or 0, need = 3, label = fight.split.label or "Held at once" }
				v.objective = def.boss.split.say
			end
			table.insert(marks, Kit.v3t(ev.at))
		end
		v.marks = marks
		if #names > 0 and #names == #marks then
			v.markNames = names
		end
		A.view(player, v) -- (what the story asks of them right now)
		if not v.boss then
			-- (a great one that isn't the arc's last: for whoever is near it)
			local lord = A.drum.lord() or A.blow.lord(root and root.Position)
			if lord and root and Kit.flat(root.Position, lord.at) < 190 then
				v.boss = { name = lord.name, hp = math.max(0, math.floor(lord.m.hum.Health)), maxHp = math.floor(math.max(1, lord.m.hum.MaxHealth)), phase = lord.phase, phases = lord.phases }
			end
		end
		-- (the one line on the screen, before the card is opened: who you fight and how far on it is, or the nearest thing
		-- to do and the way there; not how far the landing is by now. client/LiveEvents)
		local first = v.markNames and v.markNames[1]
		if v.boss then
			v.line, v.lineAt = string.format("%s %d/%d", v.boss.name, v.boss.phase or 1, v.boss.phases or 1), v.marks and v.marks[1]
		elseif type(first) == "string" and #first <= 20 and v.marks and v.marks[1] then
			v.line, v.lineAt = first, v.marks[1]
		end
		if def.ash and ash.state ~= "clear" then
			v.ash = { state = ash.state, left = math.max(0, math.floor(ash.untilT - os.clock())), safe = root ~= nil and sheltered(player, root.Position) or nil }
		end
		local top = {}
		for i, e in E.standings(ev) do
			if i <= 5 then
				table.insert(top, { name = e.player.DisplayName or e.player.Name, dealt = math.floor(e.c.pts * 10) / 10 })
			end
		end
		v.top = top
	end

	local function finish(outcome: string)
		for _, sq in ops.squads do
			dismiss(sq)
		end
		for _, g in ops.goals do
			for _, site in g.sites or {} do
				for _, r in site.folk or {} do
					pcall(Npcs.removeResponder, r)
				end
				site.folk = nil
			end
		end
		for p in ops.carry do
			ops.setDown(p, true)
		end
		for _, t in ops.things do
			if not t.keep and not t.used then
				pcall(function()
					t.prompt.Enabled = false
				end)
			end
		end
		-- (how far they got: what it pays, and what the next crew has to beat)
		if fight then
			fight.name = def.boss.name
		end
		ops.result = R.best.measure(ops, fight, outcome)
		local crew = 0
		local tested = false -- (somebody on a test life was in it: it sets no record)
		for _, e in E.standings(ev) do
			crew += if e.c.pts >= Data.LOOT.minPoints then 1 else 0
			local s = S.sessions[e.player]
			tested = tested or (s ~= nil and s.profile.Data.life ~= nil and s.profile.Data.life.tested == true)
		end
		ops.result.beaten = not ops.nobody and crew > 0 and not run.forced and not tested and R.best.record(run.arc, ops.result, crew)
		if outcome ~= "won" then
			ev.part = 0.2 + 0.5 * ops.result.score / 100
		end
		ops.fight, fight = nil, nil
		X.clear()
		ops.unseal(nil)
		local loot = if ops.nobody then {} else pay(outcome)
		-- (the story's own end: a sentence for the news, and a film first if there is one: IslandActs)
		local word, wait = A.finish(outcome)
		local rows = {}
		for i, e in E.standings(ev) do
			if i <= 8 and e.c.pts >= 1 then
				table.insert(rows, { place = i, name = e.player.DisplayName or e.player.Name, pts = math.floor(e.c.pts * 10) / 10, userId = e.player.UserId })
			end
		end
		ops.last = { outcome = outcome, held = ops.result, ranking = rows, at = R.now(), stage = ops.stage }
		R.lastResult = ops.last
		local held = ops.result
		local function ending()
			for player in L.walking do
				-- (whoever had a part in it or is out there; for the rest of the city it is news)
				local mine, root = ev.scores[player], Kit.rootOf(player)
				if player.Parent and (mine and mine.pts > 0 or root and R.on(root.Position) == run.arc) then
					tools.tell(player, { arcEnd = { arc = run.arc, title = def.title, outcome = outcome, ranking = rows, loot = loot[player], result = if outcome == "won" or ops.nobody then nil else held.words .. (if held.beaten then ". Further than any crew before you." else ".") } })
				end
			end
		end
		if wait then
			task.delay(wait, ending)
		else
			ending()
		end
		-- (every server hears of an island freed, or of a crew that got further than any before)
		if S.World and crew > 0 and not ops.nobody and not run.forced and not tested then
			if outcome == "won" then
				pcall(S.World.news, string.format("%s is free. A crew of %d held it.", def.name, crew), "good")
			elseif ops.result.beaten then
				pcall(S.World.news, string.format("%s: a crew of %d got further than any before. %s.", def.name, crew, ops.result.words))
			end
		end
		tools.news((if outcome == "won" then def.news.won elseif ops.nobody then def.news.none else def.news.lost .. " The crew got this far: " .. ops.result.words .. ".") .. (if word then " " .. word else ""), if outcome == "won" then "good" else "bad")
		if outcome == "won" then
			tools.mark(run.arc, def.name, def.mark, (R.harbor and R.harbor.stonePlace()) or tools.homeSpot() + V(-8, 0, 6), Color3.fromRGB(def.color[1], def.color[2], def.color[3]))
			say("It's over. Look around, open what's hidden, and take the boat when you're ready.", "good")
		end
		R.finished(run, outcome)
	end

	-- ── A QUIET DAY ── (server/HunterLive/IslandWild) no stages, no score for the city, no camp to hold: only what the
	-- parts above can do. o: { ev, over(outcome), adds(n) }. ops.crew, if it is set: who is in the lord's fight
	function ops.day(o: any): any
		ev = o.ev
		ops.ev, ops.wild = ev, o
		return { at = at, near = near, note = note, say = say, alive = alive, group = group, ring = ring, drop = drop, prune = prune, chests = chests, clearOf = clearOf, thing = thing, spend = spend, seal = seal }
	end
	function ops.dayStep(now: number, dt: number)
		if A.filming(now) then
			A.lava.hold(dt)
			A.bellows.hold(dt)
			return
		end
		E.sweep(ev)
		if fight then
			stepBoss(now)
		end
	end
	-- (the fight is off: whoever dared is down)
	function ops.dayOff()
		local m = fight and fight.m
		fight, ops.fight = nil, nil
		A.bellows.off()
		X.clear()
		for id, g in ops.groups do
			if id == "queen" then
				drop(g)
			end
		end
		if m and not Kit.gone(m.model) then
			Npcs.removeMonster(m)
		end
	end
	if run.quiet then
		return ops
	end

	-- ── the outside ──
	E.REWARD[def.event] = Data.REWARD[run.arc]
	E.KINDS[def.event] = {
		start = function(e: any)
			ev = e
			ev.title = def.title
			ev.sub = "The relief boats are leaving"
			ev.objective = "Say yes to the call, or take the boat from the ferry harbor."
			ev.noStartCine = true
			ev.phase = "call"
			ev.ownInc = E.ownIncident()
			ev.startText = def.news.call
			ev.tone = "danger"
			ev.data = {}
			ops.ev = ev
		end,
		step = function(_e: any, now: number, dt: number)
			step(now, dt)
		end,
		view = function(_e: any, player: any, v: any)
			view(player, v)
		end,
		finish = function(_e: any, outcome: string)
			finish(outcome)
		end,
	}
	function ops.start(): any
		group("camp", run.camp, 150)
		for _, gd in def.goals do
			local spots = I.spots[gd.spot[1]]
			if gd.spot[2] then
				spots = { spots[gd.spot[2]] }
			elseif type(spots[1]) == "number" then
				spots = { spots }
			end
			local g: any = { def = gd, state = "open", spots = spots, at = at(spots[1], 1), n = 1, have = 0 }
			g.group = group(gd.id, g.at, 120)
			table.insert(ops.goals, g)
			BUILD[gd.kind](g)
		end
		if I.spots.stones then
			for i, s in I.spots.stones do
				local pos = at(s, 0)
				stoneAt(pos, "Heartstone: " .. tostring(s[3]), group("stone" .. i, pos, 90))
			end
		end
		seal()
		chests()
		-- the boat home
		local b = I.spots.boat
		run.boat = Kit.board(run.root, {
			name = "ReliefBoat", at = run.origin + V(b[1], 8.6, b[2]), size = V(5, 3, 0.4), fixed = true, legs = 6, text = "RELIEF BOAT\nback to the city", color = Color3.fromRGB(129, 233, 225),
			action = "Sail back", object = "Relief boat", hold = 0.6,
			onUse = function(player)
				R.home(player)
			end,
		})
		local made = E.begin(def.event, { at = run.camp, rank = math.clamp(run.rank or HARD.rank, 1, 6) }, {})
		if made then
			A.open()
		end
		return made
	end
	function ops.arrived(_player: any): string
		local story = A.sofar()
		if ev.phase == "call" then
			return story or "You're ashore. Get up to the camp: it starts in a moment."
		end
		local st = def.stages[ops.stage]
		return string.format("You're ashore. %s%s: %s", if story then story .. " " else "", st.name, tostring(ev.objective)) .. (if ops.front then " The relief runner in the camp takes you to the front." else "")
	end
	function ops.stageName(): string?
		local st = def.stages[ops.stage]
		return st and st.name
	end
	-- (the mod menu's NEXT PART)
	function ops.skip(): string
		if ev.phase == "call" then
			ops.firstAt = os.clock() - 9999
			A.skip()
			return def.stages[1].name
		elseif ops.stage == 1 or ops.stage == 3 then
			for _, g in ops.groups do
				drop(g)
			end
			ops.hearts = if ops.stage == 3 then nil else ops.hearts
			begin(ops.stage + 1)
		elseif ops.stage == 2 and doneCount() >= def.need and A.waits(os.clock()) then
			begin(3) -- (what the climb waits for, Kettlehorn's drums, is over with it: IslandActs)
		elseif ops.stage == 2 then
			for _, g in ops.goals do
				if doneCount() < def.need and g.state ~= "done" then
					if g.def.kind == "socket" then
						ops.wake(g)
					end
					finishGoal(g)
				end
			end
			return def.stages[3].name
		elseif fight then
			fight.m.hum.Health = 0
			return "the end"
		end
		return ops.stageName() or "the end"
	end
	function ops.bossUp(): boolean
		local m = ops.fight and ops.fight.m
		return m ~= nil and not Kit.gone(m.model) and m.hum.Health > 0
	end
	ops.say = say
	function ops.timeUp()
		if ev.state == "running" then
			E.finish(ev, "lost", def.news.lost)
		end
	end
	function ops.clear()
		X.clear()
		A.clear()
		for _, sq in ops.squads do
			dismiss(sq)
		end
		for _, g in ops.groups do
			if ev then
				drop(g)
			end
		end
		for _, t in ops.things do
			pcall(function()
				t.part:Destroy()
			end)
		end
		ops.things = {}
	end
	return ops
end

return Ops
