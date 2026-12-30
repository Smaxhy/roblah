--[[
	THE RED GATE'S FOREST (BitLeveling, server; the ground is RedForestLand). A Gate that reads as any
	other. A few seconds after you are in, its light turns red, the way back falls in, and the wall in
	front of you comes down onto a forest at night. There is no way out of it: not the exit, not the
	menu, not a potion of return. It ends when you fall, when you have lived through the clock, or when
	BOTH of the lords of the place are dead.

	  the clock     Scaling.RED_FOREST.minutes, by rank. Hunts come at you the whole time, closer
	                together and stronger; the last ninety seconds are a last stand.
	  the two       the war-leader of the elves in the pale camp, the old bear in the den. Each has its
	                own moves and a second half. When one falls the other loses its head and comes.
	  the forest    five rounds of elves and three of bears, the camp, the dens, archers up in the tall
	                pines. What nobody is near is a point on the map (Group.pos) and has no body; it goes
	                on walking its round, and it still hears. Seen, they call: the next group comes too.
	  what helps    (never on Extreme: Scaling.RED_FOREST.ease) the woods go quiet, and a horn tells you which side,
	                well before a hunt sets out; a burning fire mends whoever nothing has hit for a while; a dead
	                campfire lit for the first time gives everyone round it Health back at once.
	  the cold      warm by a fire (17 studs; the beacon 58), colder away from it, twice as fast in a
	                blizzard. Frozen through, your Health runs down to a fifth, never to nothing: the
	                cold is what makes you move, the forest is what kills you. A fire takes a second to
	                light, throws back whatever stands near it, and is seen from a long way off.
	  the lost      five Hunters who were in here before you, each in their own trouble. Reach them and
	                they fight beside you; leave them and they are gone. The life keeps the count.
	  no hiding     whoever stands where nothing can walk (a deck, a rock, a cliff, the air) is shot at,
	                harder each time; whoever sits by one fire is looked for; what can't find its way to
	                you leaves the ground and lands beside you.
	  leaving       a Hunter whose connection drops has SEAT seconds to be back, in the same forest. After
	                that it is a fall, said by this server (a note in MemoryStore) and by nobody else: if
	                the server closes or the Gate breaks, no note is written and they wake in the street
	                with everything they had.

	Dungeon.luau asks this module six things: layout (a Red Gate's ground), open, step, view, drop (a
	player left the server), enter (a life that has a seat here). For tests and the mod menu:
	api.skip(inst, "last" | "elf" | "bear" | "out" | "both" | "blizzard").
]]

local Ground = require(script.Parent:WaitForChild("RedForestLand"))
local Land = require(script.Parent:WaitForChild("IslandLand"))
local TweenService = game:GetService("TweenService")

local V = Vector3.new



local Red = {}
Red.SEAT = 180 -- seconds a dropped connection has to be back
Red.TURN = 3.2 -- seconds the Gate still looks like any other
Red.LAST = 90 -- the last stand
Red.NEAR, Red.FAR = 185, 265 -- a group gets bodies this near a Hunter, and loses them this far
Red.SEE = 58
Red.QUIET = 16 -- a Hunter never goes longer than this without seeing or hearing something
Red.CAP = { 24, 5, 42 } -- monsters with a body at once: for one Hunter, for each more, at most
Red.NAMES = {
	elf = { name = "Ysmere", title = "WAR-LEADER OF THE PALE HOST", short = "war-leader" },
	bear = { name = "Old Hollowback", title = "THE ONE THE FOREST GREW AROUND", short = "old bear" },
}
-- the Hunters who were here before you: { name, class, mood, what they say when you reach them, what is said if nobody does }
Red.LOST = {
	{ "Bae Ji-woo", "mage", "frozen", "I could hear you. I couldn't... thank you.", "The ice by the lake has stopped knocking." },
	{ "Kwon Tae-il", "tanker", "hurt", "Leg's fine. Leg's fine! Give me a side to hold.", "Somebody in the ravine has stopped calling." },
	{ "Moon Seo-ah", "healer", "hiding", "You walked in here on purpose? Good. Stay close.", "A lamp goes out in the eastern cave." },
	{ "Jang Do-kyum", "ranger", "panic", "I thought you were them. I thought... all right. I'm all right.", "Somebody ran, out among the trees. Then nobody did." },
	{ "Cha Min-seok", "fighter", "brave", "About time. I've been counting them. There are a lot.", "Steel in the ruins, for a while. Then not." },
}
-- (said once in a life, on its first night in here)
Red.RULES = { "There are two ways out.", "1.  Stay alive until the clock at the top runs out.", "2.  Kill both bosses, the war-leader and the old bear. This pays the Red Hoard.", "The cold hurts away from a fire. Dead campfires can be lit." }
Red.MENDS = "The cold hurts away from a fire. A fire mends you, and a dead campfire gives Health back when it is lit."
local ELVES = { "ice_elf_scout", "ice_elf_hunter", "ice_elf_archer", "ice_elf_scout", "ice_elf_sentinel", "ice_elf_frostmage" }
local BEARS = { "ice_bear", "hoarfrost_bear", "ice_bear" }

local function flat(a: Vector3, b: Vector3): number
	local x, z = a.X - b.X, a.Z - b.Z
	return math.sqrt(x * x + z * z)
end

