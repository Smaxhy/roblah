--[[
	WHAT YOU BEAT GETS UP AND FIGHTS FOR YOU, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/Graves has the
	rules and the numbers; this is the Gravecaller's army: the echoes the fallen leave, the raising, how
	the raised fight, follow and fall, and the great ones that are kept for good.

		local U = Risen.install(PW, H, L, T, R)    (server/HunterLive/Reigns calls it; it is PW.risen)
		U.fell(m)                                  a monster fell: who is near and can raise it?
		U.raise(player, o?) -> n                   every echo in reach stands up (o.from, o.reach)
		U.list(player, n?) -> { r }                those standing now, the nearest first
		U.order(player, m, seconds, haste?)        all of them go for that one
		U.gather(player, at, radius) -> { r }      they come up out of the ground round a place
		U.sink(r, seconds)                         one goes down, and stands up again after that long
		U.call(player, kind, n, seconds) -> { r }  nameless ones, for a while
		U.whole(player, haste?, seconds?) -> n     all of them whole again, those that fell as well
		U.struck(r, amount, by)                    a blow on one of them
		U.inside(dungeon, great?) -> { r }         those in a Gate, for its boss and its marked ground
		U.near(pos, radius) -> { victim }          for the monsters: whom they can strike there

	A raised one is a monster's record with no place in Npcs.monsters: its body and its attacks are the
	kind's own (Hunter/Monsters, MonsterAI.step), only `targets` and `onHit` are ours, so whatever a
	monster can do to you, it does to them. It is never in anybody's way (its own collision group),
	nobody can target it, and it is never lost: too far off, in another room or stuck, it goes into the
	ground and comes up beside its Hunter. In the streets they are only there while there is a fight.

	Cost: one look at the foes a second quarter a Hunter, one MonsterAI.step a body; Graves.BODIES
	bodies on a whole server at most; a body that falls is kept for the next of its kind.
]]
local Risen = {}

local STEP = 0.25
local V = Vector3.new
Risen.GROUP = "Raised"

-- how they are led
Risen.TUNE = {
	sight = 58, -- they go for foes this near their Hunter
	leash = 78, -- further off than this, they come up beside them again
	storey = 13, -- (or that much higher or lower for a moment)
	apart = 7, -- a foe that has one of them already seems this much further off
	hold = 3, -- a foe one of them strikes stays with it this long
	holdBoss = 2.5, holdEvery = 11, -- (a boss only a great one can hold, and only now and then)
	idle = 9, -- in the streets they go down again this long after the last foe
	again = 3, -- the Vigil: up again after this
	pool = 10, -- bodies kept for later
	stuck = 2.6,
	lead = 26, -- how fast they run after you
	charge = 30, -- and at a foe further off than `chargeFrom`
	chargeFrom = 14,
}

local made: boolean? = nil
local function group(): boolean
	if made == nil then
		made = pcall(function()
			local P = game:GetService("PhysicsService")
			local Steady = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Steady")) :: any
			Steady.groups()
			P:RegisterCollisionGroup(Risen.GROUP)
			P:CollisionGroupSetCollidable(Risen.GROUP, Risen.GROUP, false)
			P:CollisionGroupSetCollidable(Risen.GROUP, Steady.GROUP, false)
			P:CollisionGroupSetCollidable(Risen.GROUP, Steady.SOLID, false)
			P:CollisionGroupSetCollidable(Risen.GROUP, Steady.PEOPLE, false)
		end)
	end
	return made == true
end

