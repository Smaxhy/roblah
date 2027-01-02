--!optimize 2
--[[
	WHAT A HUNTER CALLS UP HAS A BODY (BitLeveling, client). A wolf, a bear, a stag, a hawk, a knight, a
	guardian of stone: mana given the shape of a beast or a warrior (the fallen a Gravecaller raises are
	bodies of the server's own: client/Raised). Each is
	one of the monsters' own models, as Roblox's own shapes on its joints (Hunter/MonsterKit's bones,
	Hunter/MonsterSolids' shapes: no mesh and no picture is needed), in the colours of the move, and it
	walks, strikes and beats its wings by the same motions as they do (client/MonsterAnim).

		CalledBodies.kindOf(ability, style, form) -> "wolf"      which body a move calls
		CalledBodies.new(kind, o) -> body?     nil where there is none: the caller draws its own then
		    o  { at = the floor under it, dir, pal = { core, glow, dark }, parent, life = seconds,
		         n = which of a pack it is (each is another of its kind), pack = how many come,
		         mine = your own?, from = the floor it runs up from }
		body:go(to, dir?)       it is there half a second from now (the server says so twice a second)
		body:face(dir)
		body:strike(at)         it bites, swings or dives at that
		body:drop(seconds?)     it goes its own way, and is gone
		body.at, body.gone, body:middle()
		CalledBodies.step(dt)   (RenderStepped does it; the checks do it by hand)

	A pack is several of one kind, not copies in step: each wears another design of the kind, a little
	bigger or smaller, lighter or darker, and strides in its own time. On a weak device a whole pack costs
	about what one monster near does (WAYS.few and least of Hunter/MonsterSolids).
]]
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local CalledBodies = {}

local V, IDENT = Vector3.new, CFrame.identity
local sin, exp, min, max, clamp, pi = math.sin, math.exp, math.min, math.max, math.clamp, math.pi

-- like   the monsters' designs it wears: a pack takes one after another
-- tall   studs to the top of it (a Hunter is about five and a half); wide: a flier's wings instead
-- own    how much of the model's own colours stays (0: all of it the move's, 1: none); lit: so much lighter
-- fly    studs over the floor
-- come, leave   how it gets here and how it goes: "rise" out of the floor, "leap" up out of it and on,
--               "stoop" down from the sky; "sink", "run" on and away, "climb"
-- hit    how a beast throws its body in: "snap" (it springs at it), "rear" (up on its hind legs and down on
--        it); a flier comes down on it; who has arms swings them (client/MonsterAnim)
CalledBodies.KINDS = {
	wolf = { like = { "dire_wolf", "wolf_alpha", "grey_wolf", "storm_wolf" }, tall = 3.9, own = 0.3, come = "leap", leave = "run", hit = "snap" },
	hound = { like = { "ember_hound", "glass_hound" }, tall = 3.3, own = 0.25, come = "leap", leave = "run", hit = "snap" },
	cub = { like = { "scrub_wildcat", "bamboo_lynx", "dusk_panther" }, tall = 2.6, own = 0.35, come = "leap", leave = "run", hit = "snap" },
	bear = { like = { "cave_bear", "rimeback_bear", "aurora_bear" }, tall = 5.4, own = 0.35, come = "leap", leave = "run", hit = "rear" },
	stag = { like = { "duskcrown_stag" }, tall = 13, own = 0.3, come = "leap", leave = "run", hit = "rear" },
	herd = { like = { "shag_yak", "gloomhorn_buck", "ironhide_boar" }, tall = 5.4, own = 0.35, come = "leap", leave = "run", hit = "rear" },
	hawk = { like = { "thunderbird", "cliff_shrike" }, wide = 7, own = 0.25, fly = 6, come = "stoop", leave = "climb" },
	wasp = { like = { "wasp_lancer", "wasp_drone", "wasp_spitter" }, wide = 5, own = 0.35, fly = 2.5, come = "stoop", leave = "climb" },
	ant = { like = { "ant_soldier", "ant_royal_guard", "ant_worker" }, tall = 3.4, own = 0.35, come = "rise", leave = "sink" },
	knight = { like = { "living_armor", "ice_elf_sentinel" }, tall = 6.8, own = 0.15, come = "rise", leave = "sink" },
	iron = { like = { "living_armor", "dwarf_shieldbearer" }, tall = 6.2, own = 0.75, come = "rise", leave = "sink" },
	rider = { like = { "centaur_lancer", "centaur_skirmisher" }, tall = 8, own = 0.3, come = "leap", leave = "run", hit = "rear" },
	warrior = { like = { "high_orc", "orc_raider", "orc_berserker" }, tall = 6.8, own = 0.45, come = "rise", leave = "sink" },
	frost_knight = { like = { "ice_elf_sentinel", "ice_elf_hunter" }, tall = 7.4, own = 0.3, come = "rise", leave = "sink" },
	snow_bear = { like = { "hoarfrost_bear", "ice_bear" }, tall = 5.2, own = 0.45, come = "rise", leave = "sink", hit = "rear" },
	golem = { like = { "stone_golem", "cobble_golem" }, tall = 8, own = 0.8, come = "rise", leave = "sink" },
	rune = { like = { "rune_sentinel", "crystal_golem" }, tall = 9, own = 0.35, come = "rise", leave = "sink" },
	titan = { like = { "stone_giant", "earth_elemental" }, tall = 12, own = 0.75, come = "rise", leave = "sink" },
	treant = { like = { "treant", "elder_treant" }, tall = 10, own = 0.75, come = "rise", leave = "sink" },
	warden = { like = { "forest_elf_druid", "ice_elf_priestess" }, tall = 7.4, own = 0.15, lit = 0.16, come = "rise", leave = "sink" },
	hive = { like = { "wasp_matriarch" }, wide = 9, own = 0.35, fly = 3, come = "stoop", leave = "climb" },
} :: { [string]: any }

-- a move by its name; then by the style its row says, then by what its play does
CalledBodies.MOVES = {
	arcane_guardian = "knight", rune_colossus = "rune", stone_colossus = "golem", wall_of_titans = "titan",
	light_warden = "warden", hawk_storm = "hawk", mana_hawk = "hawk", grove_guardian = "treant",
	mon_rakan_mana_wolf = "wolf", mon_rakan_great_pack = "wolf", mon_rakan_pack_tactics = "wolf",
	mon_sillad_ice_sentinel = "frost_knight", mon_sillad_frozen_court = "frost_knight",
	mon_querehsha_living_hive = "hive", mon_querehsha_queen_of_insects = "hive", mon_querehsha_hive_mind = "ant", mon_querehsha_stinging_cloud = "wasp",
	mon_legia_stone_titan = "titan", mon_tarnak_horde_call = "warrior", mon_tarnak_endless_horde = "warrior",
	mo_bloom_spring_guardian = "treant", mo_host_marching_host = "host", mo_host_vanguard_riders = "rider",
	sc_beastcaller_call_hound = "hound", sc_beastcaller_call_wolf = "wolf", sc_beastcaller_call_bear = "bear", sc_beastcaller_great_stag = "stag",
	sc_beastcaller_knight_call = "knight", sc_beastcaller_host_horn = "knight", sc_beastcaller_legion_banner = "knight", sc_beastcaller_legion_charge = "rider",
	sc_beastcaller_pack_circle = "cub", sc_beastcaller_beast_banner = "wolf", sc_beastcaller_banner_of_hosts = "host", sc_beastcaller_war_pack = "wolf", sc_wildheart_great_herd = "herd",
	sc_beastcaller_hawk_flight = "hawk", sc_beastcaller_whistle_hawk = "hawk", sc_beastcaller_the_host_marches = "host", sc_beastcaller_wild_court = "court",
	sc_iron_breaker_forged_skin = "iron", sc_bulwark_hold_the_line = "iron", sc_lifebinder_living_grove = "treant", sc_rimeblade_snow_coat = "snow_bear",
	sc_sentinel_living_stone = "golem", sc_sentinel_stone_court = "golem", sc_wildheart_spirit_pack = "wolf", sc_wildheart_stampede = "herd",
	tq_vigil_of_the_order = "knight",
	mo_mountain_stone_host = "golem", shield_wall = "iron", mon_tarnak_iron_legion = "iron", tq_assault_captains_charge = "rider", sc_phantom_walker_shade = "knight",
} :: { [string]: string }
CalledBodies.STYLES = {
	knight = "knight", golem = "golem", warden = "warden", hawk = "hawk", wolf = "wolf", wolfpack = "wolf", sentinel = "frost_knight",
	court = "frost_knight", hive = "hive", swarm = "wasp", titan = "titan", horde = "warrior", stag = "stag", bear = "bear", hound = "hound",
} :: { [string]: string }
CalledBodies.FORMS = { hunt = "wolf", guard = "knight", blast = "wolf" } :: { [string]: string }
-- (a host that is of several kinds: who the nth of it is)
CalledBodies.MIXED = {
	host = { "knight", "wolf", "knight", "bear" },
	company = { "iron", "wolf", "iron", "bear", "wolf" }, -- (the Marching Host's own: client/ReignLooks/Host)
	court = { "stag", "bear", "wolf", "hawk" },
} :: { [string]: { string } }
-- (in a host the great ones stand no taller than this: they walk in rows. Four beasts have more room)
CalledBodies.MOST_IN_ROW = 6.8
CalledBodies.MOST_OF_FOUR = 9.5

function CalledBodies.kindOf(ability: string?, style: string?, form: string?): string?
	return CalledBodies.MOVES[ability or ""] or CalledBodies.STYLES[style or ""] or CalledBodies.FORMS[form or ""]
end

-- ── the modules it stands on (looked up once) ─────────────────────────────────
local found: { [string]: any } = {}
local function part(name: string, own: boolean?): any
	local m = found[name]
	if m == nil then
		local ok, got = pcall(function()
			if own then
				return require(script.Parent:FindFirstChild(name)) :: any
			end
			return require((ReplicatedStorage:WaitForChild("LifeSim") :: any).Hunter:FindFirstChild(name)) :: any
		end)
		m = if ok and got then got else false
		found[name] = m
	end
	return m or nil
end

-- its box, and how far behind its middle its hind feet stand
local boxes: { [string]: { any } } = {}
local function boxOf(d: any): (Vector3, Vector3, number)
	local b = boxes[d.id]
	if not b then
		local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
		for _, m in d.meshes do
			if m.phase ~= 2 then
				lo, hi = lo:Min(m.at - m.size / 2), hi:Max(m.at + m.size / 2)
			end
		end
		local heel = 0
		for _, m in d.meshes do
			if m.phase ~= 2 and m.at.Y - m.size.Y / 2 < 0.06 * hi.Y and m.at.Y < 0.35 * hi.Y then
				heel = max(heel, m.at.Z)
			end
		end
		b = { lo, hi, heel }
		boxes[d.id] = b
	end
	return b[1], b[2], b[3]
end

-- ── its colours ──────────────────────────────────────────────────────────────
-- the model's own light and dark in the move's colours. Most of it is a middle tone that is seen on snow and
-- in a cave alike; the darkest fifth of it goes darker, the lightest fifth is lit
local function light(c: Color3): number
	return 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
end
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
-- the colour, as light as asked (into: what it goes darker towards, so that gold goes brown, not green)
local function lit(c: Color3, want: number, into: Color3?): Color3
	local y = light(c)
	if y > want then
		local to = into or Color3.new(0, 0, 0)
		local yt = light(to)
		if yt < want then
			return c:Lerp(to, (y - want) / (y - yt))
		end
		return c:Lerp(Color3.new(0, 0, 0), 1 - want / y)
	end
	return c:Lerp(WHITE, (want - y) / max(0.01, 1 - y))
end
local function inks(list: { any }, set: any, pal: any, own: number, turn: number, more: number): (Color3, string, number) -> (Color3, Enum.Material, number)
	-- (how much of its skin is darker than each of its colours)
	local rows, all = {}, 0
	local function keyOf(c: Color3, tone: number): string
		return c:ToHex() .. math.floor(tone * 20)
	end
	local at: { [string]: any } = {}
	for _, s in list do
		local c = set.inks[s.paint + 1]
		if c and set.looks[s.paint + 1] ~= "glow" then
			local key = keyOf(c, s.tone)
			local r = at[key]
			if not r then
				r = { key = key, y = light(c) * s.tone, a = 0 }
				at[key] = r
				table.insert(rows, r)
			end
			local a = s.size.X * s.size.Y + s.size.Y * s.size.Z + s.size.X * s.size.Z
			r.a += a
			all += a
		end
	end
	table.sort(rows, function(p, q)
		return if p.y ~= q.y then p.y < q.y else p.key < q.key
	end)
	local below = 0
	for _, r in rows do
		r.k = (below + r.a / 2) / max(1e-6, all)
		below += r.a
	end
	local deep = lit(pal.dark:Lerp(BLACK, 0.28), 0.13)
	local low, high = lit(pal.core, 0.36 + more, pal.dark), lit(pal.core, 0.52 + more, pal.dark)
	local bright = pal.glow:Lerp(WHITE, 0.12)
	local known: { [string]: Color3 } = {}
	return function(c: Color3, look: string, tone: number): (Color3, Enum.Material, number)
		if look == "glow" then
			return bright, Enum.Material.Neon, 0
		end
		local key = keyOf(c, tone)
		local out = known[key]
		if not out then
			local k = clamp((if at[key] then at[key].k else 0.5) + turn, 0, 1)
			local mana = if k < 0.22 then deep:Lerp(low, k / 0.22 * 0.6) elseif k < 0.78 then low:Lerp(high, (k - 0.22) / 0.56) else high:Lerp(bright, (k - 0.78) / 0.22 * 0.9)
			-- (its own colour, as light as the move's is there)
			out = lit(mana:Lerp(c, own), light(mana))
			known[key] = out
		end
		return out, Enum.Material.SmoothPlastic, 0
	end
end

-- ── one body ─────────────────────────────────────────────────────────────────
local Body = {}
Body.__index = Body
local live: { any } = {}
CalledBodies.live = live
CalledBodies.SHAPES = 60 -- of its shapes, laid a frame (all bodies together)
CalledBodies.MOST = 26 -- bodies at once (the oldest go first)
local ticking: any = nil

local function wayOf(o: any): string
	local tier = 3
	local Fx = part("CombatFx", true)
	if Fx and Fx.quality then
		local ok, q = pcall(Fx.quality)
		if ok and type(q) == "table" then
			tier = if q.tier == "low" then 1 elseif q.tier == "high" then 3 else 2
		end
	end
	local pack = o.pack or 1
	if tier <= 1 then
		return if pack > 3 then "least" else "few"
	elseif pack > 4 then
		return if tier >= 3 and o.mine and pack <= 6 then "far" else "few"
	elseif not o.mine then
		return if tier == 3 and pack <= 2 then "far" else "few"
	elseif tier == 2 then
		return if pack == 1 then "weak" elseif pack == 2 then "far" else "few"
	end
	return if pack == 1 then "near" else "weak"
end
CalledBodies.wayOf = wayOf

function CalledBodies.new(name: string?, o: any): any?
	local n = max(1, o.n or 1)
	local mixed = CalledBodies.MIXED[name or ""]
	local kind = if mixed then mixed[(n - 1) % #mixed + 1] else name
	local K = CalledBodies.KINDS[kind or ""]
	local Kit, Solids, Anim, Monsters = part("MonsterKit"), part("MonsterSolids"), part("MonsterAnim", true), part("Monsters")
	if not (K and Kit and Solids and Anim and Monsters) then
		return nil
	end
	local id = nil
	for i = 0, #K.like - 1 do -- (one that isn't in this place's packs: the next)
		local want = K.like[(n - 1 + i) % #K.like + 1]
		if Kit.has(want) and Solids.has(want) then
			id = want
			break
		end
	end
	local d = id and Kit.design(id)
	local def = id and Monsters.DEFS[id]
	if not (d and def) then
		return nil
	end
	local way = o.way or wayOf(o)
	local list, set = Solids.list(id, way)
	if not list then
		return nil
	end
	-- (each of a pack a little bigger or smaller)
	local size = ({ 1, 0.92, 1.06, 0.97, 1.03 })[(n - 1) % 5 + 1]
	local lo, hi, heel = boxOf(d)
	local tall = K.tall or 0
	if (o.pack or 1) > 3 then
		tall = min(tall, if o.pack == 4 then CalledBodies.MOST_OF_FOUR else CalledBodies.MOST_IN_ROW)
	end
	local s = size * (o.scale or 1) * (if K.wide then K.wide / max(0.1, hi.X - lo.X) else tall / max(0.1, hi.Y))
	local dir = if o.dir and V(o.dir.X, 0, o.dir.Z).Magnitude > 1e-3 then V(o.dir.X, 0, o.dir.Z).Unit else V(0, 0, -1)
	local yaw = math.atan2(-dir.X, -dir.Z)
	local at = o.at
	local model = Instance.new("Model")
	model.Name = "Called"
	local root = Kit.body(model, id, s, CFrame.new(at), true)
	root.Anchored = true
	root.CanCollide, root.CanTouch, root.CanQuery = false, false, false
	model:SetAttribute("Gait", def.gait)
	model:SetAttribute("Family", def.family)
	model:SetAttribute("Behaviour", def.beh)
	model:SetAttribute("Attack", def.atk)
	model:SetAttribute("Size", s)
	model:SetAttribute("Attacking", 0)
	model:SetAttribute("Quiet", true) -- (the move has its own sound: client/MonsterAnim.voice)
	local rig = Anim.rig(model)
	if not rig then
		model:Destroy()
		return nil
	end
	rig.hip = d.hip * s
	rig.phase = n * 2.4 + math.random() * 0.5
	-- (what dresses the monsters leaves it alone: it has its own shapes. client/KitDresser)
	model:SetAttribute("MonsterDesign", nil)
	local b = setmetatable({
		kind = kind, K = K, id = id, model = model, root = root, rig = rig, d = d, s = s, way = way,
		count = #list, laid = 0, parts = {}, clear = {},
		ink = inks(list, set, o.pal, K.own or 0.3, ({ 0, 0.09, -0.07, 0.05, -0.04 })[(n - 1) % 5 + 1], K.lit or 0),
		base = CFrame.new(0, d.rootY * s, d.rootZ * s), high = hi.Y * s, long = (hi.Z - lo.Z) * s, heel = heel * s,
		at = at, from = at, goal = at, u = 1, T = 0.5, told = nil, t = 0, seed = n * 1.7,
		yaw = yaw, want = yaw, fly = K.fly or 0, hits = 0, life = o.life or 20, pal = o.pal, n = n,
	}, Body)
	if o.from and (K.come == "leap") then
		b.from, b.u, b.T = V(o.from.X, at.Y, o.from.Z), 0, 0.45
		b.at = b.from
	end
	b:put()
	model.Parent = o.parent or workspace
	Debris:AddItem(model, b.life + 4) -- (whatever happens to the clock that moves it)
	table.insert(live, b)
	-- (a moment's worth at once, so that it is never an empty place in the light)
	CalledBodies.lay(b, 14)
	if #live > CalledBodies.MOST then
		live[1]:drop(0.2)
	end
	if not ticking and RunService.RenderStepped then
		ticking = RunService.RenderStepped:Connect(CalledBodies.step)
	end
	return b
end

function CalledBodies.lay(b: any, room: number): number
	if b.laid >= b.count or b.gone then
		return 0
	end
	local Solids = part("MonsterSolids")
	local from = b.laid + 1
	b.laid = min(b.count, b.laid + room)
	for _, e in Solids.lay(b.model, b.d, b.way, { from = from, to = b.laid, ink = b.ink, shows = function(phase: number)
		return phase ~= 2
	end }) do
		local p = e.part
		p.Name = "Figure" -- (a called figure's own body: tests/block_look)
		p.CastShadow = b.way == "near" and p.CastShadow
		if p.Material == Enum.Material.Neon and max(p.Size.X, p.Size.Y, p.Size.Z) > 0.5 then
			p.Material = Enum.Material.SmoothPlastic -- (eyes glow; a longer line of light looks like a stick)
		end
		table.insert(b.parts, e.part)
		table.insert(b.clear, e.part.Transparency)
	end
	return b.laid - from + 1
end

function Body:middle(): Vector3
	return self.at + V(0, self.fly + self.high * 0.5, 0)
end
function Body:face(dir: Vector3)
	if V(dir.X, 0, dir.Z).Magnitude > 1e-2 then
		self.want = math.atan2(-dir.X, -dir.Z)
	end
end
function Body:go(to: Vector3, dir: Vector3?)
	if self.leaving then
		return
	end
	local off = V(to.X - self.at.X, 0, to.Z - self.at.Z)
	-- (as long as it was between the last two: it walks on, and never stops and starts)
	local now = self.t
	self.T = clamp(if self.told then now - self.told else 0.45, 0.25, 0.7)
	self.told = now
	self.from, self.goal, self.u = self.at, V(to.X, self.at.Y, to.Z), 0
	if dir then
		self:face(dir)
	elseif off.Magnitude > 0.35 then
		self:face(off)
	end
end
function Body:strike(at: Vector3?)
	if self.leaving then
		return
	end
	self.hits += 1
	self.model:SetAttribute("Attacking", self.hits)
	self.struck = self.t
	if at then
		self:face(at - self.at)
		self.prey = at
	end
end
function Body:drop(seconds: number?)
	if self.leaving then
		return
	end
	self.leaving = max(0.05, seconds or 0.6)
	self.left = self.t
end
function Body:destroy()
	if not self.gone then
		self.gone = true
		pcall(self.model.Destroy, self.model)
	end
end

-- where its root is now
function Body:put()
	local K, t = self.K, self.t
	local up, on, tip, pivot = 0, 0, 0, 0
	-- (coming)
	local c = clamp(t / 0.4, 0, 1)
	if c < 1 then
		local k = (1 - c) * (1 - c)
		if K.come == "stoop" then
			up = 14 * k
			tip = -0.6 * k
		elseif K.come == "leap" then
			up = sin(c * pi) * 1.6 - self.high * 0.75 * k
			tip = 0.35 * (1 - 2 * c) * (1 - c)
		else
			up = -self.high * k
		end
	end
	-- (a flier strikes with its whole body: down to it and up again)
	if self.fly > 0 and self.struck and self.prey then
		local u = (t - self.struck) / 0.45
		if u < 1 then
			local k = sin(u * pi)
			up -= (self.fly - 0.3) * k
			on = min(4, V(self.prey.X - self.at.X, 0, self.prey.Z - self.at.Z).Magnitude) * k
			tip -= 0.5 * k * (1 - u)
		end
	end
	if self.fly > 0 then
		up += sin(t * 1.9 + self.seed) * 0.4
	elseif self.struck and K.hit then
		local u = (t - self.struck) / (if K.hit == "rear" then 0.7 else 0.4)
		if u < 1 then
			local far = if self.prey then V(self.prey.X - self.at.X, 0, self.prey.Z - self.at.Z).Magnitude else self.long
			if K.hit == "snap" then
				local k = sin(u * pi)
				on += min(far, 0.45 * self.long) * k
				up += 0.16 * self.high * k
				tip += 0.3 * k * (1 - 2 * u)
			else
				-- (its hind feet stay where they are)
				pivot = self.heel
				tip += if u < 0.55 then 0.62 * sin(u / 0.55 * pi * 0.5) else 0.62 * max(0, 1 - ((u - 0.55) / 0.2) ^ 2) - (if u > 0.75 then 0.06 * sin((u - 0.75) / 0.25 * pi) else 0)
				on += min(far, 0.22 * self.long) * sin(clamp((u - 0.3) / 0.7, 0, 1) * pi)
			end
		end
	end
	if self.leaving then
		local u = clamp((t - self.left) / self.leaving, 0, 1)
		if K.leave == "climb" then
			up += 12 * u * u
			on += 5 * u
			tip += 0.5 * u
		elseif K.leave == "run" then
			on += 9 * u * u
			up += sin(u * pi) * 0.8
		else
			up -= self.high * 0.8 * u * u
		end
	end
	self.root.CFrame = CFrame.new(self.at.X, self.at.Y + self.fly + up, self.at.Z) * CFrame.Angles(0, self.yaw, 0) * CFrame.new(0, 0, pivot - on) * CFrame.Angles(tip, 0, 0) * CFrame.new(0, 0, -pivot) * self.base
end

local function fade(b: any, u: number)
	for i, p in b.parts do
		p.Transparency = b.clear[i] + (1 - b.clear[i]) * u
	end
end

function Body:step(dt: number)
	self.t += dt
	local t = self.t
	if not self.leaving and t > self.life then
		self:drop(0.6)
	end
	if self.u < 1 then
		self.u = min(1, self.u + dt / self.T)
		self.at = self.from:Lerp(self.goal, self.u)
		-- (two that wear the same model never stride in step: the later one's legs hurry, or wait)
		for _, o in live do
			if o == self then
				break
			elseif o.id == self.id then
				local off = (self.rig.phase - o.rig.phase + pi) % (2 * pi) - pi
				if math.abs(off) < 0.9 then
					self.rig.phase += dt * (if off < 0 then -3 else 3)
				end
			end
		end
	end
	local turn = (self.want - self.yaw + pi) % (2 * pi) - pi
	self.yaw += turn * (1 - exp(-dt * 9))
	self:put()
	part("MonsterAnim", true).animate(self.rig, dt, t)
	if self.leaving then
		local u = (t - self.left) / self.leaving
		-- (solid while it turns to go, then thin)
		local k = clamp((u - 0.25) / 0.75, 0, 1)
		if k - (self.faded or 0) > 0.08 or u >= 1 then
			self.faded = k
			fade(self, k)
		end
		if u >= 1 then
			self:destroy()
		end
	end
end

function CalledBodies.step(dt: number)
	local room = CalledBodies.SHAPES
	local i = 1
	while i <= #live do
		local b = live[i]
		if b.gone or not b.model.Parent then
			b.gone = true
			table.remove(live, i)
			continue
		end
		if room > 0 then
			room -= CalledBodies.lay(b, room)
		end
		local ok, err = pcall(b.step, b, dt)
		if not ok then
			local Watch = part("FxWatch", true)
			if Watch then
				Watch.fail("a called body: " .. tostring(b.id), err)
			end
			b:destroy()
		end
		i += 1
	end
	if #live == 0 and ticking then
		ticking:Disconnect()
		ticking = nil
	end
end

-- everything that was called, gone at once (a new place)
function CalledBodies.clear()
	for _, b in live do
		b:destroy()
	end
	table.clear(live)
end

return CalledBodies