-- C: what Dungeon.luau lends (its own functions; see the end of Dungeon.install)
function Red.install(C: any): any
	local L, D, S, sim, HW, Npcs, Monsters, Scaling = C.L, C.D, C.S, C.sim, C.HW, C.Npcs, C.Monsters, C.Scaling
	local N = Scaling.RED_FOREST
	local rng = Random.new()
	local api: any = { Red = Red, N = N, verdicts = {} }
	local closing, lane = false, 0
	pcall(function()
		game:BindToClose(function()
			closing = true
		end)
	end)
	-- (the ground is worked out once, in the background, long before anybody needs it)
	task.delay(25, function()
		local mark = os.clock()
		pcall(Ground.land, function()
			if os.clock() - mark > 0.002 then
				task.wait()
				mark = os.clock()
			end
		end)
	end)

	-- ── the ground, for DungeonBuilder's place ──
	function api.layout(spec: any): any
		local model = Instance.new("Model")
		model.Name = "RedForest"
		model.Parent = spec.parent
		-- (its own country, far from the Gates' lanes: it is wider than three of them)
		lane = lane % 5 + 1
		local o = V(-9000 - lane * 2400, -100, 9000)
		local gate = Instance.new("Part")
		gate.Name, gate.Anchored, gate.CanCollide, gate.Transparency = "Origin", true, false, 1
		gate.Size, gate.CFrame = V(1, 1, 1), CFrame.new(o)
		gate.Parent = model
		-- (the hall stands before the forest does: you never wait outside)
		local B = Land.builder(model, o)
		Ground.hall(B)
		return {
			model = model, forest = { origin = o },
			entry = CFrame.lookAt(o + V(0, 21.5, 690), o + V(0, 21.5, 600)), exit = o + V(0, 18, 704),
			rooms = { { center = o + V(0, 19, 540), size = Vector2.new(1700, 1700), floorY = o.Y + 18, near = o + V(0, 19, 600), name = "The Red Forest", bossSpot = o + V(262, 36, -580) } },
		}
	end

	-- ── one forest ──
	function api.open(inst: any)
		local o = inst.layout.forest.origin
		local room = inst.rooms[1]
		room.state, room.monsters, room.total = "active", {}, 0
		local F: any = {
			inst = inst, room = room, o = o, stage = "turn", light = nil, born = os.clock(), groups = {}, warm = {}, felt = {}, met = {}, still = {}, perch = {}, last = {}, fires = {}, lost = {}, bosses = {},
			seats = {}, wave = 0, trees = {}, kills = 0, share = nil, saved = 0, gone = 0, party = 1, budget = 0, log = {},
		}
		inst.forest = F
		local rank = math.clamp(inst.rank, 1, 6)
		-- (a Red Gate is a rank worse inside than it read, HunterLive/Hunts; one that read as what it is,
		-- an S-rank, has the difference written in Scaling.RED_FOREST.above)
		local over = inst.readRank == nil or inst.readRank >= rank
		local reads = if over then 6 else rank - 1 -- (what it read on the Gate: Scaling.RED_FOREST.ease)
		local land: any = nil
		local function floorAt(x: number, z: number): number
			return land.floor(math.clamp(x, -800, 800), math.clamp(z, -800, 800)) + o.Y
		end
		local function at(x: number, z: number, lift: number?): Vector3
			return V(o.X + x, floorAt(x, z) + (lift or 0), o.Z + z)
		end
		local function spot(s: any, lift: number?): Vector3
			return at(s[1], s[2], lift)
		end
		local function onGround(p: Vector3, lift: number?): Vector3
			return at(p.X - o.X, p.Z - o.Z, lift)
		end
		F.onGround = onGround
		-- (the fall net, server/HunterLive/DungeonFall: this ground knows its own height everywhere, so nobody
		-- is taken for fallen on a slope, a bank, the bridge or the ice, and nobody is put back on the cliffs)
		function inst.groundAt(p: Vector3): number?
			local x, z = p.X - o.X, p.Z - o.Z
			if not land then
				return if math.abs(x) < 26 and z > 610 and z < 712 then o.Y + 18 else nil -- (the hall, while the rest goes up)
			end
			return if land.isLand(x, z) then o.Y + land.under(x, z, p.Y - o.Y) else nil
		end
		function inst.firmAt(p: Vector3): boolean
			return math.abs(p.X - o.X) < 740 and math.abs(p.Z - o.Z) < 740 and p.Y - o.Y < 70
		end
		local function rootOf(p: any): any
			return p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		end
		local function crew(): { any }
			return C.standing(inst)
		end
		local function nearest(pos: Vector3): (any, number)
			local best, bd = nil, math.huge
			for _, p in crew() do
				local r = rootOf(p)
				local d = r and flat(r.Position, pos) or math.huge
				if d < bd then
					best, bd = p, d
				end
			end
			return best, bd
		end
		local function cue(kind: string, pos: Vector3, more: any?)
			local d = more or {}
			d.cue, d.at = kind, C.v3t(pos)
			C.fxTo(inst, "redForest", d)
			table.insert(F.log, { t = os.clock(), cue = kind })
			for _, p in crew() do
				local r = rootOf(p)
				if r and flat(r.Position, pos) < 420 then
					F.felt[p] = os.clock()
				end
			end
		end
		-- (what the hardest difficulty anyone in here plays gives them to work with; Extreme gives nothing)
		function F.ease(): any
			local list = (sim.pack or {}).difficulties or {}
			for id, e in N.ease do
				if list[id] == inst.level then
					return e
				end
			end
			return if inst.level == nil then N.ease.normal else {}
		end
		local function say(line: string, tone: string?, who: string?)
			C.fxTo(inst, "story", { who = who or "", line = line, tone = tone or "info" })
		end
		F.say, F.cue = say, cue

		-- ── bodies ──
		local function live(): number
			local n = 0
			for _, m in room.monsters do
				if C.hpOf(m) > 0 then
					n += 1
				end
			end
			return n
		end
		F.live = live
		local function cap(): number
			return math.min(Red.CAP[3], Red.CAP[1] + Red.CAP[2] * math.max(0, F.party - 1))
		end
		F.cap = cap
		-- its own kind's fighter at this Gate's numbers
		local function body(kind: string, pos: Vector3, g: any, boss: string?): any?
			local def0 = Monsters.DEFS[kind]
			local ok, m = pcall(Npcs.spawnMonster, rank, pos, inst.incident, kind, true)
			if not ok or not m or not def0 then
				return nil
			end
			m.boss = boss ~= nil or nil
			if L.tuneMob then
				L.tuneMob(m, rank)
			end
			m.def = table.clone(m.def)
			local hpT = Monsters.RANK_HP[rank] * Scaling.RAID_HP[rank] * (if over then N.above.hp else 1) * (1 + N.crowd.hp * (F.party - 1))
			local dmgT = Monsters.RANK_DMG[rank] * Scaling.RAID_DMG[rank] * (if over then N.above.dmg else 1) * (1 + N.crowd.dmg * (F.party - 1))
			local hpK = hpT / Monsters.RANK_HP[def0.rank] * N.hp[rank]
			local dmgK = dmgT / Monsters.RANK_DMG[def0.rank] * N.dmg[rank]
			if boss then
				hpK = Monsters.RANK_HP[rank] / def0.hp * Scaling.BOSS.kind[2] * Scaling.RAID_HP[rank] * Scaling.BOSS.hp[rank] * Scaling.bossParty(F.party) * N.boss.hp[rank] * (if over then N.above.boss else 1)
				dmgK = Monsters.RANK_DMG[rank] / def0.dmg * 1.35 * Scaling.RAID_DMG[rank] * Scaling.BOSS.dmg[rank] * N.boss.dmg * (if over then N.above.dmg else 1)
			end
			-- (Scaling.RED_FOREST.ease: what their difficulty gives them, and no rank read stands out)
			local ease = F.ease()
			if boss then
				hpK *= ease.boss or 1
			else
				dmgK *= (ease.even or {})[reads] or 1
			end
			-- (High-Danger, and the hardest difficulty anyone in here plays)
			local foe = inst.foe or {}
			local soft = N.soft - 1 -- (Scaling.RED_FOREST.soft: dangerHp and dangerDmg hold the whole of it already)
			hpK *= C.dangerHp(inst) * (foe.hp or 1) ^ soft * (if boss then (foe.bossHp or 1) ^ N.soft else 1)
			dmgK *= C.dangerDmg(inst) * (foe.dmg or 1) ^ soft * (if boss then (foe.bossDmg or 1) ^ N.soft else 1)
			m.hum.MaxHealth = math.max(10, math.floor(m.hum.MaxHealth * hpK))
			m.hum.Health = m.hum.MaxHealth
			m.def.dmg *= dmgK
			m.rank = rank
			m.dungeon = inst.id
			m.ease = D.easeOf(inst) -- (Scaling.EASE: how much one blow may take, as in every Gate)
			m.home = pos
			m.guard = D.guardHit
			m.group = g
			m.formation = g.formation
			m.tactics = C.tactics and C.tactics[rank]
			m.wave = 0
			m.lastHp = m.hum.Health
			m.def.aggro = Red.SEE
			m.speed0 = m.hum.WalkSpeed
			table.insert(room.monsters, m)
			room.total += 1
			return m
		end
		F.body = body

		local function group(id: string, who: string, pos: Vector3, n: number, o2: any?): any
			local g = { id = id, who = who, pos = pos, home = pos, n = n, full = n, list = {}, up = false, t = 1, formation = setmetatable({ plain = true }, { __mode = "k" }), kinds = if who == "bear" then BEARS else ELVES }
			for k, v in o2 or {} do
				g[k] = v
			end
			F.groups[id] = g
			return g
		end
		F.group = group
		local function alert(g: any, prey: any, why: string, quiet: boolean?)
			local now = os.clock()
			local fresh = (g.alertUntil or 0) <= now
			g.alertUntil = now + 42
			g.prey = prey
			if fresh and not quiet then
				table.insert(F.log, { t = now, alert = g.id, why = why })
				cue(if g.who == "bear" then "roar" else "horn", g.pos + V(0, 6, 0))
				-- (the next ones hear it, and come after a while: one call, not a chain across the map)
				if why ~= "call" then
					for _, h in F.groups do
						if h ~= g and h.who == g.who and h.n > 0 and not h.fixed and (h.alertUntil or 0) <= now and flat(h.pos, g.pos) < 340 then
							h.hears, h.hearsWho = now + 7 + rng:NextNumber() * 4, prey
						end
					end
				end
			end
		end
		F.alert = alert
		-- it gets bodies: round its place, or down out of the trees
		local function rouse(g: any)
			local room2 = cap() - live()
			local n = math.min(g.n, room2)
			if n <= 0 then
				return
			end
			g.up = true
			for k = 1, n do
				local a, r = k * 2.4 + rng:NextNumber(), 5 + 5 * math.sqrt(k)
				local pos
				if g.spots then
					pos = g.spots[(k - 1) % #g.spots + 1]
				else
					local base = V(g.pos.X + math.cos(a) * r, 0, g.pos.Z + math.sin(a) * r)
					pos = onGround(base, 2)
					if math.abs(pos.Y - g.pos.Y) > 14 then
						pos = onGround(g.pos, 2)
					end
				end
				local m = body(g.kinds[(k - 1 + (g.t or 0)) % #g.kinds + 1], pos, g)
				if m then
					m.off = V(math.cos(a) * r, 0, math.sin(a) * r)
					m.stand = if g.spots then pos else nil
					table.insert(g.list, m)
				end
			end
			g.n = #g.list
		end
		local function lull(g: any)
			local n = 0
			for _, m in g.list do
				if C.hpOf(m) > 0 then
					n += 1
					m.gone = true
					local i = table.find(room.monsters, m)
					if i then
						table.remove(room.monsters, i)
					end
					pcall(Npcs.removeMonster, m)
				end
			end
			g.list, g.up, g.n = {}, false, n
		end

		-- ── what a monster does when its way is shut: it leaves the ground and lands by you ──
		local function close(m: any, root: any, prey: Vector3, now: number)
			if m.lookAt and now - m.lookAt < 1.1 then
				return
			end
			local was = m.lookPos
			m.lookAt, m.lookPos = now, root.Position
			local d = flat(prey, root.Position)
			if not was or flat(was, root.Position) > 2.5 or now < (m.busyUntil or 0) or m.stand or d < math.max(9, (m.def.reach or 6) + 3) and math.abs(prey.Y - root.Position.Y) < 9 or d > 150 then
				m.held = 0
				return
			end
			m.held = (m.held or 0) + 1
			if m.held < 3 then
				return
			end
			m.held = 0
			local dir = V(prey.X - root.Position.X, 0, prey.Z - root.Position.Z)
			dir = if dir.Magnitude > 0.1 then dir.Unit else V(0, 0, 1)
			local to = onGround(prey - dir * math.min(9, d * 0.5), 3)
			cue("leap", to, { quiet = true })
			pcall(function()
				m.model:PivotTo(CFrame.lookAt(to, V(prey.X, to.Y, prey.Z)))
			end)
			m.busyUntil = now + 0.7
			m.cool = math.max(m.cool or 0, now + 0.8)
		end

		-- ── trees ──
		local function fell(model: any, dir: Vector3)
			if F.trees[model] == nil then
				return
			end
			F.trees[model] = nil
			local base = model:FindFirstChild("Trunk")
			if not base then
				return
			end
			local foot = base.Position - V(0, base.Size.Y / 2, 0)
			local axis = V(dir.Z, 0, -dir.X)
			axis = if axis.Magnitude > 0.1 then axis.Unit else V(1, 0, 0)
			local turn = CFrame.new(foot) * CFrame.fromAxisAngle(axis, 1.45) * CFrame.new(-foot)
			for _, p in model:GetChildren() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanQuery = false, false
					pcall(function()
						TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = turn * p.CFrame }):Play()
					end)
				end
			end
			cue("tree", foot, { quiet = true })
			task.delay(16, function()
				pcall(model.Destroy, model)
			end)
		end
		local function snapNear(pos: Vector3, r: number, dir: Vector3): number
			local n = 0
			for model, p in F.trees do
				if flat(p, pos) < r then
					fell(model, dir)
					n += 1
				end
			end
			return n
		end
		F.snapNear = snapNear

		-- ── fires ──
		local function setFlame(flame: any, on: boolean, big: boolean?)
			flame.Transparency = if on then 0.1 else 1
			local l = flame:FindFirstChildOfClass("PointLight")
			if l then
				l.Brightness = if on then (if big then 3 else 2.4) else 0
			end
		end
		local function light(f: any, by: any?)
			local now = os.clock()
			f.lit = true
			f.untilT = now + (if f.shelter then 420 else 170)
			f.litAt = now
			setFlame(f.flame, true)
			if f.prompt then
				f.prompt.Enabled = false
			end
			cue("light", f.at)
			-- (the first time it is lit, it gives something back to everyone round it)
			local spark = F.ease().spark
			if spark and by and not f.given then
				f.given = true
				for _, p in crew() do
					local r, h = rootOf(p), p.Character:FindFirstChildOfClass("Humanoid")
					if r and h and flat(r.Position, f.at) < 22 then
						h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * spark)
					end
				end
			end
			-- (fire is the one thing they hate: whatever stands close reels)
			for _, m in room.monsters do
				local root = m.model.PrimaryPart
				if root and C.hpOf(m) > 0 and flat(root.Position, f.at) < 17 and not m.boss then
					m.busyUntil = math.max(m.busyUntil or 0, now + 2.4)
					m.cool = math.max(m.cool or 0, now + 2.4)
					local away = V(root.Position.X - f.at.X, 0, root.Position.Z - f.at.Z)
					away = if away.Magnitude > 0.1 then away.Unit else V(0, 0, 1)
					pcall(function()
						root.AssemblyLinearVelocity = away * 46 + V(0, 22, 0)
					end)
				end
			end
			-- (and it is seen)
			for _, g in F.groups do
				if by and g.n > 0 and not g.fixed and flat(g.pos, f.at) < 250 and (g.alertUntil or 0) <= now then
					g.hears, g.hearsWho = now + 14 + rng:NextNumber() * 10, by
					break
				end
			end
		end
		F.lightFire = light
		local function douse(f: any)
			f.lit = false
			setFlame(f.flame, false)
			if f.prompt then
				f.prompt.Enabled = true
			end
			cue("douse", f.at, { quiet = true })
		end
		local function prompt(host: any, verb: string, object: string, hold: number, reach: number, fn: (any) -> ()): any
			local pp = Instance.new("ProximityPrompt")
			pp.ActionText, pp.ObjectText, pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = verb, object, hold, reach, false
			pp.Parent = host
			local function use(player: any)
				local r = rootOf(player)
				if inst.done or not pp.Enabled or C.byPlayer[player] ~= inst or inst.players[player] ~= "in" or not r or (r.Position - host.Position).Magnitude > reach + 6 then
					return
				end
				fn(player)
			end
			pp.Triggered:Connect(use)
			return pp, use
		end
		local function lightBeacon()
			if F.beacon.lit then
				return
			end
			F.beacon.lit = true
			setFlame(F.beacon.flame, true, true)
			F.beacon.prompt.Enabled = false
			say("The beacon burns. No storm will put it out, and everything in the forest can see it.", "party")
			cue("beacon", F.beacon.at)
			for _, g in F.groups do
				if g.n > 0 and not g.fixed and flat(g.pos, F.beacon.at) < 420 then
					g.hears, g.hearsWho = os.clock() + 12 + rng:NextNumber() * 12, (nearest(F.beacon.at))
				end
			end
		end

		-- ── the lost ──
		local function takeIn(l: any, player: any)
			if l.state ~= "waiting" then
				return
			end
			l.state = "saved"
			F.saved += 1
			if l.prompt then
				l.prompt.Enabled = false
			end
			if l.ice then
				pcall(l.ice.Destroy, l.ice)
			end
			local r = l.r
			if r and r.model and r.model.Parent then
				local class = l.def[2]
				local cls = Npcs.dressAlly and Npcs.dressAlly(r, rank, class)
				local hp = math.floor((D.allyHp[rank] or 600) * ((cls and cls.hp) or 1))
				r.kind, r.fighter, r.dungeon, r.rank = "hunter", true, inst.id, rank
				r.hum.MaxHealth, r.hum.Health, r.hum.WalkSpeed = hp, hp * 0.6, 20
				r.ally = { name = l.def[1], rank = rank, class = class, hp = 0, maxHp = hp, rescued = true }
				r.hpNow, r.maxNow = r.hum.Health, hp
				r.model:SetAttribute("Captive", nil)
				r.model:SetAttribute("Ally", l.def[1])
				r.slot, r.row = (if F.saved % 2 == 0 then 1 else -1) * 5, math.floor((F.saved - 1) / 2) + 1
				inst.allies = inst.allies or {}
				table.insert(inst.allies, r)
				local i = inst.extras and table.find(inst.extras, r)
				if i then
					table.remove(inst.extras, i)
				end
			end
			inst.rescued = (inst.rescued or 0) + 1
			C.fxTo(inst, "rescued", { name = l.def[1], at = C.v3t(l.at) })
			say(l.def[4], "party", l.def[1])
			if L.progCount and player then
				pcall(L.progCount, player, "rescued", 1)
			end
		end
		local function lose(l: any)
			if l.state ~= "waiting" then
				return
			end
			l.state = "gone"
			F.gone += 1
			if l.prompt then
				l.prompt.Enabled = false
			end
			if l.r and l.r.model then
				pcall(function()
					l.r.hum.Health = 0
				end)
				task.delay(4, function()
					pcall(Npcs.removeResponder, l.r)
				end)
			end
			say(l.def[5], "danger")
			cue("howl", l.at)
		end
		F.takeIn, F.lose = takeIn, lose
		local function placeLost()
			for i, s in Ground.spots.lost do
				local d = Red.LOST[i]
				local pos = spot(s, 3)
				local l: any = { def = d, at = pos, state = "waiting", till = 0.42 + i * 0.07 }
				local ok, r = pcall(Npcs.responder, "hunter", pos, pos + V(0, 0, 10))
				if ok and r then
					r.kind, r.fighter = "captive", false
					r.hum.WalkSpeed = if d[3] == "panic" then 17 else 0
					r.model.Name = d[1]
					r.model:SetAttribute("Captive", d[1])
					l.r = r
					inst.extras = inst.extras or {}
					table.insert(inst.extras, r)
				end
				local host = Instance.new("Part")
				host.Name = "Lost"
				host.Anchored, host.CanCollide, host.CanTouch, host.CanQuery = true, false, false, false
				host.Size = V(5, 8, 5)
				host.CFrame = CFrame.new(pos + V(0, 0.6, 0))
				host.Color, host.Material = Color3.fromRGB(170, 226, 250), Enum.Material.Ice
				host.Transparency = if d[3] == "frozen" then 0.45 else 1
				host.Parent = inst.layout.model
				l.host = host
				l.ice = if d[3] == "frozen" then host else nil
				local verb = ({ frozen = "Break the ice", hurt = "Help them up", hiding = "Call them out", panic = "Calm them down", brave = "Stand with them" })[d[3]]
				l.prompt, l.use = prompt(host, verb, d[1], if d[3] == "frozen" then 2.2 else 1.2, 13, function(player)
					takeIn(l, player)
				end)
				table.insert(F.lost, l)
			end
		end

		-- ── the two ──
		local moves: any = {}
		local function wakeBoss(b: any)
			if b.state ~= "asleep" then
				return
			end
			local g = group("boss_" .. b.id, if b.id == "bear" then "bear" else "elf", b.at, 1, { fixed = true, boss = true })
			local m = body(b.kind, b.at + V(0, 3, 0), g, b.id)
			if not m then
				return
			end
			local now = os.clock()
			b.state, b.m, b.phase, b.nextAt = "awake", m, 1, now + 6
			g.up, g.list, g.n = true, { m }, 1
			g.alertUntil = math.huge
			pcall(function()
				m.model:ScaleTo(b.scale)
				m.model:SetAttribute("Boss", true)
				m.model:SetAttribute("BossName", b.name)
				m.model:SetAttribute("Kind", b.kind)
			end)
			m.def.aggro = 300
			m.def.reach = (m.def.reach or 6) * 1.5
			require(script.Parent.Footing).arm(m)
			m.inertUntil = now + 3.4
			m.busyUntil = now + 3.6
			m.cool = now + 4
			b.max = m.hum.MaxHealth
			for _, p in crew() do
				local w, r = L.walking[p], rootOf(p)
				if w and r and flat(r.Position, b.at) < 150 then
					w.invulnUntil = math.max(w.invulnUntil or 0, now + 3.4)
				end
			end
			b.view = { m = m, def = nil, id = "red_" .. b.id, name = b.name, title = b.title, phase = 1, phases = 2, nextPattern = math.huge, maxHp = math.floor(b.max), room = 1, kind = b.kind, startedAt = now }
			inst.boss = b.view
			C.cineTo(inst, { kind = "bossIntro", at = C.v3t(b.at), look = C.v3t(b.at + V(0, 0, 40)), title = b.name, sub = b.title, rank = rank, monster = b.kind, scale = b.scale, hold = 3.2, red = true })
			C.tell(inst)
		end
		F.wakeBoss = wakeBoss
		local function mark(b: any, shape: string, pos: Vector3, opts: any, after: number, k: number?)
			opts.source = "boss"
			C.telegraph(inst, shape, onGround(pos, 0.4), opts, after * (if b.angry then 0.9 else 1), b.m.def.dmg * N.boss.mark * (k or 1), b.m)
		end
		local function aim(b: any): (any, Vector3?)
			local root = b.m.model.PrimaryPart
			if not root then
				return nil, nil
			end
			local p, d = nearest(root.Position)
			return if d < 130 then p else nil, root.Position
		end
		local function dash(b: any, from: Vector3, dir: Vector3, len: number, after: number)
			b.m.busyUntil = os.clock() + after + 0.7
			task.delay(after, function()
				if inst.done or C.hpOf(b.m) <= 0 then
					return
				end
				local reach, stunned = len, false
				-- (the old bear breaks what stands in its way; the ward stones break it)
				if b.id == "bear" then
					for k = 1, 10 do
						local q = from + dir * (len * k / 10)
						snapNear(q, 12, dir)
						for _, st in F.stones do
							if flat(st, q) < 9 and not stunned then
								reach, stunned = len * k / 10 - 4, true
							end
						end
						if stunned then
							break
						end
					end
				end
				local to = onGround(from + dir * reach, 4)
				pcall(function()
					b.m.model:PivotTo(CFrame.lookAt(to, to + dir))
				end)
				cue("land", to, { quiet = true })
				if stunned then
					local now = os.clock()
					b.m.busyUntil, b.m.cool = now + 5.5, now + 5.5
					b.m.exposedUntil, b.m.exposeMult = now + 5.5, 1.6
					b.nextAt = now + 6.2
					b.stunned = (b.stunned or 0) + 1
					say("It ran into the old stone. Now!", "party")
					L.fx("stagger", { at = C.v3t(to) })
				end
			end)
		end
		moves.elf = {
			function(b: any, here: Vector3) -- a rain of spears: one on everybody, the rest where you'd step
				local list = crew()
				for i = 1, 4 + (if b.phase == 2 then 3 else 0) + #list do
					local r = list[i] and rootOf(list[i])
					local p2, _ = nearest(here)
					local c = r and r.Position or (rootOf(p2).Position + V(rng:NextNumber(-24, 24), 0, rng:NextNumber(-24, 24)))
					mark(b, "circle", c, { radius = 8 }, 1.05 + i * 0.12)
				end
			end,
			function(b: any, here: Vector3, prey: any) -- she runs the length of a lance, twice when she is hurt
				local r = rootOf(prey)
				local d = V(r.Position.X - here.X, 0, r.Position.Z - here.Z)
				d = if d.Magnitude > 1 then d.Unit else V(0, 0, 1)
				mark(b, "line", here, { dir = d, length = 58, width = 9 }, 0.95, 1.15)
				dash(b, here, d, 50, 0.95)
			end,
			function(b: any, here: Vector3, prey: any) -- WINTER'S MARK: out of the middle, then back into it
				local c = rootOf(prey).Position
				mark(b, "circle", c, { radius = 13 }, 1.15)
				mark(b, "ring", c, { radius = 30, inner = 13 }, 2.15)
			end,
			function(b: any, here: Vector3) -- her host: two of her own, made of ice
				if b.phase < 2 or live() >= cap() then
					return moves.elf[1](b, here)
				end
				local g = b.m.group
				for s = -1, 1, 2 do
					local m = body("ice_elf_sentinel", onGround(here + V(s * 12, 0, 6), 3), g)
					if m then
						m.hum.MaxHealth *= 0.35
						m.hum.Health = m.hum.MaxHealth
						m.def.aggro = 220
						m.summoned2 = true
						table.insert(g.list, m)
					end
				end
				mark(b, "ring", here, { radius = 34, inner = 12 }, 1.4)
			end,
		}
		moves.bear = {
			function(b: any, here: Vector3, prey: any) -- the charge: a long lane, everything in it goes down
				local r = rootOf(prey)
				local d = V(r.Position.X - here.X, 0, r.Position.Z - here.Z)
				d = if d.Magnitude > 1 then d.Unit else V(0, 0, 1)
				mark(b, "line", here, { dir = d, length = 82, width = 15 }, 1.2, 1.3)
				dash(b, here, d, 76, 1.2)
			end,
			function(b: any, here: Vector3) -- both paws: near it, then the ground itself
				mark(b, "circle", here, { radius = 17 }, 0.95)
				mark(b, "ring", here, { radius = 38, inner = 17 }, 1.75, 0.8)
			end,
			function(b: any, here: Vector3, prey: any)
				local r = rootOf(prey)
				local d = V(r.Position.X - here.X, 0, r.Position.Z - here.Z)
				d = if d.Magnitude > 1 then d.Unit else V(0, 0, 1)
				mark(b, "cone", here, { radius = 30, angle = 120, dir = d }, 0.8)
			end,
			function(b: any, here: Vector3) -- its roar brings the snow down off every tree
				if b.phase < 2 then
					return moves.bear[2](b, here)
				end
				cue("roar", here + V(0, 8, 0))
				for w = 0, 1 do
					for i = 1, 6 do
						local list = crew()
						local r = list[i] and rootOf(list[i])
						local p2 = nearest(here)
						local c = r and r.Position or (rootOf(p2).Position + V(rng:NextNumber(-34, 34), 0, rng:NextNumber(-34, 34)))
						mark(b, "circle", c, { radius = 10 }, 1.1 + w * 1.2 + i * 0.05)
					end
				end
			end,
		}
		local function downBoss(b: any)
			b.state = "down"
			b.downAt = os.clock()
			if inst.boss == b.view then
				inst.boss = nil
			end
			local other = if b.id == "elf" then F.bosses.bear else F.bosses.elf
			local where = b.m.model.PrimaryPart and b.m.model.PrimaryPart.Position or b.at
			C.rewardCrystals(inst, where, 4, onGround(where).Y)
			if other.state == "down" then
				return
			end
			if b.id == "elf" then
				say(b.name .. " is dead. Something very old, away in the west, starts to run.", "danger")
			else
				say(b.name .. " is dead. Every horn in the forest sounds at once.", "danger")
			end
			other.angry = true
			other.comes = os.clock() + 24
			wakeBoss(other)
			local m = other.m
			if m then
				m.def.dmg *= N.angry.dmg
				m.hum.WalkSpeed *= N.angry.speed
				m.baseSpeed = m.hum.WalkSpeed
			end
			cue(if other.id == "bear" then "roar" else "horn", other.at + V(0, 10, 0))
			C.tell(inst)
		end
		local function stepBoss(b: any, now: number)
			if b.state == "asleep" then
				local p, d = nearest(b.at)
				if p and d < 62 and math.abs(rootOf(p).Position.Y - b.at.Y) < 30 then
					wakeBoss(b)
				end
				return
			elseif b.state ~= "awake" then
				return
			end
			local m = b.m
			if C.hpOf(m) <= 0 then
				downBoss(b)
				return
			end
			local root = m.model.PrimaryPart
			if not root then
				return
			end
			local share = m.hum.Health / math.max(1, m.hum.MaxHealth)
			if share <= 0.5 and b.phase == 1 then
				b.phase, b.view.phase = 2, 2
				m.inertUntil = now + 1.4
				b.nextAt = now + 1.6
				say(if b.id == "elf" then "The snow stops falling around her. It is waiting." else "It stands up. It had not been standing up.", "danger")
				C.fxTo(inst, "bossPhase", { phase = 2, name = b.name, line = "" })
				if b.id == "bear" then
					m.hum.WalkSpeed *= 1.2
					m.baseSpeed = m.hum.WalkSpeed
					F.blizzard(now, 55)
				end
				C.tell(inst)
			end
			local prey, d = nearest(root.Position)
			if not prey then
				return
			end
			-- (whose bar the screen shows: the one that is close)
			if d < 170 then
				inst.boss = b.view
			elseif inst.boss == b.view and d > 210 then
				inst.boss = nil
			end
			if b.angry then
				m.home = rootOf(prey).Position
				-- (it comes to you, through the trees, however far that is)
				if d > 150 and now >= b.comes then
					b.comes = now + 9
					local a = rng:NextNumber() * 6.28
					local to = onGround(rootOf(prey).Position + V(math.cos(a) * 118, 0, math.sin(a) * 118), 4)
					pcall(function()
						m.model:PivotTo(CFrame.new(to))
					end)
					cue(if b.id == "bear" then "roar" else "horn", to + V(0, 8, 0))
				end
			elseif d > 175 then
				-- (you walked away: it goes home. What you took off it stays off)
				m.home = b.at
			else
				m.home = root.Position
			end
			if now >= b.nextAt and now >= (m.busyUntil or 0) and d < 120 then
				local list = moves[b.id]
				b.turn = (b.turn or 0) % #list + 1
				local p, here = aim(b)
				if p and here then
					m.busyUntil = now + 1.1
					list[b.turn](b, here, p)
				end
				b.nextAt = now + (if b.phase == 2 then 4.4 else 5.8) * (if b.angry then N.angry.pace else 1)
			end
			close(m, root, rootOf(prey).Position, now)
		end

		-- ── the weather ──
		function F.blizzard(now: number, secs: number)
			if (F.stormUntil or 0) < now then
				say("The wind turns. A blizzard: stay by a fire that has a roof, or keep moving.", "danger")
				cue("blizzard", F.middle or F.o)
			end
			F.stormUntil = math.max(F.stormUntil or 0, now + secs)
			F.douseAt = now + 7
		end

		-- ── the ground goes up while the Gate still looks like a Gate ──
		task.spawn(function()
			local mark2 = os.clock()
			local spent = 0
			local ok, err = pcall(function()
				land = Ground.land(function()
					if os.clock() - mark2 > 0.006 then
						spent += os.clock() - mark2
						task.wait()
						mark2 = os.clock()
					end
				end)
				local B = Land.builder(inst.layout.model, o, function()
					if os.clock() - mark2 > 0.007 then
						spent += os.clock() - mark2
						task.wait()
						mark2 = os.clock()
					end
				end)
				Ground.build(B)
				F.B = B
				F.parts, F.lights, F.spent = B.count, B.lights, spent
			end)
			if not ok then
				warn("[RedForest] the ground failed: " .. tostring(err))
				F.broken = true
				return
			end
			F.land = land
			F.stones = {}
			for _, p in inst.layout.model:GetDescendants() do
				if p.Name == "WardStone" then
					table.insert(F.stones, p.Position)
				end
			end
			for _, m in inst.layout.model:GetChildren() do
				if m.Name == "SnapPine" and m:FindFirstChild("Trunk") then
					F.trees[m] = m.Trunk.Position
				end
			end
			for i, f in Ground.spots.fires do
				local flame = F.B.flames[i]
				local fire: any = { at = flame.Position, flame = flame, lit = f[3] == true, shelter = f[4] == true, untilT = math.huge }
				fire.prompt, fire.use = prompt(flame, "Light the fire", "A dead campfire", 1.2, 13, function(player)
					light(fire, player)
				end)
				fire.prompt.Enabled = not fire.lit
				F.fires[i] = fire
			end
			F.beacon = { at = F.B.beacon.Position, flame = F.B.beacon, lit = false }
			F.beacon.prompt, F.beacon.use = prompt(F.B.beacon, "Light the beacon", "The old pyre", 2.5, 18, lightBeacon)
			F.bosses = {
				elf = { id = "elf", kind = "ice_elf_warchief", scale = 1.55, name = Red.NAMES.elf.name, title = Red.NAMES.elf.title, at = spot({ Ground.spots.camp[1], Ground.spots.camp[2] - 24 }), state = "asleep" },
				bear = { id = "bear", kind = "ice_bear_alpha", scale = 1.75, name = Red.NAMES.bear.name, title = Red.NAMES.bear.title, at = spot(Ground.spots.denIn), state = "asleep" },
			}
			F.ready = true
		end)

		-- ── it begins ──
		local function begin(now: number)
			F.stage = "wood"
			F.light = "wood"
			F.t0 = now
			F.minutes = N.minutes[rank]
			F.endsAt = now + F.minutes * 60
			inst.state = "fight"
			F.waveAt = now + 40
			F.storms = { 0.24, 0.55 }
			local front = inst.layout.model:FindFirstChild("HallFront")
			if front then
				front:Destroy()
			end
			C.fxTo(inst, "redForest", { cue = "open", at = C.v3t(o + V(0, 26, 643)) })
			for i, r in Ground.rounds do
				local pts = {}
				for _, q in ipairs(r) do
					table.insert(pts, spot(q))
				end
				-- (two bands on every round, half of it apart)
				local half = 1 + #pts // 2
				group("round" .. i, r.who, pts[1], if r.who == "bear" then 2 else 5, { route = pts, t = 1 })
				group("round" .. i .. "b", r.who, pts[half], if r.who == "bear" then 2 else 4, { route = pts, t = half })
			end
			local s = Ground.spots
			group("camp", "elf", spot({ s.camp[1], s.camp[2] + 30 }), 8, { fixed = true, ring = 30 })
			group("den", "bear", spot(s.den), 3, { fixed = true })
			group("ruins", "elf", spot(s.ruins), 5, { fixed = true })
			for i, d in s.dens do
				group("den" .. i, "bear", spot(d), 2, { fixed = true, t = i })
			end
			for i, st in s.stands do
				local x, z = land.settle(st[1], st[2], 7)
				group("stand" .. i, "elf", at(x, z), 1, { fixed = true, spots = { at(x, z, 28) }, kinds = { "ice_elf_archer" } })
			end
			placeLost()
			-- (what to do is on the plate at the right, and on the card of whoever is new here: not a third time)
			say("The door slams shut behind you.", "danger")
			task.delay(2.5, function()
				for player, life in inst.lifeRefs or {} do
					if not inst.done and inst.players[player] == "in" and life.flags and not life.flags.redforest then
						L.event:FireClient(player, { redGate = { title = "RED GATE", rules = if F.ease().mend then { Red.RULES[1], Red.RULES[2], Red.RULES[3], Red.MENDS } else Red.RULES } })
					end
				end
			end)
			C.tell(inst)
		end

		-- ── one hunt: they start out of sight, and they know where you are ──
		local function hunt(now: number, last: boolean?)
			local list = crew()
			if #list == 0 then
				return
			end
			F.wave += 1
			local prey = list[rng:NextInteger(1, #list)]
			local from = rootOf(prey).Position
			local w = F.wave
			local n = math.floor(3 + w * 0.45 + Scaling.redMore(F.ease().head or N.crowd.head, #list) + (if last then 1 else 0))
			local who = if w % 4 == 3 then "bear" else "elf"
			if who == "bear" then
				n = math.max(1, math.floor(n / 2.4))
			end
			for try = 1, 10 do
				local a = rng:NextNumber() * 6.28
				local p = V(from.X + math.cos(a) * 150, 0, from.Z + math.sin(a) * 150)
				local x, z = p.X - o.X, p.Z - o.Z
				if math.abs(x) < 660 and math.abs(z) < 660 and (land.isLand(x, z) and land.top(x, z) < 60 or try == 10) then
					local g = group("hunt" .. w, who, onGround(p), n, { hunt = true, t = w })
					local warn = if last then 0 else F.ease().warn or 5
					g.alertUntil, g.prey = now + 95 + warn, prey
					if not last then
						cue("hush", from)
					end
					g.hold = now + warn -- (the birds stop. Then they come)
					if warn > 6 then
						-- (and first one of them is heard: that is the side they come from)
						local dir = V(p.X - from.X, 0, p.Z - from.Z).Unit
						task.delay(3, function()
							if not inst.done then
								cue(if who == "bear" then "howl" else "horn", onGround(from + dir * 70, 3), { dir = C.v3t(dir), quiet = true })
							end
						end)
					end
					break
				end
			end
			table.insert(F.log, { t = now, hunt = w, n = n })
		end
		F.hunt = hunt

		local function detect(g: any, now: number)
			local see = Red.SEE * (if F.storm then 0.6 else 1)
			for _, m in g.list do
				local root = m.model.PrimaryPart
				if root and C.hpOf(m) > 0 then
					local p, d = nearest(root.Position)
					if p and (d < see * (if m.stand then 1.5 else 1) or m.hum.Health < m.hum.MaxHealth) and (d < 24 or Npcs.nav == nil or Npcs.nav.visible(root.Position + V(0, 2, 0), rootOf(p).Position)) then
						alert(g, p, "seen")
						return
					end
				end
			end
		end
		local function stepGroup(g: any, now: number, dt: number)
			-- (the dead leave it)
			for i = #g.list, 1, -1 do
				if C.hpOf(g.list[i]) <= 0 then
					table.remove(g.list, i)
					g.n = math.max(0, g.n - 1)
					F.kills += 1
				end
			end
			if g.boss then
				return
			end
			if g.n <= 0 then
				g.up = false
				if g.hunt then
					F.groups[g.id] = nil
				elseif g.route then
					-- (another round takes the path, after a while, from its far end)
					g.backAt = g.backAt or now + 75
					if now >= g.backAt and F.stage == "wood" then
						local far, fd = 1, -1
						for i, p in g.route do
							local _, d = nearest(p)
							if d < math.huge and d > fd then
								far, fd = i, d
							end
						end
						g.pos, g.t, g.n, g.backAt, g.alertUntil = g.route[far], far, g.full, nil, nil
					end
				end
				return
			end
			if g.hears and now >= g.hears then
				g.hears = nil
				if g.hearsWho and inst.players[g.hearsWho] == "in" then
					alert(g, g.hearsWho, "call")
				end
			end
			local hot = (g.alertUntil or 0) > now
			local prey = g.prey and inst.players[g.prey] == "in" and rootOf(g.prey) or nil
			if hot and not prey then
				local p = nearest(g.pos)
				g.prey = p
				prey = p and rootOf(p)
			end
			-- it moves, with or without a body
			if not g.fixed and now >= (g.hold or 0) then
				local to, pace = nil, 8
				if hot and prey then
					to, pace = prey.Position, 19
				elseif g.detour then
					to, pace = g.detour, 12
					if flat(g.pos, g.detour) < 14 then
						g.detour = nil
					end
				elseif g.route then
					to = g.route[g.t % #g.route + 1]
					if flat(g.pos, to) < 8 then
						g.t += 1
					end
				end
				if to and not (g.up and hot) then
					local d = V(to.X - g.pos.X, 0, to.Z - g.pos.Z)
					if d.Magnitude > 1 then
						g.pos = onGround(g.pos + d.Unit * math.min(d.Magnitude, pace * dt))
					end
				end
			end
			if g.up and hot and g.list[1] and g.list[1].model.PrimaryPart and not g.fixed then
				g.pos = onGround(g.list[1].model.PrimaryPart.Position)
			end
			local _, d = nearest(g.pos)
			if not g.up then
				if d < Red.NEAR and now >= (g.hold or 0) then
					rouse(g)
				end
				return
			elseif d > Red.FAR and not hot then
				lull(g)
				return
			end
			if not hot then
				detect(g, now)
			else
				local _, near = nearest(g.pos)
				if near < 120 and prey then
					g.alertUntil = math.max(g.alertUntil, now + 12)
				end
			end
			hot = (g.alertUntil or 0) > now
			for _, m in g.list do
				local root = m.model.PrimaryPart
				if root then
					m.def.aggro = if hot then 210 else Red.SEE * 0.7
					if m.stand then
						m.home = m.stand
						m.def.aggro = 95
						if flat(root.Position, m.stand) > 6 or root.Position.Y < m.stand.Y - 8 then
							pcall(function()
								m.model:PivotTo(CFrame.new(m.stand))
							end)
						end
					elseif hot and prey then
						m.home = prey.Position
						close(m, root, prey.Position, now)
						if g.who == "bear" and (m.model:GetAttribute("Charging") or root.AssemblyLinearVelocity.Magnitude > 26) then
							snapNear(root.Position, 8, root.CFrame.LookVector)
						end
					else
						m.home = onGround(g.pos + (m.off or V(0, 0, 0)), 2)
						if flat(root.Position, m.home) > 90 then
							pcall(function()
								m.model:PivotTo(CFrame.new(m.home + V(0, 3, 0)))
							end)
						end
					end
				end
			end
		end

		-- ── each Hunter: the cold, the edges, the places nothing can reach, the quiet ──
		local bridgeA, bridgeB = o + V(-262, 34, 282), o + V(-333, 34, 104)
		local function onBridge(p: Vector3): boolean
			local ab = bridgeB - bridgeA
			local t = math.clamp((p - bridgeA):Dot(ab) / ab:Dot(ab), 0, 1)
			return flat(p, bridgeA + ab * t) < 9 and math.abs(p.Y - bridgeA.Y) < 9
		end
		local function stepHunter(p: any, now: number, dt: number)
			local root = rootOf(p)
			local h = p.Character:FindFirstChildOfClass("Humanoid")
			local pos = root.Position
			local x, z = pos.X - o.X, pos.Z - o.Z
			local ground = floorAt(x, z)
			-- the edge of it: cliffs with a storm on them
			if math.abs(x) > 770 or math.abs(z) > 770 or pos.Y > o.Y + 150 or pos.Y < o.Y - 60 then
				local back = F.last[p] or at(Ground.spots.glade[1], Ground.spots.glade[2], 4)
				pcall(function()
					p.Character:PivotTo(CFrame.new(back + V(0, 2, 0)))
				end)
				L.event:FireClient(p, { fx = "story", who = "", line = "The storm on the cliffs throws you back.", tone = "danger" })
				return
			elseif math.abs(pos.Y - ground) < 7 and math.abs(x) < 740 and math.abs(z) < 740 and pos.Y < o.Y + 95 then
				F.last[p] = pos
			end
			-- the cold
			local by, roofed = nil, land.roofed(math.clamp(x, -800, 800), math.clamp(z, -800, 800)) and pos.Y < ground + 14
			for _, f in F.fires do
				if f.lit and flat(f.at, pos) < 17 and math.abs(f.at.Y - pos.Y) < 14 then
					by = f
				end
			end
			if not by and F.beacon.lit and flat(F.beacon.at, pos) < 58 then
				by = F.beacon
			end
			local moved = F.was and F.was[p] and flat(F.was[p], pos) / math.max(0.05, dt) or 0
			F.was = F.was or {}
			F.was[p] = pos
			local warm = F.warm[p] or 100
			local w = L.walking[p]
			-- (when they were last hit: a fire mends only who is out of the fight)
			F.lastHp, F.hitAt = F.lastHp or {}, F.hitAt or {}
			if h.Health < (F.lastHp[p] or 0) - 0.5 then
				F.hitAt[p] = now
			end
			if by then
				warm = math.min(100, warm + 100 / N.cold.fill * dt)
				local mend = F.ease().mend
				if mend and h.Health > 0 and h.Health < h.MaxHealth and now - (F.hitAt[p] or 0) >= 4 then
					h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * mend * dt)
				end
			else
				local rec = inst.recs and inst.recs[p]
				local fought = rec and rec.dealt or inst.dealt
				if fought ~= (F.fought and F.fought[p]) then
					F.fought = F.fought or {}
					F.fought[p] = fought
					F.warmth = F.warmth or {}
					F.warmth[p] = now + 5
				end
				local k = (if F.storm and not roofed then 2 else 1) * (if roofed then 0.5 else 1) * (if moved > 9 then 0.65 else 1) * (if F.warmth and (F.warmth[p] or 0) > now then 0.45 else 1)
				warm = math.max(0, warm - 100 / N.cold.empty * k * dt)
			end
			F.warm[p] = warm
			if math.abs((p.Character:GetAttribute("Warmth") or -9) - warm) >= 1 or warm == 0 then
				p.Character:SetAttribute("Warmth", math.floor(warm))
			end
			if warm <= 0 and h.Health > h.MaxHealth * N.cold.least and not (w and (w.invulnUntil or 0) > now) then
				h.Health = math.max(h.MaxHealth * N.cold.least, h.Health - h.MaxHealth * N.cold.hurt * dt)
			end
			F.lastHp[p] = h.Health
			-- where nothing can walk
			local high = (pos.Y - ground > 9 or ground > o.Y + 70) and not onBridge(pos)
			if high then
				F.perch[p] = F.perch[p] or { since = now, nextAt = now + 5, k = 1 }
				local q = F.perch[p]
				if now >= q.nextAt then
					if q.k == 1 then
						L.event:FireClient(p, { fx = "story", who = "", line = "They have seen you up there.", tone = "danger" })
					end
					q.nextAt = now + math.max(1.6, 3.4 - q.k * 0.3)
					q.k += 1
					local dmg = Monsters.RANK_DMG[rank] * Scaling.RAID_DMG[rank] * N.dmg[rank] * (1.2 + 0.35 * q.k)
					C.telegraph(inst, "circle", V(pos.X, pos.Y - 3, pos.Z), { radius = 13, source = "hazard" }, 0.95, dmg, nil)
					cue("arrows", pos + V(0, 20, 0), { quiet = true })
					F.shots = (F.shots or 0) + 1
				end
			elseif F.perch[p] and now - F.perch[p].since > 1 then
				F.perch[p] = nil
			end
			-- staying in one place: somebody comes to look
			local st = F.still[p]
			if not st or flat(st.at, pos) > 45 then
				F.still[p] = { at = pos, since = now, nextAt = now + 45 }
			elseif now >= st.nextAt then
				st.nextAt = now + 38
				local best, bd = nil, math.huge
				for _, g in F.groups do
					if g.n > 0 and not g.fixed and (g.alertUntil or 0) <= now then
						local d = flat(g.pos, pos)
						if d < bd then
							best, bd = g, d
						end
					end
				end
				if best then
					alert(best, p, "tracks")
				else
					hunt(now)
				end
			end
			-- and never quiet for long
			local seen = math.huge
			for _, m in room.monsters do
				local r = m.model.PrimaryPart
				if r and C.hpOf(m) > 0 then
					seen = math.min(seen, flat(r.Position, pos))
				end
			end
			if seen < 95 then
				F.felt[p], F.met[p] = now, now
			end
			if now - (F.felt[p] or 0) > Red.QUIET then
				local best, bd = nil, math.huge
				for _, g in F.groups do
					if g.n > 0 and g.id ~= "camp" then
						local d = flat(g.pos, pos)
						if d < bd then
							best, bd = g, d
						end
					end
				end
				local toward = if best and bd > 1 then V(best.pos.X - pos.X, 0, best.pos.Z - pos.Z).Unit else V(0, 0, -1)
				F.odd = (F.odd or 0) + 1
				if now - (F.met[p] or F.t0) > 40 and best and not best.fixed and (best.alertUntil or 0) <= now then
					alert(best, p, "tracks")
				else
					-- (a sound where they are; tracks in the snow that lead there; and they drift your way)
					cue(({ "howl", "snap", "steps" })[F.odd % 3 + 1], onGround(pos + toward * math.min(70, bd * 0.6), 3), { dir = C.v3t(toward) })
					if best and not best.fixed then
						best.detour = onGround(pos + toward * 70)
					end
				end
				F.felt[p] = now
			end
		end

		-- ── the end ──
		local function flagLives(outcome: string, both: boolean)
			local n = 0
			for _, st in inst.players do
				n += if st == "in" or st == "down" then 1 else 0
			end
			for player, st in inst.players do
				local life = inst.lifeRefs and inst.lifeRefs[player]
				if life and life.flags and (st == "in" or st == "down") then
					local f = life.flags
					f.redforest = (tonumber(f.redforest) or 0) + 1
					if outcome == "won" then
						f[if both then "redforest_both" else "redforest_survived"] = true
						if n <= 1 and F.party <= 1 and F.saved == 0 then
							f.redforest_alone = true
						end
					end
					if F.saved > 0 then
						f.redforest_saved = (tonumber(f.redforest_saved) or 0) + F.saved
					end
					if F.gone > 0 then
						f.redforest_lost = (tonumber(f.redforest_lost) or 0) + F.gone
					end
					life.redSeat = nil
				end
			end
		end
		local function over(both: boolean)
			if inst.done then
				return
			end
			F.stage, F.light = "done", "dawn"
			F.both = both
			F.share = if both then nil else N.pay
			-- (the results plate's grade: both bosses against the clock; held out is held out. A long night
			-- takes more out of you than two halls do)
			inst.gradeBy = { par = N.minutes[rank] * 60 * 0.6, held = if both then nil else 0.7, long = 2.5, key = "red" }
			local pos = nil
			for _, p in crew() do
				pos = rootOf(p).Position
				break
			end
			pos = onGround(pos or F.o + V(0, 0, 556), 1)
			room.layout.center, room.layout.near, room.layout.floorY = pos, pos + V(0, 0, 24), pos.Y - 1
			for _, l in F.lost do
				if l.state == "waiting" then
					-- (whoever is still out there walks out behind you)
					l.state = "out"
				end
			end
			flagLives("won", both)
			cue("dawn", pos)
			say(if both then "Both of them are dead. The red goes out of the sky, and the forest is only a forest." else "The horns stop. You lived. In the east the sky turns gray, and there is a Gate in it.", "party")
			pcall(C.spawnChest, inst, onGround(pos + V(10, 0, -6)), onGround(pos + V(10, 0, -6)).Y, true, if both then "red" else nil)
			C.rewardCrystals(inst, pos, if both then 6 else 3, onGround(pos).Y)
			C.finish(inst, "won")
		end
		F.over = over

		-- ── four times a second ──
		function F.step(now: number, dt: number)
			-- a forest that could not be built, or that has nobody left to come back to it
			if F.broken then
				api.release(inst, "The Gate would not hold its shape. You are back in the street, and nothing is lost.")
				return
			end
			local list = crew()
			if F.stage == "turn" then
				F.party = math.max(F.party, #list) -- (who came in, counted once: nobody's fall or leaving changes what is out there)
			end
			for key, seat in F.seats do
				if now >= seat.till then
					F.seats[key] = nil
					api.judge(seat, "gone")
				end
			end
			if F.stage == "turn" then
				-- (as any other Gate; then the light turns)
				if now - F.born > Red.TURN * 0.55 and not F.light then
					F.light = "turn"
					if inst.portal then
						inst.portal:Destroy()
						inst.portal = nil
					end
					C.fxTo(inst, "sealed", { at = C.v3t(inst.layout.entry.Position) })
					C.fxTo(inst, "redForest", { cue = "turn", at = C.v3t(inst.layout.entry.Position) })
					C.tell(inst)
				end
				if F.ready and now - F.born > Red.TURN then
					begin(now)
				elseif now - F.born > 40 then
					F.broken = true
				end
				return
			end
			if #list == 0 then
				local waiting, down = next(F.seats) ~= nil, false
				for _, st in inst.players do
					down = down or st == "down"
				end
				if not waiting and not down then
					C.finish(inst, "lost")
				end
				return
			end
			F.middle = rootOf(list[1]).Position
			-- the dead, as in any Gate
			for _, m in table.clone(room.monsters) do
				if not m.fallen and C.hpOf(m) <= 0 then
					m.fallen = true
					local r = m.model.PrimaryPart
					if r then
						L.fx("kill", { at = C.v3t(r.Position), rank = m.rank, kind = m.kind })
						if L.dropCrystal and not m.summoned2 and math.random() < (if m.boss then 1 else 0.045) then
							L.dropCrystal(r.Position, math.min(6, m.rank), onGround(r.Position).Y, inst.id, if m.boss then "boss" else nil)
						end
					end
					task.delay(0.8, function()
						pcall(Npcs.removeMonster, m)
						local i = table.find(room.monsters, m)
						if i then
							table.remove(room.monsters, i)
						end
					end)
				end
			end
			-- the weather
			local part = 1 - (F.endsAt - now) / (F.minutes * 60)
			if F.storms[1] and part >= F.storms[1] then
				table.remove(F.storms, 1)
				F.blizzard(now, 70)
			end
			F.storm = (F.stormUntil or 0) > now
			if F.douseAt and now >= F.douseAt then
				F.douseAt = nil
				for _, f in F.fires do
					if f.lit and not f.shelter then
						douse(f)
					end
				end
			end
			for _, f in F.fires do
				if f.lit and now >= f.untilT then
					douse(f)
				end
			end
			for _, l in F.lost do
				if l.state == "waiting" then
					if part > l.till then
						lose(l)
					elseif l.def[3] == "panic" and l.r and l.r.model.PrimaryPart and now >= (l.runAt or 0) then
						-- (he runs from you; reach him and he stops)
						local me = l.r.model.PrimaryPart.Position
						local p, d = nearest(me)
						l.runAt = now + 1.4
						if p and d < 60 and d > 12 then
							local away = V(me.X - rootOf(p).Position.X, 0, me.Z - rootOf(p).Position.Z).Unit
							local to = onGround(me + (away + V(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-0.8, 0.8))) * 20)
							if flat(to, l.at) < 90 then
								l.r.hum:MoveTo(to)
							end
						end
						l.host.CFrame = CFrame.new(me)
					end
				end
			end
			for id, g in F.groups do
				local ok, err = pcall(stepGroup, g, now, dt)
				if not ok and not F.warned then
					F.warned = true
					warn("[RedForest] " .. tostring(id) .. ": " .. tostring(err))
				end
			end
			for _, b in F.bosses do
				stepBoss(b, now)
			end
			if F.bosses.elf.state == "down" and F.bosses.bear.state == "down" then
				over(true)
				return
			end
			for _, p in list do
				stepHunter(p, now, dt)
			end
			-- the hunts, and the last stand
			local left = F.endsAt - now
			if left <= Red.LAST and F.stage == "wood" then
				F.stage = "last"
				F.waveAt = now + 4
				say("LAST STAND. They have all stopped looking for you. They know.", "danger")
				cue("horn", F.middle + V(0, 20, 0))
				for _, g in F.groups do
					if not g.fixed and g.n > 0 then
						g.hears, g.hearsWho = now + 2 + rng:NextNumber() * 20, list[rng:NextInteger(1, #list)]
					end
				end
			end
			F.light = if F.stage == "last" then "last" elseif F.storm then "blizzard" else "wood"
			if now >= F.waveAt then
				hunt(now, F.stage == "last")
				F.waveAt = now + (if F.stage == "last" then 15 else math.max(44, 82 - F.wave * 3.4) * Scaling.redGap(F.ease(), reads))
			end
			if left <= 0 then
				over(false)
				return
			end
			if now - (F.toldAt or 0) >= 1 then
				F.toldAt = now
				C.tell(inst)
			end
		end
		function F.entryOf(player: any): CFrame
			local seat = F.back and F.back[player]
			if seat then
				F.back[player] = nil
				inst.safe = inst.safe or {}
				inst.safe[player] = onGround(seat)
				return CFrame.new(seat + V(0, 4, 0))
			end
			return inst.layout.entry
		end
	end

	-- ── what the screen says: one line ──
	function api.view(inst: any, player: any, out: any)
		local F = inst.forest
		out.theme = "redforest"
		out.light = F.light
		-- (until its light turns it is a Gate like any other, on the screen too)
		out.kind = if F.light then "red" else "raid"
		out.exitLocked = not inst.done and F.light ~= nil
		out.place = if F.light then "The Red Forest" else out.place
		if F.stage == "turn" then
			if F.light then
				out.objective = "The way back is gone."
			end
			return
		end
		if inst.done then
			return
		end
		local left = math.max(0, math.ceil(F.endsAt - os.clock()))
		local function done(b: any): number
			return if b.state == "down" then 1 else 0
		end
		local dead = done(F.bosses.elf) + done(F.bosses.bear)
		local time = string.format("%d:%02d", left // 60, left % 60)
		if F.stage == "last" then
			out.objective = string.format("LAST STAND: stay alive %s  OR  kill both bosses %d/2", time, dead)
		else
			out.objective = string.format("Two ways out: stay alive %s  OR  kill both bosses %d/2", time, dead)
		end
		out.twists = nil
		out.room = nil
		out.forest = { left = left, storm = F.storm or nil, last = F.stage == "last" or nil, elf = done(F.bosses.elf), bear = done(F.bosses.bear), saved = F.saved, beacon = F.beacon.lit or nil }
	end

	-- ── a seat: who left the server, and may come back ──
	local function stamp(inst: any, life: any)
		inst.forest.key = inst.forest.key or game:GetService("HttpService"):GenerateGUID(false)
		life.redSeat = { job = tostring(game.JobId), inst = inst.id, key = inst.forest.key, untilT = 0 }
	end
	api.stamp = stamp
	local function store(): any
		return game:GetService("MemoryStoreService"):GetHashMap("BLRedFall1")
	end
	-- this server says how it ended for somebody who did not come back in time
	function api.judge(seat: any, _why: string)
		if closing then
			return
		end
		local id = seat.key .. ":" .. tostring(seat.user)
		api.verdicts[id] = true
		task.spawn(function()
			pcall(function()
				store():SetAsync(id, 1, 30 * 86400)
			end)
		end)
	end
	local function fellAt(id: string): boolean
		if api.verdicts[id] then
			return true
		end
		local ok, v = pcall(function()
			return store():GetAsync(id)
		end)
		return ok and v ~= nil
	end
	function api.drop(player: any, inst: any): boolean
		local F = inst.forest
		if inst.done or F.stage == "done" then
			return false
		end
		local life = inst.lifeRefs and inst.lifeRefs[player]
		local st = inst.players[player]
		inst.players[player] = nil
		if not life or not life.alive then
			return true
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local seat = { user = player.UserId, key = F.key, till = os.clock() + Red.SEAT, pos = F.last[player] or (root and root.Position), life = life, host = inst.host == player, warm = F.warm[player] }
		life.redSeat = { job = tostring(game.JobId), inst = inst.id, key = F.key, untilT = os.time() + Red.SEAT }
		pcall(C.unmark, inst, player)
		if st == "down" then
			-- (down in the snow, and gone: nobody can help up who isn't there)
			api.judge(seat, "down")
		else
			F.seats[player.UserId] = seat
			F.say(string.format("%s is gone. Three minutes, and the forest keeps them.", player.DisplayName or player.Name), "danger")
		end
		return true
	end
	-- out of it, alive, nothing lost and nothing won
	local function letGo(player: any, session: any, life: any, line: string)
		life.redSeat = nil
		if life.battle then
			pcall(S.Engine.Battle.finish, sim, life, {}, "fled")
			life.battle, life.battleDone = nil, nil
		end
		life.battleWith = nil
		local res = S.lifeResponse(session, sim.newReport())
		res.toast = line
		res.applyAll = true
		S.pushTo(player, res)
	end
	api.letGo = letGo
	function api.release(inst: any, line: string)
		for player in table.clone(inst.players) do
			local session = S.sessions[player]
			local life = inst.lifeRefs and inst.lifeRefs[player]
			if session and life then
				letGo(player, session, life, line)
			end
		end
		inst.battle = inst.hostLife and inst.hostLife.battle
		D.abandon(inst)
	end
	-- a life that has a seat somewhere goes to a Gate: nil (nothing to do with us), false (not yet), or its forest
	function api.enter(player: any, session: any, life: any): any
		local s = life.redSeat
		if not s then
			return nil
		end
		local inst = s.job == tostring(game.JobId) and C.instances[s.inst] or nil
		local F = inst and inst.forest
		local seat = F and F.key == s.key and F.seats[player.UserId]
		if not seat or inst.done then
			return if C.byPlayer[player] then nil else false
		end
		F.seats[player.UserId] = nil
		if s.battle then
			life.battle, life.battleWith, s.battle, s.with = s.battle, s.with, nil, nil
		end
		if seat.host then
			life.battle = life.battle or inst.battle
			inst.host, inst.hostLife, inst.battle = player, life, life.battle
		end
		F.warm[player] = math.max(40, seat.warm or 60)
		F.back = F.back or {}
		F.back[player] = seat.pos
		s.untilT = 0
		task.defer(function()
			F.say(string.format("%s is back.", player.DisplayName or player.Name), "party")
		end)
		return inst
	end
	-- every second: who has just come onto this server with a seat somewhere
	local nextLook = 0
	function api.watch(now: number)
		if now < nextLook then
			return
		end
		nextLook = now + 1
		for player, session in S.sessions do
			local life = session.openingFinished and session.profile and session.profile.Data and session.profile.Data.life
			local s = life and life.redSeat
			if s and not life.alive then
				life.redSeat = nil
			elseif s and not C.byPlayer[player] and not session.redAsk then
				session.redAsk = true
				task.spawn(function()
					local ok, err = pcall(function()
						local mine = s.job == tostring(game.JobId) and C.instances[s.inst]
						local F = mine and mine.forest
						if F and not mine.done and F.key == s.key and F.seats[player.UserId] then
							D.enter(player, session)
						elseif fellAt(s.key .. ":" .. tostring(player.UserId)) then
							life.redSeat = nil
							life.battle, life.battleWith = nil, nil
							local report = sim.newReport()
							local cause = "Left behind inside a Red Gate"
							if HW and HW.fellInFight then
								HW.fellInFight(sim, life, report, { rank = 0, where = "a Red Gate", inGate = true, cause = cause, how = "You left a Red Gate the only way it allows. Three minutes went by, and nobody walked back in with your name." })
							else
								sim:kill(life, report, cause)
							end
							if type(life.clears) == "table" then
								life.clears.streak = 0
							end
							if life.alive then
								-- (another life to spend: Easy)
								local res = S.lifeResponse(session, report)
								res.toast = "You got back up. This was one of your lives."
								S.pushTo(player, res)
							else
								L.fell(player, session, report, "dungeon")
							end
						elseif s.job ~= tostring(game.JobId) and os.time() < (s.untilT or 0) + 15 then
							-- (their forest may still stand, on the server they left)
							-- (they aren't held by a fight on another server meanwhile: it is kept with the seat)
							if life.battle then
								s.battle, s.with = life.battle, life.battleWith
								life.battle, life.battleWith = nil, nil
							end
							if not s.told then
								s.told = true
								L.event:FireClient(player, { redBack = { left = math.max(0, s.untilT - os.time()) } })
							end
							task.wait(3)
						else
							letGo(player, session, life, "The Red Gate is gone, and you are not in it. You're back in the street with everything you had.")
						end
					end)
					if not ok then
						warn("[RedForest] a seat: " .. tostring(err))
						life.redSeat = nil
					end
					session.redAsk = nil
				end)
			end
		end
	end
	-- "go back": to the server they left, by their own yes
	function api.goBack(player: any, session: any): any
		local life = session.profile and session.profile.Data and session.profile.Data.life
		local s = life and life.redSeat
		if not s or s.job == tostring(game.JobId) or os.time() > (s.untilT or 0) then
			return { ok = false, error = "It's too late to go back." }
		end
		local ok, err = pcall(function()
			game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, s.job, player)
		end)
		return { ok = ok, error = if ok then nil else "The way back didn't open. Try once more.", toast = if err then nil else "Going back in." }
	end

	if S.handlers then
		function S.handlers.hwRedBack(player: any, session: any)
			return api.goBack(player, session)
		end
	end

	-- ── tests and the mod menu ──
	function api.skip(inst: any, what: string): string
		local F = inst and inst.forest
		if not F or F.stage == "turn" or inst.done then
			return "The forest isn't open yet."
		end
		local now = os.clock()
		if what == "last" then
			F.endsAt = math.min(F.endsAt, now + Red.LAST)
			return "The last stand."
		elseif what == "blizzard" then
			F.blizzard(now, 60)
			return "A blizzard."
		elseif what == "out" then
			F.over(false)
			return "Survived."
		elseif what == "both" then
			F.over(true)
			return "Both of them are down."
		elseif F.bosses[what] then
			local b = F.bosses[what]
			for _, p in C.standing(inst) do
				local w = L.walking[p]
				if w then
					w.invulnUntil = now + 5
				end
				pcall(function()
					p.Character:PivotTo(CFrame.new(F.onGround(b.at + V(if what == "bear" then 40 else 0, 0, if what == "bear" then 0 else 40), 4)))
				end)
			end
			F.wakeBoss(b)
			return b.name
		end
		return "last, elf, bear, blizzard, out or both"
	end
	return api
end

return Red