function Risen.install(PW: any, H: any, L: any, T: any, R: any): any
	local Hunter = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter")
	local Graves = require(Hunter:WaitForChild("Graves")) :: any
	local Monsters = require(Hunter:WaitForChild("Monsters")) :: any
	local Abilities = require(Hunter:WaitForChild("Abilities")) :: any
	local Npcs = require(script.Parent:WaitForChild("Npcs")) :: any
	local MonsterAI = Npcs.MonsterAI
	local BossLooks: any = nil
	pcall(function()
		BossLooks = require(Hunter:WaitForChild("BossLooks"))
	end)
	local TUNE = Risen.TUNE
	local U: any = { Graves = Graves, count = { built = 0, reused = 0, moved = 0, stuck = 0 } }
	local states: { [any]: any } = {}
	local pool: { any } = {}
	local serial = 0
	local bodies = 0
	local clock = { now = os.clock() }
	local v3t = T.v3t
	local flat = function(v: Vector3): Vector3
		return V(v.X, 0, v.Z)
	end

	-- ── who can ──
	local function able(player: any): (any, number, number, boolean)
		local up = L.up()
		if up and not up.risen then
			up.risen = function(): any -- (server/HunterLive/Upgrades asks it for the key and the window)
				return U
			end
		end
		local session = L.sessions[player]
		if not up or not session then
			return nil, 0, 0, false
		end
		local path = up.crowns and up.crowns.path(session)
		local sub = path or up.subOf(session)
		if sub ~= Graves.SUB then
			return nil, 0, 0, false
		end
		local ch = player.Character
		local rank = math.clamp(tonumber(ch and ch:GetAttribute("Rank")) or 1, 1, 6)
		local tier = up.tierOf(session)
		return session, rank, tier, tier >= 3
	end
	U.able = able
	local function record(session: any): any
		local P = L.prog and L.prog()
		return if P and P.stateOf then P.stateOf(session) else nil
	end
	-- the kept ones (made the first time something is kept)
	local function kept(session: any, make: boolean?): any
		local rec = record(session)
		if not rec then
			return nil
		end
		if not rec.graves and make then
			rec.graves = { list = {}, walk = nil }
		end
		return rec.graves
	end
	U.kept = kept
	local function body(player: any): (any, any, any)
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not h or not root or h.Health <= 0 then
			return nil, nil, nil
		end
		return ch, h, root
	end
	local function up_(r: any): boolean
		return r.shown == true and not r.fallen
	end
	local function posOf(r: any): Vector3?
		local p = r.model and r.model.PrimaryPart
		return if p and r.shown then p.Position else nil
	end
	U.posOf = posOf

	-- ── a body ──
	local GLOW = Color3.fromRGB(table.unpack(Graves.COLOR))
	local MonsterKit = require(Hunter:WaitForChild("MonsterKit")) :: any
	local function dye(model: any)
		-- (what has a mesh of its own is dyed on each client: Hunter/MonsterKit "risen". Its blocks here)
		model:SetAttribute("MonsterTint", "risen")
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CollisionGroup = Risen.GROUP
				if d.Transparency < 0.95 then
					local c = d.Color
					local t = MonsterKit.risen({ c.R * 255, c.G * 255, c.B * 255 }, if d.Material == Enum.Material.Neon then "glow" else nil)
					d.Color = Color3.fromRGB(t[1], t[2], t[3])
				end
			elseif d:IsA("PointLight") then
				d.Color, d.Brightness = GLOW, 1
			end
		end
	end
	local function scaleOf(e: any): number
		local def = Monsters.DEFS[e.k]
		return math.min(tonumber(e.s) or 1, math.max(0.6, Graves.TALL / math.max(0.4, def and def.size or 1)))
	end
	local function build(e: any): any
		local key = e.k .. "|" .. tostring(e.l) .. "|" .. string.format("%.2f", scaleOf(e))
		for i = #pool, 1, -1 do
			local o = pool[i]
			if o.key == key then
				table.remove(pool, i)
				U.count.reused += 1
				return o
			end
		end
		U.count.built += 1
		local model, hum = Monsters.build(e.k)
		model.Name = "Raised"
		hum.DisplayName = ""
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		end)
		local s = scaleOf(e)
		if math.abs(s - 1) > 0.02 then
			model:ScaleTo(s)
		end
		if e.l and BossLooks then
			pcall(BossLooks.apply, model, e.l, { rank = e.r, mid = e.g == 1 })
		end
		dye(model)
		return { key = key, model = model, hum = hum, speed = hum.WalkSpeed, size = (Monsters.DEFS[e.k].size or 1) * s }
	end
	local function park(r: any)
		-- (its body goes back for the next of its kind; its record may live on)
		local b = r.body
		if not b then
			return
		end
		r.body, r.shown = nil, false
		bodies -= 1
		if r.footing then
			r.footing.part:Destroy()
			r.footing = nil
			local root = b.model.PrimaryPart
			if root then
				root.CanCollide = true
			end
		end
		b.model.Parent = nil
		for _, a in { "RisenBy", "RisenAt", "Great", "Charging", "Warded", "Enraged", "Empowered", "Disguised", "BlowTime" } do
			b.model:SetAttribute(a, nil)
		end
		for _, d in b.model:GetChildren() do
			if d:IsA("ForceField") then
				d:Destroy()
			end
		end
		table.insert(pool, b)
		if #pool > TUNE.pool then
			table.remove(pool, 1).model:Destroy()
		end
	end
	-- the ground under a place near them (theirs, if nothing is found)
	local function floorAt(p: Vector3, or_: number): number
		local ok, y = pcall(H.under, p + V(0, 3, 0))
		-- (H.under: how far down the ground is)
		return if ok and type(y) == "number" and y < 16 then p.Y + 3 - y else or_
	end
	-- a free place `d` studs off, that way: never through a wall
	local function spot(from: Vector3, way: Vector3, d: number): Vector3
		local free = d
		pcall(function()
			free = H.clearDistance(from, way, d + 2)
		end)
		return from + way * math.clamp(free - 2, 0, d)
	end
	local function set(r: any, at: Vector3, floor: number, look: Vector3?)
		local root = r.model.PrimaryPart
		local y = floor + (r.hum.HipHeight or 2) + root.Size.Y / 2 + 0.05
		local p = V(at.X, y, at.Z)
		local face = look and flat(look)
		r.model:PivotTo(if face and face.Magnitude > 0.05 then CFrame.lookAt(p, p + face.Unit) else CFrame.new(p))
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
		end)
	end
	local function say(player: any, what: string, d: any)
		d.what, d.by = what, player.UserId
		H.fx("risen", d)
	end
	-- it comes up out of the ground
	local function rise(st: any, r: any, at: Vector3, floor: number, look: Vector3?, quiet: boolean?)
		if not r.body then
			local b = build(r.e)
			bodies += 1
			r.body, r.model, r.hum = b, b.model, b.hum
			r.size = b.size
			local def = table.clone(Monsters.DEFS[r.e.k])
			local sp = {}
			for _, id in def.sp or {} do
				local s = MonsterAI.SPECIALS[id]
				if s and not U.NOT[s.mech] and not U.NOT[id] then
					table.insert(sp, id)
				end
			end
			-- (a great one shakes the ground as well, whatever it was)
			if r.e.g then
				for _, id in { "stomp", "quake" } do
					if MonsterAI.SPECIALS[id] and not table.find(sp, id) then
						table.insert(sp, id)
					end
				end
			end
			def.sp, def.late, def.family = sp, nil, "raised"
			def.aggro = 400
			def.reach = math.max(def.reach, r.size * 2.6 + 2.5)
			r.def, r.baseCd = def, def.cd
			local hp = r.hp or 1
			r.hum.MaxHealth, r.hum.Health = r.maxHp, math.clamp(r.maxHp * hp, 1, r.maxHp)
			MonsterAI.prepare(r, clock.now)
			r.disguised, r.retreated = nil, true
			r.model:SetAttribute("Disguised", nil)
			for id in r.cds do
				r.cds[id] = clock.now + 0.8 + math.random() * 2
			end
		end
		r.shown = true
		r.busyUntil = clock.now + 0.7
		r.stuckAt, r.lastPos, r.storeyAt, r.target = nil, nil, nil, nil
		r.model:SetAttribute("RisenBy", st.player.UserId)
		r.model:SetAttribute("RisenAt", workspace:GetServerTimeNow())
		if r.e.g then
			r.model:SetAttribute("Great", r.e.n)
		end
		set(r, at, floor, look)
		if r.model.Parent == nil then
			r.model.Parent = Npcs.folder
			pcall(function()
				r.model.PrimaryPart:SetNetworkOwner(nil)
			end)
			Npcs.footing.fit(r)
			if r.footing then
				r.footing.part.CollisionGroup = Risen.GROUP
			end
		end
		r.home = r.model.PrimaryPart.Position
		if not quiet then
			say(st.player, "rise", { at = v3t(V(at.X, floor, at.Z)), r = 2 + r.size * 1.6, great = r.e.g })
		end
	end
	local function lower(st: any, r: any, how: string?)
		local p = posOf(r)
		if p then
			local floor = p.Y - (r.hum.HipHeight or 2) - r.model.PrimaryPart.Size.Y / 2
			r.hp = r.hum.Health / math.max(1, r.hum.MaxHealth)
			say(st.player, how or "sink", { at = v3t(V(p.X, floor, p.Z)), r = 2 + r.size * 1.6, great = r.e.g })
		end
		park(r)
	end
	-- mechanics a raised one doesn't have (it calls nobody, splits into nobody, plays no show)
	U.NOT = { passive = true, summon = true, show = true }

	-- ── one state a Gravecaller ──
	local function drop(player: any)
		local st = states[player]
		if not st then
			return
		end
		for _, r in st.list do
			park(r)
		end
		states[player] = nil
		if player.Parent then
			H.tell(player, { risen = false })
		end
	end
	U.clear = drop
	local function stateOf(player: any): any
		local st = states[player]
		if st then
			return st
		end
		local session = able(player)
		if not session then
			return nil
		end
		st = { player = player, list = {}, echoes = {}, look = V(0, 0, -1), nextT = 0, foeAt = 0, kills = 0 }
		states[player] = st
		return st
	end
	function U.of(player: any): any
		return states[player]
	end
	function U.standing(st: any): (number, any)
		local n, great = 0, nil
		for _, r in st.list do
			if r.e.g then
				great = r
			elseif not r.till then
				n += 1
			end
		end
		return n, great
	end
	-- how many bodies each may have now
	local function room(): number
		local n = 0
		for _, st in states do
			if #st.list > 0 then
				n += 1
			end
		end
		return math.max(Graves.LEAST, math.floor(Graves.BODIES / math.max(1, n)))
	end
	U.room = room
	-- what one raised one's blows are worth: its part of its Hunter's own, with what they charted for the grave
	local function strength(st: any): (number, number)
		local now = clock.now
		if st.power and now < st.powerTill then
			return st.power, st.health
		end
		local session, rank = able(st.player)
		if not session then
			return st.power or 1, st.health or 100
		end
		local life = L.lifeOf(session)
		local unit = 1
		local ok = pcall(function()
			local ab = Abilities.byId.sc_gravecaller_open_graves
			local P = L.prog and L.prog()
			local v = if P and P.moveFor then P.moveFor(st.player, session, ab, "mage") else ab
			unit = PW.unit(life, "skill", { training = v.train or 0, rise = L.up().rise(session) + (v.mast or 0) * 0.5 })
		end)
		if not ok then
			unit = H.unit(life)
		end
		local _, h = body(st.player)
		st.power, st.health, st.rank, st.life = unit, if h then h.MaxHealth else st.health or 100, rank, life
		st.powerTill = now + 1
		return st.power, st.health
	end
	local function hasten(st: any, r: any, now: number)
		local power = strength(st)
		local dps, hp = Graves.share(r.e, st.rank or 1)
		local fast = if (st.hasteTill or 0) > now then st.haste else 1
		r.def.cd = r.baseCd / fast
		r.def.dmg = power * dps * r.baseCd * (if (st.pointTill or 0) > now then 1.1 else 1)
		r.hitDps = dps
		local want = math.floor(st.health * hp)
		if math.abs(want - r.maxHp) > r.maxHp * 0.02 then
			local share = r.hum.Health / math.max(1, r.hum.MaxHealth)
			r.maxHp = want
			r.hum.MaxHealth = want
			r.hum.Health = math.max(1, want * share)
		end
	end

	local function add(st: any, e: any, at: Vector3, floor: number, till: number?): any
		strength(st)
		local _, hp = Graves.share(e, st.rank or 1)
		serial += 1
		local r: any = {
			risen = true, id = serial, owner = st.player, e = e, till = till, class = "tanker", kind = e.k, rank = e.r, takes = Graves.TAKES,
			maxHp = math.floor((st.health or 100) * hp), hp = 1, cool = 0, born = clock.now, dungeon = st.room, moved = clock.now,
		}
		table.insert(st.list, r)
		local ch, _, root = body(st.player)
		local _ = ch
		rise(st, r, at, floor, if root then flat(at - root.Position) else nil)
		st.told = nil
		return r
	end
	local function remove(st: any, r: any)
		park(r)
		local i = table.find(st.list, r)
		if i then
			table.remove(st.list, i)
		end
		st.told = nil
	end

	-- ── the echoes ──
	local function nameOf(m: any): string
		local n = m.model:GetAttribute("BossName") or m.model:GetAttribute("EliteName")
		return if type(n) == "string" and #n > 0 then n else (m.def and m.def.name) or "Nameless"
	end
	-- what can be raised at all: a monster (never a Hunter, whoever they fought for), whole, and its own
	local function raisable(m: any): boolean
		return not (m.rival or m.npcHunter or m.only or m.watcher or m.summoned or m.risen or m.noEcho or m.dummy) and m.model ~= nil and m.model.PrimaryPart ~= nil
			and m.kind ~= nil and Monsters.DEFS[m.kind] ~= nil and not m.model:GetAttribute("Colossus")
	end
	function U.fell(m: any)
		if m.echoed then
			return
		end
		m.echoed = true
		local part = m.model and m.model.PrimaryPart
		if next(H.walking) == nil or not part then
			return
		end
		local p = part.Position
		-- (the Vigil lights a candle for whoever falls, whatever it was: Reigns/Grave)
		for player in H.walking do
			local reign = R.of(player)
			local _, _, root = body(player)
			if reign and reign.light and root and (root.Position - p).Magnitude <= Graves.NEAR then
				reign.light(1, p)
			end
		end
		if not raisable(m) then
			return
		end
		for player, w in H.walking do
			if (w.dungeon or nil) ~= (m.dungeon or nil) then
				continue
			end
			local _, _, root = body(player)
			if not root or (root.Position - p).Magnitude > Graves.NEAR then
				continue
			end
			local st = stateOf(player)
			if not st then
				continue
			end
			serial += 1
			local g = if m.boss and not m.miniBoss then 2 elseif m.mid or m.boss then 1 else nil
			local scale = 1
			pcall(function()
				scale = m.model:GetScale()
			end)
			local floor = p.Y - (m.hum.HipHeight or 2) - m.model.PrimaryPart.Size.Y / 2
			floor = floorAt(p, floor)
			local wait = Graves.WAIT[if g then 2 else 1]
			local e = {
				k = m.kind, r = math.clamp(math.max(m.def.rank or 1, (m.veteran or m.rank or 1) - 1), 1, 6), n = nameOf(m), s = scale, g = g,
				l = m.model:GetAttribute("BossLook"), e = (m.elite ~= nil and m.elite ~= false) or nil,
			}
			table.insert(st.echoes, { id = serial, at = V(p.X, floor, p.Z), e = e, till = clock.now + wait, room = w.dungeon })
			if #st.echoes > Graves.ECHOES then
				-- (the oldest ordinary one makes room)
				for i, x in st.echoes do
					if not x.e.g then
						table.remove(st.echoes, i)
						break
					end
				end
			end
			st.foeAt = clock.now
			H.tell(player, { echo = { id = serial, at = v3t(V(p.X, floor, p.Z)), left = wait, great = g, size = (m.def.size or 1) * scale, name = if g then e.n else nil, kind = e.k, look = e.l } })
			st.told = nil
		end
	end

	-- an echo that lay here long before you came (the hall only a Gravecaller gets: DungeonMine): a strong one
	function U.lay(player: any, at: Vector3, kind: string): boolean
		local session, rank = able(player)
		local st = session and stateOf(player)
		local w, def = H.walking[player], Monsters.DEFS[kind]
		if not st or not def then
			return false
		end
		serial += 1
		local e = { k = kind, r = rank, n = "Old " .. tostring(def.name or "one"), s = 1.3, e = true }
		table.insert(st.echoes, { id = serial, at = at, e = e, till = clock.now + 60, room = w and w.dungeon })
		st.foeAt = clock.now
		H.tell(player, { echo = { id = serial, at = v3t(at), left = 60, size = (def.size or 1) * 1.3, name = e.n, kind = kind } })
		st.told = nil
		return true
	end

	-- the great one that walks with you now, from the kept ones
	local function companion(session: any): any
		local k = kept(session)
		if k and k.walk then
			for _, e in k.list do
				if e.id == k.walk then
					return e
				end
			end
		end
		return nil
	end
	-- a great one is kept at once while there is room for it
	local function keep(session: any, e: any): boolean
		local k = kept(session, true)
		local up = L.up()
		if not k or #k.list >= Graves.slots(up.tierOf(session)) then
			return false
		end
		local id = 1
		local used = {}
		for _, o in k.list do
			used[o.id] = true
		end
		while used[id] do
			id += 1
		end
		e.id, e.kills = id, e.kills or 0
		table.insert(k.list, e)
		k.walk = id
		return true
	end

	function U.raise(player: any, o: any?): number
		local st = stateOf(player)
		local session, rank, tier, crowned = able(player)
		local _, _, root = body(player)
		if not st or not session or not root or (st.hidden == "duel") then
			return 0
		end
		local w = H.walking[player]
		local from, reach = (o and o.from) or root.Position, (o and o.reach) or Graves.REACH
		local list = {}
		for i = #st.echoes, 1, -1 do
			local x = st.echoes[i]
			if (x.at - from).Magnitude <= reach + 12 and x.room == (w and w.dungeon) then
				table.remove(st.echoes, i)
				table.insert(list, x)
			end
		end
		table.sort(list, function(a, b)
			local x, y = Graves.worth(a.e, rank) + (a.e.g or 0) * 10, Graves.worth(b.e, rank) + (b.e.g or 0) * 10
			return if x == y then a.id < b.id else x > y
		end)
		local cap = math.min(Graves.cap(rank, tier, crowned), room())
		local n, great = U.standing(st)
		local raised, fed, ids = 0, 0, {}
		for _, x in list do
			if x.e.g then
				if great then
					if great.fallen and great.e.id then
						great.fallen = nil
					end
					remove(st, great)
				end
				local e = x.e
				-- (the same boss again: the one you know gets up, with what it has learned)
				local known = nil
				local k = kept(session)
				for _, old in if k then k.list else {} do
					if old.k == e.k and old.l == e.l and old.n == e.n then
						known = old
					end
				end
				if known then
					known.r, known.s = math.max(known.r, e.r), e.s
					e = known;
					(k :: any).walk = known.id
				elseif not keep(session, e) then
					st.fresh = e -- (no room: it walks with you, and the window asks who makes way)
				end
				great = add(st, e, x.at, x.at.Y)
				raised += 1
				H.tell(player, { raised = { great = e.n, kept = e.id ~= nil } })
			else
				if n >= cap then
					-- (the weakest makes way for a better one; else it mends whoever needs it most)
					local worst, ww = nil, math.huge
					for _, r in st.list do
						if not r.e.g and not r.till then
							local s = Graves.worth(r.e, rank)
							if s < ww then
								worst, ww = r, s
							end
						end
					end
					if worst and Graves.worth(x.e, rank) > ww + 0.12 then
						lower(st, worst, "crumble")
						remove(st, worst)
						n -= 1
					else
						local hurt_, hh = nil, 0.97
						for _, r in st.list do
							if up_(r) then
								local s = r.hum.Health / r.hum.MaxHealth
								if s < hh then
									hurt_, hh = r, s
								end
							end
						end
						if hurt_ then
							hurt_.hum.Health = math.min(hurt_.hum.MaxHealth, hurt_.hum.Health + hurt_.hum.MaxHealth * 0.5)
						end
						fed += 1
						say(player, "feed", { at = v3t(x.at), to = if hurt_ and posOf(hurt_) then v3t(posOf(hurt_) :: Vector3) else nil })
						table.insert(ids, x.id)
						continue
					end
				end
				add(st, x.e, x.at, x.at.Y)
				n += 1
				raised += 1
			end
			table.insert(ids, x.id)
		end
		if #ids > 0 then
			H.tell(player, { echoGone = ids, count = raised })
		end
		if raised > 0 then
			-- (one move for all of them: the client draws it from their hand to each of the places)
			local spots = {}
			for i, x in list do
				if i <= 10 then
					table.insert(spots, v3t(x.at))
				end
			end
			say(player, "raise", { at = v3t(root.Position), to = spots })
			PW.plays.heard(player, "raised", raised)
			if H.did then
				H.did(player, "raised", raised)
			end
		end
		st.told = nil
		return raised + fed
	end

	-- ── what the moves and the Monarch ask for ──
	function U.list(player: any, n: number?): { any }
		local st = states[player]
		local out = {}
		if not st then
			return out
		end
		local _, _, root = body(player)
		local from = root and root.Position
		for _, r in st.list do
			if up_(r) then
				table.insert(out, r)
			end
		end
		if from then
			table.sort(out, function(a, b)
				return ((posOf(a) or from) - from).Magnitude < ((posOf(b) or from) - from).Magnitude
			end)
		end
		for i = #out, (n or 99) + 1, -1 do
			out[i] = nil
		end
		return out
	end
	function U.order(player: any, m: any, seconds: number, haste: number?)
		local st = states[player]
		if not st then
			return
		end
		st.point, st.pointTill = m, clock.now + seconds
		if haste then
			st.haste, st.hasteTill = haste, clock.now + seconds
		end
	end
	function U.hasten(player: any, haste: number, seconds: number)
		local st = states[player]
		if st then
			st.haste, st.hasteTill = haste, math.max(st.hasteTill or 0, clock.now + seconds)
		end
	end
	function U.gather(player: any, at: Vector3, radius: number): { any }
		local st = states[player]
		local out = U.list(player)
		if not st then
			return out
		end
		local _, _, root = body(player)
		local base = if root then root.Position.Y - 3 else at.Y
		for i, r in out do
			local a = i / math.max(1, #out) * math.pi * 2 + 0.4
			local way = V(math.cos(a), 0, math.sin(a))
			local p = spot(V(at.X, base + 3, at.Z), way, math.max(radius * 0.6, r.size * 2))
			local was = posOf(r)
			if was then
				say(player, "sink", { at = v3t(was - V(0, (r.hum.HipHeight or 2) + r.model.PrimaryPart.Size.Y / 2, 0)), r = 2 + r.size * 1.6, small = true })
			end
			rise(st, r, p, floorAt(p, base), at - p)
			r.busyUntil = clock.now + 0.35
		end
		U.count.moved += #out
		return out
	end
	-- one of them strikes that foe now (a move's or the Monarch's order: what it deals is theirs to say)
	function U.swing(r: any, m: any)
		local here, mp = posOf(r), H.monsterPos(m)
		if here and mp then
			local root = r.model.PrimaryPart
			local at = V(mp.X, here.Y, mp.Z)
			if (at - here).Magnitude > 0.2 then
				root.CFrame = CFrame.lookAt(here, at)
			end
			r.model:SetAttribute("Attacking", (r.model:GetAttribute("Attacking") or 0) + 1)
			r.busyUntil = math.max(r.busyUntil or 0, clock.now + 0.35)
		end
	end
	-- one goes to pieces, and is back after `seconds`
	function U.sink(r: any, seconds: number, how: string?)
		local st = states[r.owner]
		if st and r.body then
			lower(st, r, how or "crumble")
			r.fallen, r.hp = clock.now + seconds, 1
			st.told = nil
		end
	end
	function U.place(r: any, at: Vector3)
		local st = states[r.owner]
		local _, _, root = body(r.owner)
		if st and r.body and root then
			set(r, at, floorAt(at, root.Position.Y - 3))
			r.lastPos, r.stuckAt = nil, nil
		end
	end
	function U.call(player: any, n: number, seconds: number, at: Vector3?): { any }
		local st = stateOf(player)
		local _, _, root = body(player)
		local out = {}
		if not st or not root then
			return out
		end
		local _, rank = able(player)
		local kind = Graves.NAMELESS[rank]
		local free = Graves.BODIES + 8 - bodies
		local c = at or root.Position
		for i = 1, math.min(n, free) do
			local a = i / n * math.pi * 2 + 1
			local p = spot(V(c.X, root.Position.Y, c.Z), V(math.cos(a), 0, math.sin(a)), 7)
			table.insert(out, add(st, { k = kind, r = rank, n = "Nameless", s = 1 }, p, floorAt(p, root.Position.Y - 3), clock.now + seconds))
		end
		return out
	end
	function U.whole(player: any, haste: number?, seconds: number?): number
		local st = states[player]
		local n = 0
		if not st then
			return 0
		end
		for _, r in st.list do
			r.hp = 1
			if r.fallen then
				r.fallen = 0
			elseif r.body then
				r.hum.Health = r.hum.MaxHealth
			end
			n += 1
		end
		if haste and seconds then
			U.hasten(player, haste, seconds)
		end
		return n
	end

	-- ── a blow on one of them ──
	function U.struck(r: any, amount: number, by: any?)
		local st = states[r.owner]
		if not st or not up_(r) or amount <= 0 or clock.now - (r.risenAt or -9) < 0.4 or r.model:GetAttribute("Warded") then
			return
		end
		local left = r.hum.Health - amount * (r.takes or 0.5)
		r.lastHurt = clock.now
		if left > 1 then
			r.hum.Health = left
			return
		end
		-- (its bones come apart. The Vigil: they crawl back together; a kept one rests; the others are gone)
		r.hum.Health = 1
		lower(st, r, "crumble")
		local reign = R.of(r.owner)
		if r.till then
			remove(st, r)
		elseif reign and reign.id == "grave" and reign.again and reign.again() then
			r.fallen, r.hp = clock.now + TUNE.again, 0.6
		elseif r.e.g then
			r.fallen, r.hp = clock.now + Graves.REST, 1
			H.tell(r.owner, { risenDown = { name = r.e.n, back = Graves.REST } })
		else
			remove(st, r)
		end
		st.told = nil
		local _ = by
	end
	function U.near(pos: Vector3, radius: number): { any }
		local out = {}
		for _, st in states do
			for _, r in st.list do
				local p = up_(r) and posOf(r)
				if p and (p - pos).Magnitude <= radius + r.size then
					table.insert(out, { kind = "responder", victim = r, pos = p })
				end
			end
		end
		return out
	end
	function U.inside(dungeon: any, great: boolean?): { any }
		local out = {}
		for _, st in states do
			if st.room == dungeon then
				local first = nil
				for _, r in st.list do
					if up_(r) then
						if not great then
							table.insert(out, r)
						elseif first == nil or r.e.g then
							first = r
						end
					end
				end
				if first then
					table.insert(out, first)
				end
			end
		end
		return out
	end

	-- ── how they fight ──
	local function foesOf(st: any, root: any): { any }
		local out = {}
		local w = H.walking[st.player]
		for _, m in H.monstersIn(root.Position, TUNE.sight) do
			if m.rival or m.hum.Health <= 0 or m.removed or (m.dungeon or nil) ~= (w and w.dungeon or nil) then
				continue
			end
			-- (whoever sleeps, or hasn't come in yet, is left alone until its Hunter starts it)
			if (m.inertUntil or 0) > clock.now or m.waiting or m.watcher then
				continue
			end
			if m.unaware == true and st.last ~= m then
				continue
			end
			table.insert(out, m)
		end
		return out
	end
	local ctx: any = {
		now = 0,
		targets = function(pos: Vector3, radius: number): { any }
			local out = {}
			for _, m in H.monstersIn(pos, radius) do
				local p = not m.rival and H.monsterPos(m)
				if p then
					table.insert(out, { kind = "monster", victim = m, pos = p })
				end
			end
			return out
		end,
		allies = function(m: any, radius: number): { any }
			local out = {}
			local st = states[m.owner]
			local here = posOf(m)
			for _, r in if st and here then st.list else {} do
				local p = r ~= m and up_(r) and posOf(r)
				if p and (p - (here :: Vector3)).Magnitude <= radius then
					table.insert(out, r)
				end
			end
			return out
		end,
		spawn = function()
			return nil
		end,
		fx = function(d: any)
			-- (their marks are not a warning to anybody: only what lands is drawn, in their own colour)
			if string.sub(tostring(d.what), 1, 5) == "tele_" then
				return
			end
			d.risen, d.c = true, Graves.COLOR
			Npcs.fireFx(d)
		end,
		move = function(m: any, pos: Vector3)
			m.hum:MoveTo(if m.footing then Npcs.footing.keep(m, pos) else pos)
		end,
		steer = function(_m: any, _from: Vector3, goal: Vector3): Vector3
			return goal
		end,
		grow = function() end,
		whereIs = function(_kind: string?, victim: any): Vector3?
			return H.monsterPos(victim)
		end,
		rand = math.random,
	}
	ctx.onHit = function(r: any, _kind: string, m: any)
		local st = states[r.owner]
		if not st or not r.body or m.hum.Health <= 0 or m.removed then
			return
		end
		r.model:SetAttribute("Attacking", (r.model:GetAttribute("Attacking") or 0) + 1)
		local life = st.life
		if not life then
			return
		end
		H.as(r.owner, L.hurt, m, r.def.dmg, life, nil, true, "grave", nil, nil)
		U.dealt = (U.dealt or 0) + r.def.dmg
		-- (it swings as wide as it did when it was alive: whoever stands by the one it struck gets part of it)
		local here = H.monsterPos(m)
		if here and r.sweptAt ~= clock.now then
			r.sweptAt = clock.now
			local left = if r.e.g then Graves.SWEEP.great else Graves.SWEEP.most
			for _, o in st.foes or {} do
				local p = o ~= m and o.hum.Health > 0 and not o.removed and H.monsterPos(o)
				if p and (p - here).Magnitude < Graves.SWEEP.near + r.size * 1.5 then
					H.as(r.owner, L.hurt, o, r.def.dmg * Graves.SWEEP.part, life, nil, true, "grave", nil, nil)
					U.dealt += r.def.dmg * Graves.SWEEP.part
					left -= 1
					if left <= 0 then
						break
					end
				end
			end
		end
		if m.hum.Health <= 0 then
			if r.e.id then
				r.e.kills = (r.e.kills or 0) + (if m.boss then 10 elseif m.elite or m.mid then 4 else 1)
				if Graves.grade(r.e.kills) > (r.grade or 0) then
					r.grade = Graves.grade(r.e.kills)
					st.told = nil
				end
			end
			return
		end
		-- (whoever it strikes has to deal with it)
		local now = clock.now
		if m.boss or m.mid then
			if r.e.g and now >= (m.graveHold or 0) then
				m.graveHold = now + TUNE.holdEvery
				Npcs.provoked[m] = { responder = r, untilT = now + TUNE.holdBoss }
			end
		elseif Npcs.provoked then
			local pv = Npcs.provoked[m]
			if not pv or pv.untilT < now + 0.5 then
				Npcs.provoked[m] = { responder = r, untilT = now + TUNE.hold }
			end
		end
	end

	local function pick(st: any, r: any, foes: { any }, taken: { [any]: number }): any
		local now = clock.now
		if st.point and (st.pointTill or 0) > now and st.point.hum.Health > 0 and not st.point.removed and table.find(foes, st.point) then
			return st.point
		end
		local here = posOf(r)
		if not here then
			return nil
		end
		local best, bs = nil, math.huge
		for _, m in foes do
			local p = H.monsterPos(m)
			if p then
				local s = (p - here).Magnitude + (taken[m] or 0) * (if m.boss or m.mid then 1 else TUNE.apart)
				if m == st.last and now - (st.lastAt or 0) < 4 then
					s -= 16 -- (what you strike, they strike)
				end
				if m.target == st.player then
					s -= 10 -- (and whoever is on you)
				end
				if m == r.target then
					s -= 8
				end
				if s < bs then
					best, bs = m, s
				end
			end
		end
		return best
	end

	-- where the i-th of them walks: rows of three behind their Hunter, the great one last
	local function seat(st: any, root: any, r: any, i: number): Vector3
		local look = st.look
		local side = V(-look.Z, 0, look.X)
		if r.e.g then
			local size = r.size or 2 -- (no body yet: it is about to get one)
			return root.Position - look * (9 + size * 2) + side * (5 + size)
		end
		local row, col = math.floor((i - 1) / 3), (i - 1) % 3 - 1
		return root.Position - look * (6.5 + row * 5.5) + side * col * 5.5
	end
	local function lead(st: any, r: any, i: number, root: any, now: number)
		local here = posOf(r) :: Vector3
		local at = seat(st, root, r, i)
		local gap = flat(at - here).Magnitude
		r.target = nil
		if gap > (if r.walks then 2.5 else 7) then
			r.walks = true
			r.hum.WalkSpeed = math.clamp(gap * 1.6, math.max(10, r.body.speed), TUNE.lead)
			ctx.move(r, at)
		elseif r.walks then
			r.walks = nil
			ctx.move(r, here)
		end
		-- (nothing to do: they mend a little)
		if now - (r.lastHurt or 0) > 4 then
			r.hum.Health = math.min(r.hum.MaxHealth, r.hum.Health + r.hum.MaxHealth * 0.06 * STEP)
		end
	end
	-- too far, a floor off, or it has been running against something: into the ground, and up beside them
	local function astray(st: any, r: any, i: number, root: any, now: number): boolean
		local here = posOf(r) :: Vector3
		local off = here - root.Position
		local goal = r.target and H.monsterPos(r.target)
		local lost = flat(off).Magnitude > TUNE.leash or here.Y < root.Position.Y - 45
		if math.abs(off.Y) > TUNE.storey + r.size * 3 then
			r.storeyAt = r.storeyAt or now
			lost = lost or now - r.storeyAt > 1.6
		else
			r.storeyAt = nil
		end
		local wants = (goal ~= nil and flat((goal :: Vector3) - here).Magnitude > r.def.reach + 6) or r.walks
		if wants and (r.busyUntil or 0) < now then
			if r.lastPos and flat(here - r.lastPos).Magnitude > 1.4 or not r.lastPos then
				r.lastPos, r.stuckAt = here, now
			elseif now - (r.stuckAt or now) > TUNE.stuck then
				lost = true
				U.count.stuck += 1
			end
		else
			r.lastPos = nil
		end
		if not lost then
			return false
		end
		U.count.moved += 1
		local floor = root.Position.Y - 3
		local at
		if goal and math.abs((goal :: Vector3).Y - root.Position.Y) < 20 and flat((goal :: Vector3) - root.Position).Magnitude < TUNE.sight then
			at = spot(goal :: Vector3, (flat(root.Position - (goal :: Vector3)) + V(0.01, 0, 0)).Unit, r.def.reach * 0.8 + r.size)
		else
			local s = seat(st, root, r, i)
			local way = flat(s - root.Position)
			at = spot(root.Position, way.Unit, math.min(way.Magnitude, 12))
		end
		say(st.player, "sink", { at = v3t(V(here.X, here.Y - (r.hum.HipHeight or 2) - r.model.PrimaryPart.Size.Y / 2, here.Z)), r = 2 + r.size * 1.6, small = true })
		rise(st, r, at, floorAt(at, floor), st.look)
		return true
	end

	local function tell(st: any, rank: number, tier: number, crowned: boolean)
		local n, great = U.standing(st)
		local g = nil
		if great then
			local down = great.fallen and math.max(0, math.ceil(great.fallen - clock.now)) or nil
			g = { name = great.e.n, hp = if great.body then math.floor(great.hum.Health / great.hum.MaxHealth * 20 + 0.5) / 20 else 0, back = down }
		end
		local echoes = 0
		local _, _, root = body(st.player)
		for _, x in st.echoes do
			if root and (x.at - root.Position).Magnitude <= Graves.REACH then
				echoes += 1
			end
		end
		local v = { n = n, max = math.min(Graves.cap(rank, tier, crowned), room()), near = echoes, great = g, fresh = st.fresh ~= nil or nil }
		local said = string.format("%d/%d/%d/%s/%s/%s/%s", v.n, v.max, v.near, tostring(g and g.name), tostring(g and g.hp), tostring(g and g.back), tostring(v.fresh))
		if said ~= st.told then
			st.told = said
			H.tell(st.player, { risen = v })
		end
	end

	local function stepOne(player: any, st: any, now: number)
		local session, rank, tier, crowned = able(player)
		local w = H.walking[player]
		if not session or not w then
			drop(player)
			return
		end
		local ch, _, root = body(player)
		for i = #st.echoes, 1, -1 do
			local x = st.echoes[i]
			if x.till <= now or x.room ~= w.dungeon then
				table.remove(st.echoes, i)
			end
		end
		if not root then
			return -- (they are down: whoever is up goes on by themselves the next time they are looked at)
		end
		if w.dungeon ~= st.room then
			-- (through the door: they go into the ground here and come up on the other side)
			st.room = w.dungeon
			for _, r in st.list do
				if r.body then
					r.hp = r.hum.Health / math.max(1, r.hum.MaxHealth)
					park(r)
				end
				r.dungeon = st.room
			end
			st.foeAt = now
			st.arrive = now + 0.8
		end
		-- (the way they are going, so nobody runs round them each time they turn their head)
		local move = flat(root.Position - (st.was or root.Position))
		if move.Magnitude > 1.5 then
			st.look = st.look:Lerp(move.Unit, 0.45)
			st.look = if st.look.Magnitude > 0.05 then st.look.Unit else move.Unit
			st.was = root.Position
		end
		st.was = st.was or root.Position
		if #st.list == 0 and companion(session) == nil then
			tell(st, rank, tier, crowned)
			return
		end
		-- the kept one they chose walks with them
		local want = companion(session)
		local _, great = U.standing(st)
		if want and (not great or (great.e ~= want and great.e.id ~= nil)) then
			if great then
				remove(st, great)
			end
			serial += 1
			strength(st)
			local _, hp = Graves.share(want, rank)
			great = {
				risen = true, id = serial, owner = player, e = want, class = "tanker", kind = want.k, rank = want.r, takes = Graves.TAKES,
				maxHp = math.floor((st.health or 100) * hp), hp = 1, cool = 0, born = now, dungeon = st.room, fallen = 0,
			}
			table.insert(st.list, great)
		elseif not want and great and great.e.id then
			lower(st, great, "sink")
			remove(st, great)
		end
		local foes = foesOf(st, root)
		st.foes = foes
		if #foes > 0 then
			st.foeAt = now
		end
		local arena = L.arena()
		local hide = if arena and arena.of and arena.of(player) then "duel"
			elseif not w.dungeon and (ch:GetAttribute("AtHome") or player:GetAttribute("PlaceInside")) or ch:GetAttribute("Riding") then "home" -- (a mark of home still on you in a Gate never keeps them in the ground there)
			elseif not w.dungeon and #foes == 0 and now - st.foeAt > TUNE.idle then "streets"
			elseif (st.arrive or 0) > now then "door"
			else nil
		st.hidden = hide
		local most = room() + 1
		local i, up = 0, 0
		local taken: { [any]: number } = {}
		for _, r in table.clone(st.list) do
			if r.till and r.till <= now then
				if r.body then
					lower(st, r, "crumble")
				end
				remove(st, r)
				continue
			end
			if hide then
				if r.body then
					lower(st, r, "sink")
				end
				continue
			end
			if r.fallen then
				if r.fallen > now then
					continue
				end
				r.fallen = nil
				st.told = nil
			end
			if not r.e.g then
				i += 1
			end
			up += 1
			if up > most and not r.e.g then
				if r.body then
					lower(st, r, "sink")
				end
				continue
			end
			if not r.body then
				local at = seat(st, root, r, i)
				local way = flat(at - root.Position)
				local p = spot(root.Position, way.Unit, math.min(way.Magnitude, 14))
				rise(st, r, p, floorAt(p, root.Position.Y - 3), st.look)
				continue
			end
			hasten(st, r, now)
			local m = pick(st, r, foes, taken)
			r.target = m
			if m then
				taken[m] = (taken[m] or 0) + 1
			end
			if astray(st, r, i, root, now) then
				continue
			end
			local pos = m and H.monsterPos(m)
			if m and pos then
				r.walks = nil
				-- (the hall's pillars and ledges are its own foe's to know)
				r.obstacles, r.ledge = m.obstacles, m.ledge
				local reachTo = (pos - (posOf(r) :: Vector3)).Magnitude - math.max(0, (m.def and m.def.size or 1) - 1) * 1.6
				r.hum.WalkSpeed = math.max(r.body.speed * 1.15, if reachTo > TUNE.chargeFrom then TUNE.charge else 17) * (if (st.hasteTill or 0) > now then 1.2 else 1)
				local ok, err = pcall(MonsterAI.step, r, m, "monster", pos, math.max(0.5, reachTo), ctx)
				if not ok then
					if not r.warned then
						r.warned = true
						warn("[Risen] " .. tostring(r.e.k) .. ": " .. tostring(err))
					end
					r.hum:MoveTo(pos)
				end
			else
				lead(st, r, i, root, now)
			end
		end
		tell(st, rank, tier, crowned)
	end

	local nextT, nextLook = 0, 0
	function U.step(now: number)
		clock.now, ctx.now = now, now
		if now < nextT then
			return
		end
		nextT = now + STEP
		if now >= nextLook then
			-- (who has become one, or stopped being one; and whoever fell with nobody's name on it)
			nextLook = now + 1
			for player in H.walking do
				if not states[player] then
					local ok, err = pcall(stateOf, player)
					if not ok then
						warn("[Risen] " .. tostring(err))
					end
				end
			end
		end
		if next(states) == nil then
			return
		end
		for _, m in Npcs.monsters do
			if not m.echoed and m.hum.Health <= 0 then
				pcall(U.fell, m)
			end
		end
		for player, st in states do
			if not player.Parent then
				drop(player)
				continue
			end
			local ok, err = pcall(stepOne, player, st, now)
			if not ok and not st.warned then
				st.warned = true
				warn("[Risen] " .. tostring(err))
			end
		end
	end

	-- ── hooked in where the Monarchs are ──
	local P = H.plays or PW.plays
	local onHurt, struck, step, clear = P.onHurt, P.struck, P.step, P.clear
	function P.onHurt(player: any, m: any, amount: number, basic: boolean)
		onHurt(player, m, amount, basic)
		local st = states[player]
		if st then
			st.last, st.lastAt = m, clock.now
			st.foeAt = clock.now
		end
	end
	-- (a blow meant for you: part of it goes to whoever of yours stands beside you)
	function P.struck(player: any, m: any, amount: number): number
		amount = struck(player, m, amount)
		local st = states[player]
		if st and amount > 0 and not st.passing then
			local _, _, root = body(player)
			local near, d = nil, Graves.BESIDE
			for _, r in if root then st.list else {} do
				local p = up_(r) and posOf(r)
				if p and (p - root.Position).Magnitude - r.size < d then
					near, d = r, (p - root.Position).Magnitude - r.size
				end
			end
			if near then
				st.passing = true
				local part = amount * Graves.WALL
				pcall(U.struck, near, part, m)
				st.passing = false
				amount -= part
			end
		end
		return amount
	end
	function P.step(now: number)
		step(now)
		U.step(now)
	end
	function P.clear(player: any)
		clear(player)
		local st = states[player]
		if st then
			-- (they fell, or left the city: the ordinary ones are gone, the kept ones are kept)
			drop(player)
		end
	end
	Npcs.risen = U

	-- ── the window (client/UI/Barrow): who comes along ──
	function U.view(player: any): any
		local session, rank, tier, crowned = able(player)
		if not session then
			return nil
		end
		local k = kept(session) or { list = {} }
		local st = states[player]
		local list = {}
		for _, e in k.list do
			local def = Monsters.DEFS[e.k]
			local r = nil
			for _, x in if st then st.list else {} do
				if x.e == e then
					r = x
				end
			end
			table.insert(list, {
				id = e.id, kind = e.k, look = e.l, name = e.n, was = def and def.name or "", rank = e.r, great = e.g, kills = e.kills or 0, grade = Graves.grade(e.kills),
				walks = k.walk == e.id, rests = r and r.fallen and math.max(0, math.ceil(r.fallen - clock.now)) or nil, scale = scaleOf(e),
			})
		end
		local n = if st then (U.standing(st)) else 0
		local fresh = st and st.fresh
		return {
			list = list, slots = Graves.slots(tier), most = Graves.slots(3), n = n, cap = math.min(Graves.cap(rank, tier, crowned), room()),
			fresh = fresh and { kind = fresh.k, look = fresh.l, name = fresh.n, rank = fresh.r, great = fresh.g, scale = scaleOf(fresh) } or nil,
		}
	end
	function U.choose(player: any, op: any, id: any): any
		local session = able(player)
		local k = session and kept(session, true)
		if not session or not k then
			return { ok = false, error = "Only a Gravecaller can do that." }
		end
		local st = stateOf(player)
		local at = nil
		for i, e in k.list do
			if e.id == id then
				at = i
			end
		end
		if op == "walk" and at then
			k.walk = id
			st.fresh = nil
			local _, great = U.standing(st)
			if great and great.e.id == nil then
				lower(st, great, "sink")
				remove(st, great)
			end
		elseif op == "rest" then
			k.walk = nil
		elseif op == "free" and at then
			table.remove(k.list, at)
			if k.walk == id then
				k.walk = nil
			end
		elseif op == "swap" and at and st.fresh then
			-- (the new one takes that one's place)
			local e = st.fresh
			e.id, e.kills = id, 0
			k.list[at] = e
			k.walk = id
			st.fresh = nil
		else
			return { ok = false, error = "That one isn't here any more." }
		end
		local P2 = L.prog and L.prog()
		if P2 and P2.changed then
			pcall(P2.changed, session)
		end
		st.told = nil
		return { ok = true, graves = U.view(player) }
	end
	if group() then
		Npcs.solid = (require(Hunter:WaitForChild("Steady")) :: any).SOLID -- (NPC Hunters: they walk through each other)
	end
	return U
end

return Risen
