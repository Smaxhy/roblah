--[[
	WHAT YOU BEAT GETS UP AND FIGHTS FOR YOU, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/Graves has the
	rules and the numbers; this is the Gravecaller's army: the echoes the fallen leave, the raising, how
	the raised fight, follow and fall, and the ones that are kept for good.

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
		U.view(player), U.choose(player, op, id)   the window: who is kept, who comes along
		U.toggle(player) -> "called" | "away"      the key: everybody up, or everybody into the ground
		U.drain(player) -> MP a second             what those standing ask of their Hunter (HunterLive init manaOf)
		U.roll() -> 0..1                           the die for a raise (the tests put their own in)

	Will it get up? Graves.chance says how likely, the server rolls. A try that failed is counted and helps
	the next one of its sort; an ordinary echo can be tried once, a great one twice.
	The LINEUP (Hunter/Graves: put, take): the kept ones who come when they are called, here and in the
	streets. Several great ones may walk (Graves.greats: half the places). One raised just now that isn't in the
	lineup comes along till you leave the Gate (st.guests); only when they would be too many the weakest of the
	chosen ones rests for it, and you are told.
	Each has a place of its own (Hunter/GraveRanks): following, in a fight round the foe, and where it gets up.

	A raised one is a monster's record with no place in Npcs.monsters: its body and its attacks are the
	kind's own (Hunter/Monsters, MonsterAI.step), only `targets` and `onHit` are ours, so whatever a
	monster can do to you, it does to them. It is never in anybody's way (its own collision group),
	nobody can target it, and it is never lost: it runs after its Hunter along the way they went; far too
	far off or stuck for good, it sinks into the ground and comes up beside them (never a jump you see). In
	the streets they are there while there is a fight, or for as long as they were called.

	Cost: one look at the foes a second quarter a Hunter, one MonsterAI.step a body; Graves.BODIES
	bodies on a whole server at most; a body that falls is kept for the next of its kind.
]]
local Risen = {}

local STEP = 0.25
local V = Vector3.new
Risen.GROUP = "Raised"

-- how they are led
Risen.TUNE = {
	sight = 80, -- they go for foes this near their Hunter
	wakes = 50, -- and for one that hasn't noticed anybody yet when it is this near
	leash = 95, -- further off than this, they come up beside them again
	storey = 13, -- (or that much higher or lower for a moment)
	apart = 7, -- a foe that has one of them already seems this much further off
	hold = 3, -- a foe one of them strikes stays with it this long
	holdBoss = 2.5, holdEvery = 11, -- (a boss only a great one can hold, and only now and then)
	idle = 9, -- in the streets they go down again this long after the last foe
	again = 3, -- the Vigil: up again after this
	pool = 10, -- bodies kept for later
	stuck = 3.6,
	again_ = 7, -- seconds before the same one is fetched once more (not if it is lost altogether)
	lost = 150,
	under = 0.5, -- seconds it takes to sink (client/MonsterAnim: "Burrowed")
	lead = 36, -- how fast they run after you
	note = 20, -- seconds between two words about empty MP
	charge = 30, -- and at a foe further off than `chargeFrom`
	chargeFrom = 14,
}

local made: boolean? = nil
local function group(): boolean
	if made == nil then
		made = pcall(function()
			local P = game:GetService("PhysicsService")
			local Steady = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Steady")) :: any
			Steady.groups()
			P:RegisterCollisionGroup(Risen.GROUP)
			-- (not solid to each other: a few that came up in one spot wedged and never moved again. Hunter/GraveRanks keeps them apart)
			P:CollisionGroupSetCollidable(Risen.GROUP, Risen.GROUP, false)
			P:CollisionGroupSetCollidable(Risen.GROUP, Steady.GROUP, false)
			P:CollisionGroupSetCollidable(Risen.GROUP, Steady.SOLID, false)
			P:CollisionGroupSetCollidable(Risen.GROUP, Steady.PEOPLE, false)
		end)
	end
	return made == true
end

function Risen.install(PW: any, H: any, L: any, T: any, R: any): any
	local Hunter = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Graves = require(Hunter:WaitForChild("Graves")) :: any
	local Joins: { any } = {}
	pcall(function()
		Joins = (require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("MonarchTales")) :: any).JOINS
	end)
	local Ranks = require(Hunter:WaitForChild("GraveRanks")) :: any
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
	local leaving: { any } = {} -- (bodies on their way down)
	local serial = 0
	local bodies = 0
	U.roll = math.random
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
		-- (the life itself, not the mark on the body: that one comes a moment after a rank from the mod menu)
		local rank = math.clamp(tonumber(L.rankOf(session)) or 1, 1, 6)
		local tier = up.tierOf(session)
		return session, rank, tier, tier >= 3
	end
	U.able = able
	-- how many come along: by rank, and a Monarch has all six (Graves.LINE)
	local function placesOf(session: any): number
		local rank = L.rankOf(session)
		return Graves.places(rank, L.up().tierOf(session) >= 3)
	end
	U.places = placesOf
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
		-- (one that asked to come along, in a card of this life: Games/BitLeveling/MonarchTales, JOINS)
		local life = L.lifeOf and L.lifeOf(session)
		for _, j in (if life and type(life.flags) == "table" then Joins else {}) do
			if life.flags[j.flag] and not life.flags[j.flag .. "_here"] then
				local k = rec.graves or Graves.clean(nil)
				local there, used, new = false, {}, 1
				for _, e in k.list do
					there = there or (e.k == j.kind and e.n == j.name)
					used[e.id] = true
				end
				while used[new] do
					new += 1
				end
				if there or #k.list < Graves.slots(L.up().tierOf(session)) then
					if not there then
						table.insert(k.list, { id = new, k = j.kind, r = j.rank, n = j.name, s = 1, e = j.elite, kills = 0 })
						Graves.put(k, new, placesOf(session))
					end
					rec.graves = k
					life.flags[j.flag .. "_here"] = true
				end
			end
		end
		if not rec.graves and make then
			rec.graves = Graves.clean(nil)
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
				d.Color, d.Brightness, d.Range = GLOW, 0.4, math.min(d.Range, 7) -- (ten of them stand in one spot)
			end
		end
	end
	-- how far its body reaches from its middle, at size 1 (Hunter/MonsterKit: its own model)
	local halves: { [string]: number } = {}
	function U.half(kind: string, look: string?): number
		local key = kind .. "|" .. tostring(look)
		if not halves[key] then
			local h = 2
			pcall(function()
				local own = look and MonsterKit.forBoss(look)
				local d = MonsterKit.design(if own and MonsterKit.has(own) then own else kind)
				local x, z = 0, 0
				for _, m in d.meshes do
					if m.phase ~= 2 then
						x = math.max(x, math.abs(m.at.X) + m.size.X / 2)
						z = math.max(z, math.abs(m.at.Z) + m.size.Z / 2)
					end
				end
				h = math.max(1, x, z * 0.85)
			end)
			halves[key] = h
		end
		return halves[key]
	end
	local function scaleOf(e: any): number
		local def = Monsters.DEFS[e.k]
		local size = math.max(0.4, def and def.size or 1)
		local most = (if e.g then Graves.TALL else Graves.TALL_ONE) / size
		-- (a broad one, or one with wings: never wider than a hall's half)
		local half = U.half(e.k, e.l)
		return math.min(tonumber(e.s) or 1, math.max(0.25, math.min(most, Graves.WIDE / math.max(0.5, half * size))))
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
		return { key = key, model = model, hum = hum, speed = hum.WalkSpeed, size = (Monsters.DEFS[e.k].size or 1) * s,
			wide = math.clamp(U.half(e.k, e.l) * (Monsters.DEFS[e.k].size or 1) * s * 0.8, 1.1, Graves.WIDE) }
	end
	local function store(b: any)
		b.model.Parent = nil
		for _, a in { "Burrowed", "RisenBy", "RisenAt", "Great", "Charging", "Warded", "Enraged", "Empowered", "Disguised", "BlowTime" } do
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
	local function park(r: any, slow: boolean?)
		-- (its body goes back for the next of its kind; its record may live on. slow: once it is under the ground)
		local b = r.body
		if not b then
			return
		end
		r.body, r.shown, r.moving, r.place = nil, false, nil, nil
		bodies -= 1
		if r.footing then
			r.footing.part:Destroy()
			r.footing = nil
			local root = b.model.PrimaryPart
			if root then
				root.CanCollide = true
			end
		end
		if slow then
			b.model:SetAttribute("Burrowed", true)
			pcall(function()
				b.hum:MoveTo(b.model.PrimaryPart.Position)
			end)
			table.insert(leaving, { b = b, t = clock.now + TUNE.under + 0.15 })
		else
			store(b)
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
	-- who takes up room: theirs, their Hunter, and every other Hunter near.
	-- how: "now" where each stands, "goal" where each is going, nil both
	-- (where everybody is, read once a look: asked for each of them about each of them, it was most of what a look cost)
	local hunters: any = { at = -1, list = {} }
	local function spotOf(r: any): Vector3?
		if r.spotAt ~= clock.now then
			local p = r.model.PrimaryPart
			r.spotAt, r.spot = clock.now, p and p.Position
		end
		return r.spot
	end
	local function others(st: any, but: any, how: string?): { any }
		local out = {}
		for _, r in st.list do
			if r ~= but and r.body then
				local p = not r.moving and (how ~= "goal" or not r.place) and spotOf(r)
				if r.moving then
					table.insert(out, { p = r.moving.at, w = r.wide, of = r })
				elseif p then
					table.insert(out, { p = p, w = r.wide, of = r })
				end
				if r.place and how ~= "now" and not r.moving then
					table.insert(out, { p = r.place, w = r.wide })
				end
			end
		end
		if hunters.at ~= clock.now then
			hunters = { at = clock.now, list = {} }
			for player in H.walking do
				local _, _, root = body(player)
				if root then
					table.insert(hunters.list, { p = root.Position, w = Ranks.OWN - Ranks.GAP })
				end
			end
		end
		for _, h in hunters.list do
			table.insert(out, h)
		end
		return out
	end
	-- (everybody's place as it is now, one list a look for the whole army: whoever asks passes over itself)
	local function crowd(st: any): { any }
		if st.crowdAt ~= clock.now then
			local out = others(st, nil, "now")
			st.crowdAt, st.crowd = clock.now, out
		end
		return st.crowd
	end
	-- the nearest place to `want` that is nobody's, on this side of the walls
	local function roomAt(st: any, r: any, want: Vector3): Vector3
		local _, _, root = body(st.player)
		local from = if root then root.Position else want
		local looks = 0
		return Ranks.free(want, r.wide, others(st, r), function(p: Vector3): boolean
			looks += 1
			if looks > 14 then
				return true
			end
			local way = flat(p - from)
			if way.Magnitude < 1 then
				return true
			end
			local free = way.Magnitude
			pcall(function()
				free = H.clearDistance(from, way.Unit, way.Magnitude + math.min(2, r.wide))
			end)
			return free >= way.Magnitude - 0.5
		end)
	end
	local function set(r: any, at: Vector3, floor: number, look: Vector3?)
		local root = r.model.PrimaryPart
		local y = floor + (r.hum.HipHeight or 2) + root.Size.Y / 2 + 0.05
		local p = V(at.X, y, at.Z)
		local face = look and flat(look)
		r.spotAt = nil
		if states[r.owner] then
			states[r.owner].crowdAt = nil
		end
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
			r.size, r.wide = b.size, b.wide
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
			r.def, r.baseCd, r.baseReach = def, def.cd, def.reach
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
		r.moving, r.place, r.via = nil, nil, nil
		r.model:SetAttribute("Burrowed", nil) -- (RisenAt: it comes up out of the ground there, client/MonsterAnim)
		at = roomAt(st, r, at)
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
			if how ~= "away" then
				say(st.player, how or "sink", { at = v3t(V(p.X, floor, p.Z)), r = 2 + r.size * 1.6, great = r.e.g })
			end
		end
		park(r, how == nil or how == "sink" or how == "away")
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
			park(r, true)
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
		st = { player = player, list = {}, echoes = {}, guests = {}, look = V(0, 0, -1), nextT = 0, foeAt = 0, kills = 0, trail = {}, asks = 0 }
		-- (where they stand from the start: whoever is raised first in a Gate doesn't go down again at once)
		local w = H.walking[player]
		st.room = w and w.dungeon
		states[player] = st
		return st
	end
	function U.of(player: any): any
		return states[player]
	end
	-- -> the ordinary ones, the first of the great ones (one raised just now, else the strongest that is up), how many great ones
	function U.standing(st: any): (number, any, number)
		local n, great, best, many = 0, nil, -1, 0
		for _, r in st.list do
			if r.e.g then
				many += 1
				local w = Graves.worth(r.e, st.rank or 1) + r.e.g * 10 + (if r.body then 100 else 0) + (table.find(st.guests, r.e) or 0) * 1000
				if w > best then
					great, best = r, w
				end
			elseif not r.till then
				n += 1
			end
		end
		return n, great, many
	end
	-- those with you that no place was free for: they go when you leave
	function U.fresh(st: any): boolean
		for _, e in st.guests do
			if not e.id then
				return true
			end
		end
		return false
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
			local echo = { id = serial, at = V(p.X, floor, p.Z), e = e, till = clock.now + wait, room = w.dungeon, tries = Graves.TRIES[if g then 2 else 1] }
			table.insert(st.echoes, echo)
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
			H.tell(player, { echo = { id = serial, at = v3t(V(p.X, floor, p.Z)), left = wait, great = g, size = (m.def.size or 1) * scale, name = if g then e.n else nil, kind = e.k, look = e.l, chance = U.chance(player, echo) } })
			st.told = nil
		end
	end
	local function known(session: any, e: any): any
		local k = e.g and kept(session)
		for _, old in if k then k.list else {} do
			if old.k == e.k and old.l == e.l and old.n == e.n then
				return old
			end
		end
		return nil
	end
	-- how likely it gets up (one you keep already knows you: it always does)
	function U.chance(player: any, x: any): number
		local session, rank, tier = able(player)
		if not session or x.sure or known(session, x.e) then
			return 1
		end
		local k = kept(session)
		return Graves.chance(x.e, rank, tier, if k then k.luck[if x.e.g then 2 else 1] else 0)
	end
	local function odds(player: any, st: any)
		local out = {}
		for _, x in st.echoes do
			table.insert(out, { x.id, U.chance(player, x) })
		end
		if #out > 0 then
			H.tell(player, { echoOdds = out })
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
		table.insert(st.echoes, { id = serial, at = at, e = e, till = clock.now + 60, room = w and w.dungeon, sure = true, tries = 1 })
		st.foeAt = clock.now
		H.tell(player, { echo = { id = serial, at = v3t(at), left = 60, size = (def.size or 1) * 1.3, name = e.n, kind = kind, chance = 1 } })
		st.told = nil
		return true
	end

	-- the kept ones who come along now: the lineup, as it is saved
	local function lineup(session: any): { any }
		local k = kept(session)
		local out = {}
		for _, id in if k then Graves.fit(k.list, k.line, placesOf(session)) else {} do
			table.insert(out, Graves.of(k, id))
		end
		return out
	end
	-- the great ones who walk now: those raised just now (the newest first), then the chosen ones, the strongest
	-- first, no more than fit. The others of the lineup rest meanwhile
	local function greatsOf(session: any, st: any, line: { any }, rank: number): { [any]: boolean }
		local out: { [any]: boolean } = {}
		local left = Graves.greats(placesOf(session))
		for i = #st.guests, 1, -1 do
			if left > 0 then
				left -= 1
				out[st.guests[i]] = true
			else
				table.remove(st.guests, i)
			end
		end
		local chosen = {}
		for _, e in line do
			if e.g and not out[e] then
				table.insert(chosen, e)
			end
		end
		local function w(e: any): number
			return e.g * 10 + Graves.worth(e, rank)
		end
		table.sort(chosen, function(a, b)
			return if w(a) == w(b) then a.id < b.id else w(a) > w(b)
		end)
		for i = 1, math.min(left, #chosen) do
			out[chosen[i]] = true
		end
		return out
	end
	-- (whom they chose comes: of those raised on the way, the ones they keep anyway make room, the first one first)
	local function makeRoom(session: any, st: any)
		local n = #st.guests - Graves.greats(placesOf(session))
		for _, e in lineup(session) do
			n += if e.g and not table.find(st.guests, e) then 1 else 0
		end
		for i = 1, #st.guests do
			local e = st.guests[i]
			if n > 0 and e and e.id then
				st.guests[i] = false
				n -= 1
			end
		end
		for i = #st.guests, 1, -1 do
			if not st.guests[i] then
				table.remove(st.guests, i)
			end
		end
	end
	local function changed(session: any)
		local P2 = L.prog and L.prog()
		if P2 and P2.changed then
			pcall(P2.changed, session)
		end
	end
	-- kept for good, while there is room; into the lineup too, if a place for it is free there
	local function keep(session: any, e: any): boolean
		local k = kept(session, true)
		local tier = L.up().tierOf(session)
		if not k or #k.list >= Graves.slots(tier) then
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
		Graves.put(k, id, placesOf(session)) -- (nobody makes way for it: then it only waits in the window)
		changed(session)
		return true
	end
	U.keep = keep

	-- sent back, or only here for a fight: they are all to come now
	local function wake(player: any, session: any)
		local k = kept(session)
		if k then
			k.away = nil
		end
		local _ = player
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
		local n = U.standing(st)
		local raised, fed, ids = 0, 0, {}
		if #list > 0 then
			wake(player, session)
		end
		-- (the roll. It failed: the next one of its sort is a little likelier, and a great one can be tried once more)
		local got: { [any]: boolean } = {}
		local slips = {}
		local miss = { n = 0, left = 0 } :: any
		local function tried(x: any): boolean
			local i = if x.e.g then 2 else 1
			local k = kept(session, true)
			if U.roll() < U.chance(player, x) then
				got[x] = true
				if not x.sure and k then
					k.luck[i] = 0
				end
				return true
			end
			if k then
				k.luck[i] = math.min(Graves.LUCKY, k.luck[i] + 1)
			end
			x.tries -= 1
			miss.n += 1
			miss.name = if x.e.g then x.e.n else miss.name
			if x.tries > 0 then
				x.till = math.max(x.till, clock.now + 8)
				table.insert(st.echoes, x)
				miss.left += 1
				table.insert(slips, { v3t(x.at), x.id, true })
			else
				table.insert(ids, x.id)
				table.insert(slips, { v3t(x.at), x.id })
			end
			return false
		end
		for _, x in list do
			if x.e.g then
				local old = known(session, x.e)
				if not old and not tried(x) then
					continue
				end
				-- (the same boss again: the one you know gets up, with what it has learned)
				local e = x.e
				if old then
					old.r, old.s = math.max(old.r, e.r), e.s
					e = old
				else
					keep(session, e)
				end
				for _, r in table.clone(st.list) do
					if r.e == e then
						remove(st, r) -- (it gets up here, not where it stood)
					end
				end
				local line = lineup(session)
				local g = table.find(st.guests, e)
				if g then
					table.remove(st.guests, g)
				end
				if not table.find(line, e) then
					table.insert(st.guests, e) -- (no place for it: it walks with you for now, and the window says so)
				end
				-- (too many great ones with it: the weakest of the chosen ones rests for now)
				local on = greatsOf(session, st, line, rank)
				local rests = nil
				for _, r in table.clone(st.list) do
					if r.e.g and not r.till and not on[r.e] then
						rests = rests or r.e.n
						lower(st, r, "away")
						remove(st, r)
					end
				end
				add(st, e, x.at, x.at.Y)
				raised += 1
				H.tell(player, { raised = { great = e.n, kept = e.id ~= nil, rests = rests } })
			else
				if n >= cap then
					-- (the weakest makes way for a better one; else it mends whoever needs it most)
					local worst, ww = nil, math.huge
					for _, r in st.list do
						if not r.e.g and not r.till and not r.e.id then
							local s = Graves.worth(r.e, rank)
							if s < ww then
								worst, ww = r, s
							end
						end
					end
					if worst and Graves.worth(x.e, rank) > ww + 0.12 then
						if not tried(x) then
							continue
						end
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
				if n < cap and not got[x] and not tried(x) then
					continue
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
		if miss.n > 0 then
			miss.slips = slips
			H.tell(player, { raiseMiss = miss })
			say(player, "slip", { at = slips[1][1], spots = (function()
				local out = {}
				for i = 1, math.min(#slips, 6) do
					out[i] = slips[i][1]
				end
				return out
			end)() })
		end
		if raised + miss.n > 0 then
			changed(session)
			odds(player, st)
		end
		if raised > 0 then
			-- (one move for all of them: the client draws it from their hand to each of the places)
			local spots = {}
			for _, x in list do
				if #spots < 10 and (got[x] or x.e.g) then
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
				say(player, "dust", { at = v3t(was - V(0, (r.hum.HipHeight or 2) + r.model.PrimaryPart.Size.Y / 2, 0)), r = 2 + r.size * 1.6, small = true })
			end
			rise(st, r, p, floorAt(p, base), at - p, true)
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
			r.place = nil
			at = Ranks.free(at, r.wide, others(st, r))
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
		elseif r.e.id or r.e.g then
			local rest = if r.e.g then Graves.REST else Graves.REST_ONE
			r.fallen, r.hp = clock.now + rest, 1
			if r.e.g then
				H.tell(r.owner, { risenDown = { name = r.e.n, back = rest } })
			end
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
				local p = H.monsterPos(m)
				if not p or (p - root.Position).Magnitude > TUNE.wakes then
					continue
				end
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
		-- (every step of theirs goes through here: to a place that is nobody else's, and round whoever is on the way)
		move = function(m: any, pos: Vector3)
			local here = spotOf(m)
			local st = states[m.owner]
			if here and st and m.body then
				local d = flat(pos - here).Magnitude
				local foe = m.target and H.monsterPos(m.target)
				local near = crowd(st)
				if foe and d > 0.6 and (m.busyUntil or 0) <= clock.now then
					-- (round the foe, as far off as it strikes from. The places of the rest are taken, and a place
					-- once found is theirs while the foe is in reach of it: nobody runs round it without a reason)
					local off = flat(pos - foe).Magnitude
					local melee = off < m.def.reach
					local body_ = math.min(6, ((m.target.def and m.target.def.size) or 1) * 1.2)
					local R = math.max(if melee then m.baseReach * 0.8 else off, body_ + m.wide * 0.5)
					if off < 60 then
						local claims = others(st, m, "goal")
						local was = if m.placeBy == m.target then m.place else nil
						local to = if was then flat(was - foe).Magnitude else 0
						local gap = flat(here - foe).Magnitude
						if melee and gap < R + 1 and gap > math.min(R - 2, body_ + 0.5) and Ranks.clear(here, m.wide, claims) then
							pos, m.def.reach = here, m.baseReach -- (it stands well)
						elseif was and to > body_ and to < (m.placeR or R) + 1.2 and Ranks.clear(was, m.wide, claims) then
							pos = V(was.X, pos.Y, was.Z)
						else
							local p, far = Ranks.ring(foe, R, here, m.wide, claims, if melee then m.baseReach + 9 else nil)
							pos, m.placeR = V(p.X, pos.Y, p.Z), far
							-- (in the second row: its arm is that much longer)
							m.def.reach = if melee then math.max(m.baseReach, far + 1.5) else m.baseReach
						end
						m.placeBy = m.target
						d = flat(pos - here).Magnitude
					end
					m.place = pos
				end
				if (m.busyUntil or 0) <= clock.now then
					if d <= 0.9 then
						pos = here
					end
					local inside
					pos, inside = Ranks.apart(here, pos, m.wide, near, foe == nil, m)
					if inside == 0 and foe and d < 14 then
						m.hum.WalkSpeed = math.min(m.hum.WalkSpeed, math.max(10, d * 4)) -- (to its place, not past it)
					end
				elseif foe and d > 1 then
					-- (a dive, a leap or a charge: it comes down beside its own, never on one of them. Two that leap
					-- in the same moment know of each other's spot)
					pos = Ranks.free(pos, m.wide, others(st, m, "goal"))
					m.place = pos
				end
			end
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

	-- where each of them walks: a place for everybody, by how broad they are (Hunter/GraveRanks). Worked out
	-- again when somebody comes or goes, and when the hall gets narrower or wider
	local function seats(st: any, root: any, now: number)
		local look = st.look
		local side = V(-look.Z, 0, look.X)
		if now >= (st.roomAt or 0) then
			st.roomAt = now + 1
			local function free(way: Vector3, most: number): number
				local n = most
				pcall(function()
					n = H.clearDistance(root.Position, way, most)
				end)
				return if n >= most - 0.5 then 99 else math.floor(n / 2) * 2 + 1.5
			end
			st.space = { right = free(side, 30), left = free(-side, 30) }
		end
		local wides, who, key = {}, {}, { tostring(st.space.left), tostring(st.space.right) }
		for _, r in st.list do
			if not r.till and not r.fallen and not r.tired and (r.body or not st.hidden) then
				r.wide = r.wide or math.clamp(U.half(r.e.k, r.e.l) * (Monsters.DEFS[r.e.k].size or 1) * scaleOf(r.e) * 0.8, 1.1, Graves.WIDE)
				table.insert(wides, r.wide)
				table.insert(who, r)
				table.insert(key, r.id)
			end
		end
		local k = table.concat(key, ",")
		if k ~= st.seatKey then
			st.seatKey = k
			for i, p in Ranks.field(wides, st.space) do
				who[i].seat = p
			end
		end
	end
	local function seat(st: any, root: any, r: any): Vector3
		local look = st.look
		local side = V(-look.Z, 0, look.X)
		local p = r.seat or { 0, 7 + (r.wide or 2) }
		return root.Position + side * p[1] - look * p[2]
	end
	-- a wall between: the way their Hunter went, from the last spot of it they can see
	local function along(st: any, r: any, here: Vector3, at: Vector3, now: number): Vector3
		if now < (r.viaAt or 0) then
			return r.via or at
		end
		r.viaAt = now + 0.7
		local function open(p: Vector3): boolean
			local way = flat(p - here)
			if way.Magnitude < 3 then
				return true
			end
			local n = way.Magnitude
			pcall(function()
				n = H.clearDistance(here, way.Unit, way.Magnitude)
			end)
			return n >= way.Magnitude - 3
		end
		r.via = nil
		if not open(at) then
			for i = #st.trail, math.max(1, #st.trail - 11), -2 do
				local p = st.trail[i]
				if flat(p - here).Magnitude > 3 and open(p) then
					r.via = V(p.X, at.Y, p.Z)
					break
				end
			end
		end
		return r.via or at
	end
	local function lead(st: any, r: any, root: any, now: number)
		local here = spotOf(r) :: Vector3
		local at = seat(st, root, r)
		local gap = flat(at - here).Magnitude
		r.target, r.place = nil, nil
		r.def.reach = r.baseReach
		-- (nobody stands in anybody: whoever does goes on till there is room)
		local crowded = false
		for _, o in crowd(st) do
			if o.of ~= r and flat(o.p - here).Magnitude < (o.w + r.wide) * 0.92 then
				crowded = true
				break
			end
		end
		if gap > (if r.walks then 1.2 else 4.5) or crowded then
			r.walks = gap > 1.2
			r.hum.WalkSpeed = math.clamp(gap * 1.6, math.max(10, r.body.speed), TUNE.lead)
			ctx.move(r, if gap > 10 then along(st, r, here, at, now) else at)
		elseif r.walks ~= nil then
			r.walks = nil
			r.hum:MoveTo(here)
		end
		-- (nothing to do: they mend a little)
		if now - (r.lastHurt or 0) > 4 then
			r.hum.Health = math.min(r.hum.MaxHealth, r.hum.Health + r.hum.MaxHealth * 0.06 * STEP)
		end
	end
	local function soleOf(r: any, p: Vector3): Vector3
		return V(p.X, p.Y - (r.hum.HipHeight or 2) - r.model.PrimaryPart.Size.Y / 2, p.Z)
	end
	-- far too far off, a floor off, or stuck for good: into the ground where it is, and up beside them. Nothing is
	-- thrown about and nothing shines: it sinks, and a moment later it comes up (the second half: surface)
	local function astray(st: any, r: any, root: any, now: number): boolean
		local here = spotOf(r) :: Vector3
		local off = here - root.Position
		local goal = r.target and H.monsterPos(r.target)
		local far = flat(off).Magnitude
		local lost = far > TUNE.leash or here.Y < root.Position.Y - 45
		if math.abs(off.Y) > TUNE.storey + r.size * 3 then
			r.storeyAt = r.storeyAt or now
			lost = lost or now - r.storeyAt > 2.5
		else
			r.storeyAt = nil
		end
		-- (is it getting anywhere?)
		local to = if goal then flat((goal :: Vector3) - here).Magnitude - r.def.reach - 4 elseif r.walks then flat(seat(st, root, r) - here).Magnitude - 9 else 0
		local patience = TUNE.stuck
		if to > 0 and goal then
			-- (one of its own between it and the foe: it waits its turn a while longer before it counts as stuck)
			local mine = flat((goal :: Vector3) - here).Magnitude
			for _, o in crowd(st) do
				if o.of ~= r and flat(o.p - here).Magnitude < o.w + r.wide + 4 and flat((goal :: Vector3) - o.p).Magnitude < mine then
					patience = TUNE.stuck * 1.45
					break
				end
			end
		end
		if to > 0 and (r.busyUntil or 0) < now then
			if r.lastPos and flat(here - r.lastPos).Magnitude > 1.4 or not r.lastPos then
				r.lastPos, r.stuckAt = here, now
			elseif now - (r.stuckAt or now) > patience then
				lost = true
				U.count.stuck += 1
			end
		else
			r.lastPos = nil
		end
		if not lost or (far < TUNE.lost and now - (r.fetched or -99) < TUNE.again_) then
			return false
		end
		r.fetched = now
		U.count.moved += 1
		local floor = root.Position.Y - 3
		local at
		if goal and math.abs((goal :: Vector3).Y - root.Position.Y) < 20 and flat((goal :: Vector3) - root.Position).Magnitude < TUNE.sight then
			at = spot(goal :: Vector3, (flat(root.Position - (goal :: Vector3)) + V(0.01, 0, 0)).Unit, r.def.reach * 0.8 + r.size)
		else
			at = seat(st, root, r)
		end
		say(st.player, "dust", { at = v3t(soleOf(r, here)), r = r.wide, small = true })
		r.hum:MoveTo(here)
		r.model:SetAttribute("Burrowed", true)
		r.shown, r.target, r.place = false, nil, nil
		r.moving = { at = roomAt(st, r, at), floor = floor, till = now + TUNE.under }
		r.busyUntil = now + 1.4
		return true
	end
	local function surface(st: any, r: any, root: any)
		local at = r.moving.at
		-- (they went on meanwhile: beside them where they are now)
		if flat(at - root.Position).Magnitude > 40 then
			at = seat(st, root, r)
		end
		rise(st, r, at, floorAt(at, root.Position.Y - 3), st.look, true)
		local p = posOf(r)
		if p then
			say(st.player, "dust", { at = v3t(soleOf(r, p)), r = r.wide, small = true })
		end
	end

	-- what they ask of their Hunter's MP each second (a part of the whole bar; server/HunterLive init: manaOf)
	local function asks(st: any, rank: number, now: number): number
		local calm = now - st.foeAt > 5
		local n = 0
		for _, r in st.list do
			if r.body and not r.till then
				n += Graves.drain(r.e, rank, calm)
			end
		end
		return n
	end
	function U.drain(player: any): number
		local st = states[player]
		return if st then st.asks else 0
	end
	-- empty: the weakest goes back first, one at a time; once there is MP again they come back the same way
	local function pay(st: any, rank: number, now: number)
		st.asks = asks(st, rank, now)
		local mana = H.mana and H.mana(st.player)
		if not mana or mana.max <= 0 then
			return
		end
		if mana.cur < mana.max * Graves.DRY then
			st.dryAt = st.dryAt or now
			if now - st.dryAt >= 1.5 then
				local worst, ww, n = nil, math.huge, 0
				for _, r in st.list do
					if r.body and not r.till and not r.moving then
						local w = Graves.worth(r.e, rank) + (r.e.g or 0) * 10
						n += 1
						if w < ww then
							worst, ww = r, w
						end
					end
				end
				if worst then
					st.dryAt = now + 1 -- (the next one a good while later)
					worst.tired = true
					lower(st, worst, "away")
					st.told = nil
					if now - (st.saidDry or -99) > TUNE.note then
						st.saidDry = now
						H.tell(st.player, { risenTired = { name = worst.e.n, last = n == 1 } })
					end
				end
			end
		else
			st.dryAt = nil
			if mana.cur >= mana.max * Graves.WET and now >= (st.backAt or 0) then
				local best, bw = nil, -1
				for _, r in st.list do
					local w = if r.tired then Graves.worth(r.e, rank) + (r.e.g or 0) * 10 else -1
					if w > bw then
						best, bw = r, w
					end
				end
				if best then
					best.tired, st.backAt, st.told = nil, now + 2, nil
				end
			end
		end
	end

	local function tell(st: any, rank: number, tier: number, crowned: boolean)
		local n, great, many = U.standing(st)
		local g = nil
		if great then
			local down = great.fallen and math.max(0, math.ceil(great.fallen - clock.now)) or nil
			g = { name = great.e.n, hp = if great.body then math.floor(great.hum.Health / great.hum.MaxHealth * 20 + 0.5) / 20 else 0, back = down, more = if many > 1 then many - 1 else nil }
		end
		local echoes = 0
		local _, _, root = body(st.player)
		for _, x in st.echoes do
			if root and (x.at - root.Position).Magnitude <= Graves.REACH then
				echoes += 1
			end
		end
		local session = L.sessions[st.player]
		local k = session and kept(session)
		local mana = H.mana and H.mana(st.player)
		local tired = 0
		for _, r in st.list do
			tired += if r.tired then 1 else 0
		end
		local v = {
			n = n, max = math.max(n, math.min(Graves.cap(rank, tier, crowned), room())), near = echoes, great = g, fresh = U.fresh(st) or nil,
			kept = if k then #k.list else 0, away = (k and k.away) or nil, tired = if tired > 0 then tired else nil,
			up = #U.list(st.player) > 0 or nil, mp = if mana then math.floor(mana.max * st.asks * 10 + 0.5) / 10 else 0,
		}
		local said = string.format("%d/%d/%d/%d/%s/%s/%s/%s/%d/%s/%s/%s/%.1f", v.n, v.max, many, v.near, tostring(g and g.name), tostring(g and g.hp), tostring(g and g.back), tostring(v.fresh), v.kept, tostring(v.away), tostring(v.tired), tostring(v.up), v.mp)
		if said ~= st.told then
			st.told = said
			H.tell(st.player, { risen = v })
		end
	end

	-- (what breaks, once, in the players' log as well: client/init prints it)
	local said: { [string]: boolean } = {}
	local function trouble(words: string)
		if not said[words] then
			said[words] = true
			warn("[Risen] " .. words)
			pcall(function()
				game:GetService("ReplicatedStorage"):SetAttribute("LifeSimTrouble", string.sub(words, 1, 600))
			end)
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
			for _, r in table.clone(st.list) do
				if r.body then
					r.hp = r.hum.Health / math.max(1, r.hum.MaxHealth)
					park(r)
				end
				r.dungeon = st.room
			end
			-- (a great one raised on the way comes along only till here; one you couldn't keep as long as you are in a Gate)
			for i = #st.guests, 1, -1 do
				if st.guests[i].id or not w.dungeon then
					table.remove(st.guests, i)
				end
			end
			st.trail = {}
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
		local last = st.trail[#st.trail]
		if not last or flat(root.Position - last).Magnitude > 7 then
			table.insert(st.trail, root.Position)
			if #st.trail > 24 then
				table.remove(st.trail, 1)
			end
		end
		local line = lineup(session)
		if #st.list == 0 and #line == 0 then
			st.asks = 0
			tell(st, rank, tier, crowned)
			return
		end
		-- the kept ones they chose come along, and the great ones raised just now
		local on = greatsOf(session, st, line, rank)
		local have: { [any]: any } = {}
		for _, r in table.clone(st.list) do
			if (if r.e.g then not r.till and not on[r.e] else r.e.id and not table.find(line, r.e)) then
				lower(st, r, "sink")
				remove(st, r)
			else
				have[r.e] = r
			end
		end
		for _, e in line do
			if not have[e] and (not e.g or on[e]) then
				serial += 1
				strength(st)
				local _, hp = Graves.share(e, rank)
				table.insert(st.list, {
					risen = true, id = serial, owner = player, e = e, class = "tanker", kind = e.k, rank = e.r, takes = Graves.TAKES,
					maxHp = math.floor((st.health or 100) * hp), hp = 1, cool = 0, born = now, dungeon = st.room,
				})
				st.told = nil
			end
		end
		pay(st, rank, now)
		local k = kept(session)
		local foes = foesOf(st, root)
		st.foes = foes
		if #foes > 0 then
			st.foeAt = now
		end
		local arena = L.arena()
		local hide = if k and k.away then "away"
			elseif arena and arena.of and arena.of(player) then "duel"
			elseif not w.dungeon and (ch:GetAttribute("AtHome") or player:GetAttribute("PlaceInside")) or ch:GetAttribute("Riding") then "home" -- (a mark of home still on you in a Gate never keeps them in the ground there)
			elseif not w.dungeon and not st.called and #foes == 0 and now - st.foeAt > TUNE.idle then "streets"
			elseif (st.arrive or 0) > now then "door"
			else nil
		st.hidden = hide
		local most = room() + 1
		local up, slow = 0, 0
		seats(st, root, now)
		local taken: { [any]: number } = {}
		local function one(r: any)
			if r.till and r.till <= now then
				if r.body then
					lower(st, r, "crumble")
				end
				remove(st, r)
				return
			end
			if hide then
				if r.body then
					lower(st, r, "away")
				end
				return
			end
			if r.tired then
				return
			end
			if r.fallen then
				if r.fallen > now then
					return
				end
				r.fallen = nil
				st.told = nil
			end
			up += 1
			if up > most and not r.e.id then -- (whoever is in the lineup comes, however full the server is)
				if r.body then
					lower(st, r, "sink")
				end
				return
			end
			if not r.body then
				-- (one after the other, out of the ground: no heap of them at once)
				slow += 1
				if slow > 3 then
					return
				end
				local p = seat(st, root, r)
				rise(st, r, p, floorAt(p, root.Position.Y - 3), st.look, true)
				return
			end
			if r.moving then
				if now >= r.moving.till then
					surface(st, r, root)
				end
				return
			end
			hasten(st, r, now)
			local m = pick(st, r, foes, taken)
			r.target = m
			if m then
				taken[m] = (taken[m] or 0) + 1
			end
			if astray(st, r, root, now) then
				return
			end
			local pos = m and H.monsterPos(m)
			if m and pos then
				r.walks = nil
				-- (the hall's pillars and ledges are its own foe's to know)
				r.obstacles, r.ledge = m.obstacles, m.ledge
				local reachTo = (pos - (spotOf(r) :: Vector3)).Magnitude - math.max(0, (m.def and m.def.size or 1) - 1) * 1.6
				r.hum.WalkSpeed = math.max(r.body.speed * 1.15, if reachTo > TUNE.chargeFrom then TUNE.charge else 17) * (if (st.hasteTill or 0) > now then 1.2 else 1)
				local ok, err = pcall(MonsterAI.step, r, m, "monster", pos, math.max(0.5, reachTo), ctx)
				if not ok then
					if not r.warned then
						r.warned = true
						trouble(tostring(r.e.k) .. ": " .. tostring(err))
					end
					r.hum:MoveTo(pos)
				end
				-- (busy with a blow, and one of its own came to stand in it: a step aside while it strikes)
				if (r.busyUntil or 0) > now and not r.model:GetAttribute("Airborne") then
					local here = spotOf(r) :: Vector3
					for _, o in crowd(st) do
						if o.of ~= r and flat(o.p - here).Magnitude < (o.w + r.wide) * 0.8 then
							r.hum:MoveTo((Ranks.apart(here, here, r.wide, crowd(st), true, r)))
							break
						end
					end
				end
			else
				lead(st, r, root, now)
			end
		end
		for _, r in table.clone(st.list) do
			local ok, err = pcall(one, r)
			if not ok then
				trouble("one of the raised (" .. tostring(r.e.k) .. "): " .. tostring(err))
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
		for i = #leaving, 1, -1 do
			if leaving[i].t <= now then
				store(table.remove(leaving, i).b)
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
			if not ok then
				trouble("the raised: " .. tostring(err))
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

	-- ── the key: all of them up (in the streets as well), or all of them into the ground ──
	function U.toggle(player: any, to: any?): any
		local session = able(player)
		local st = session and stateOf(player)
		if not session or not st then
			return { ok = false, error = "Only a Gravecaller can do that." }
		end
		if clock.now < (st.toggleAt or 0) then
			return { ok = false }
		end
		st.toggleAt = clock.now + 0.8
		local k = kept(session, true)
		if #st.list == 0 and #lineup(session) == 0 then
			return { ok = false, empty = true, error = if k and #k.list > 0 then "Your lineup is empty. Put somebody in it." else "You have nobody yet. Beat a monster and raise it." }
		end
		local up = #U.list(player) > 0
		local call = if to == "call" then true elseif to == "away" then false else not up
		local why = nil
		if call then
			if k then
				k.away = nil
			end
			st.called = true
			if st.hidden == "duel" or st.hidden == "home" then
				why = "They wait outside. They come once you are on your own feet out there."
			end
			for _, r in st.list do
				r.tired = nil
			end
			local _, _, root = body(player)
			if root and not why then
				say(player, "call", { at = v3t(root.Position) })
			end
		else
			if k then
				k.away = true
			end
			st.called = nil
		end
		st.told = nil
		changed(session)
		return { ok = true, on = call, error = why }
	end

	-- ── the window (client/UI/Barrow): who is kept, who comes along ──
	function U.view(player: any): any
		local session, rank, tier, crowned = able(player)
		if not session then
			return nil
		end
		local k = kept(session) or Graves.clean(nil)
		local st = states[player]
		local mana = H.mana and H.mana(player)
		local bar = if mana then mana.max else 0
		local function card(e: any, r: any): any
			local def = Monsters.DEFS[e.k]
			return {
				id = e.id, kind = e.k, look = e.l, name = e.n, was = def and def.name or "", rank = e.r, great = e.g, elite = e.e, kills = e.kills or 0, grade = Graves.grade(e.kills),
				rests = r and r.fallen and math.max(1, math.ceil(r.fallen - clock.now)) or nil, up = (r and r.body ~= nil) or nil, tired = (r and r.tired) or nil,
				mp = math.floor(bar * Graves.drain(e, rank) * 10 + 0.5) / 10, scale = scaleOf(e),
			}
		end
		local list, now_ = {}, {}
		local line = lineup(session)
		local on = if st then greatsOf(session, st, line, rank) else nil
		for _, e in k.list do
			local r = nil
			for _, x in if st then st.list else {} do
				if x.e == e then
					r = x
				end
			end
			local c = card(e, r)
			c.waits = (e.g and on and not on[e] and table.find(line, e) and true) or nil -- (one raised just now walks in its place)
			table.insert(list, c)
		end
		-- (those who walk with you for now: each can be kept)
		for _, r in if st then st.list else {} do
			if not r.e.id and not r.till then
				local c = card(r.e, r)
				c.raised = r.id
				table.insert(now_, c)
			end
		end
		local n = if st then (U.standing(st)) else 0
		local places = placesOf(session)
		return {
			list = list, line = Graves.fit(k.list, k.line, places), places = places, mostPlaces = Graves.MOST, greats = Graves.greats(places), rank = rank,
			slots = Graves.slots(tier), most = Graves.slots(3), n = n, cap = math.min(Graves.cap(rank, tier, crowned), room()),
			now = now_, away = k.away, out = #U.list(player) > 0, mp = math.floor(bar * (if st then st.asks else 0) * 10 + 0.5) / 10,
		}
	end
	function U.choose(player: any, op: any, id: any, out: any?): any
		local session, rank = able(player)
		local k = session and kept(session, true)
		if not session or not k then
			return { ok = false, error = "Only a Gravecaller can do that." }
		end
		local st = stateOf(player)
		local e = Graves.of(k, id)
		local gone = { ok = false, error = "That one isn't here any more.", graves = U.view(player) }
		if op == "in" and e then
			local ok, why = Graves.put(k, id, placesOf(session), out)
			if not ok then
				return { ok = false, error = why, graves = U.view(player) }
			end
			local g = table.find(st.guests, e)
			if g then
				table.remove(st.guests, g)
			end
			makeRoom(session, st)
		elseif op == "fill" then
			local n, why = Graves.fill(k, placesOf(session), rank)
			if n == 0 then
				return { ok = false, error = why, graves = U.view(player) }
			end
			for i = #st.guests, 1, -1 do
				if table.find(lineup(session), st.guests[i]) then
					table.remove(st.guests, i)
				end
			end
			makeRoom(session, st)
		elseif op == "out" and e then
			if not Graves.take(k, id, placesOf(session)) then
				return gone
			end
		elseif op == "free" and e then
			-- (gone for good)
			Graves.take(k, id)
			table.remove(k.list, table.find(k.list, e) :: number)
			local g = table.find(st.guests, e)
			if g then
				table.remove(st.guests, g)
			end
			for _, r in table.clone(st.list) do
				if r.e == e then
					lower(st, r, "sink")
					remove(st, r)
				end
			end
		elseif op == "keep" then
			local r = nil
			for _, x in st.list do
				if x.id == id and not x.e.id and not x.till then
					r = x
				end
			end
			if not r then
				return gone
			end
			if not keep(session, r.e) then
				return { ok = false, error = "Every place is taken. Let one go first.", graves = U.view(player) }
			end
			local g = table.find(st.guests, r.e)
			if g and table.find(lineup(session), r.e) then
				table.remove(st.guests, g)
			end
		elseif op == "call" or op == "away" then
			local res = U.toggle(player, op)
			res.graves = U.view(player)
			return res
		else
			return gone
		end
		changed(session)
		st.told = nil
		return { ok = true, graves = U.view(player) }
	end
	if group() then
		Npcs.solid = (require(Hunter:WaitForChild("Steady")) :: any).SOLID -- (NPC Hunters: they walk through each other)
	end
	return U
end

return Risen
