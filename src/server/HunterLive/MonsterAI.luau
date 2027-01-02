--[[
	HOW THE LIVE CITY'S MONSTERS FIGHT (server; called from Npcs.stepMonsters ~4 times a second).

	Every kind (Hunter/Monsters) has a BEHAVIOUR and 1-3 SPECIALS:
	  melee      closes in and strikes; pack-mates fan out around the target
	  brute      the same, slower and harder, with charges and slams
	  swarm      fast and weak, circles to flank
	  ranged     keeps its distance (backs off when you close in) and shoots
	  caster     the same, with spells: bolts, novas, marked ground
	  flier      hovers in, dives
	  burrower   goes under the street and comes up beneath you
	  healer     hangs back behind its kin and mends them, wards them
	  summoner   calls up more of its kind (or what it commands)
	  leader     a war cry that drives the pack harder, and fights at its head

	A special winds up first, visibly: the model's Casting or Charging attribute is set to its
	id (client/MonsterAnim poses it: arms up and a brighter glow, or a lean) and the ground shows
	where it will land (a ring, a cone, a line: fx "monster" on Remotes.HunterLive, drawn by
	client/MonsterAnim). A shot is aimed where you were when it left the hand, so you can step out
	of it. Damage goes through the director's own onHit (so a guard, the injury in your life, the
	knock-down of a civilian all work the same as a plain blow), scaled by the special.

		MonsterAI.prepare(m, now)                 -- when it spawns
		MonsterAI.step(m, target, kind, pos, dist, ctx)
		MonsterAI.update(monsters, ctx)          -- what's in flight, passives, buffs, summons
	ctx = { now, onHit(m, kind, victim), targets(pos, r) -> { {kind, victim, pos} },
	        allies(m, r) -> { m }, spawn(kind, pos, master) -> m?, fx(data), move(m, pos),
	        remove(m), rand() -> 0..1 }
]]

local MonsterAI = {}

-- ── the special abilities ───────────────────────────────────────────────────────
-- mech: shot | lob | mark | line | aoe | cone | dash | jump | burrow | blink | drain | reach |
--       buff | heal | ward | shield | summon | passive
-- tele: which attribute shows the wind-up (Casting: a spell, a breath, a shot; Charging: a
-- charge, a slam, a leap). c: the colour it's drawn in. mult: times the kind's blow.
local S: { [string]: any } = {}
MonsterAI.SPECIALS = S
-- shots (aimed at where you stood when it was loosed)
S.arrow = { name = "Arrow", mech = "shot", windup = 0.55, cd = 3.5, range = 70, min = 5, speed = 120, radius = 3.2, mult = 1, tele = "Casting", kind = "arrow", c = { 230, 225, 210 } }
S.javelin = { name = "Javelin", mech = "shot", windup = 0.6, cd = 5, range = 55, min = 6, speed = 85, radius = 3.6, mult = 1.3, tele = "Casting", kind = "arrow", c = { 210, 200, 170 }, lob = true }
S.sling = { name = "Sling Stone", mech = "shot", windup = 0.5, cd = 3, range = 50, min = 5, speed = 85, radius = 3, mult = 0.9, tele = "Casting", kind = "ball", size = 0.6, c = { 150, 140, 120 }, lob = true }
S.spit = { name = "Acid Spit", mech = "shot", windup = 0.45, cd = 4.5, range = 45, min = 4, speed = 60, radius = 4, mult = 1, tele = "Casting", kind = "ball", size = 1, c = { 170, 255, 80 }, lob = true }
S.scald = { name = "Scalding Spray", mech = "shot", windup = 0.45, cd = 4, range = 38, min = 4, speed = 65, radius = 4.5, mult = 1.05, tele = "Casting", kind = "ball", size = 1.1, c = { 255, 170, 60 } }
S.web = { name = "Web", mech = "shot", windup = 0.5, cd = 7, range = 40, min = 4, speed = 55, radius = 5, mult = 0.7, tele = "Casting", kind = "ball", size = 1.6, c = { 240, 240, 236 }, lob = true }
S.firebolt = { name = "Firebolt", mech = "shot", windup = 0.8, cd = 4, range = 60, min = 4, speed = 75, radius = 4.5, mult = 1.3, tele = "Casting", kind = "ball", size = 1.4, c = { 255, 120, 40 } }
S.frostbolt = { name = "Frost Shard", mech = "shot", windup = 0.8, cd = 4, range = 60, min = 4, speed = 80, radius = 4.5, mult = 1.25, tele = "Casting", kind = "ball", size = 1.3, c = { 150, 220, 255 } }
S.shadowbolt = { name = "Shadow Bolt", mech = "shot", windup = 0.8, cd = 4, range = 60, min = 4, speed = 70, radius = 4.5, mult = 1.3, tele = "Casting", kind = "ball", size = 1.3, c = { 170, 90, 255 } }
S.shard = { name = "Mana Shard", mech = "shot", windup = 0.6, cd = 3.5, range = 55, min = 4, speed = 85, radius = 4, mult = 1.1, tele = "Casting", kind = "ball", size = 1, c = { 120, 190, 255 } }
-- thrown in an arc, with its landing marked
S.boulder = { name = "Hurled Boulder", mech = "lob", windup = 1, cd = 7, range = 60, min = 12, speed = 50, radius = 7, mult = 1.6, tele = "Charging", kind = "boulder", c = { 120, 110, 100 } }
S.firepot = { name = "Firepot", mech = "lob", windup = 0.6, cd = 4.5, range = 45, min = 6, speed = 45, radius = 6, mult = 1.15, tele = "Casting", kind = "ball", size = 0.8, c = { 255, 140, 40 } }
-- marked ground: a ring where you stand, then it comes down
S.volley = { name = "Volley", mech = "mark", windup = 0.9, delay = 0.8, cd = 10, range = 70, radius = 9, mult = 1.3, tele = "Casting", draw = "rain", c = { 230, 225, 210 } }
S.lightning = { name = "Lightning", mech = "mark", windup = 1, delay = 0, cd = 7, range = 65, radius = 5, mult = 1.7, tele = "Casting", draw = "bolt", c = { 190, 230, 255 } }
S.meteor = { name = "Meteor", mech = "mark", windup = 1.2, delay = 0.6, cd = 14, range = 70, radius = 9, mult = 2.2, tele = "Casting", draw = "meteor", c = { 255, 120, 40 } }
S.spores = { name = "Spore Cloud", mech = "mark", windup = 0.8, delay = 0, cd = 10, range = 35, radius = 7, mult = 0.45, ticks = 3, tele = "Casting", draw = "cloud", c = { 170, 210, 90 } }
S.quake = { name = "Quake", mech = "line", windup = 1, cd = 10, range = 40, len = 40, width = 5, mult = 1.5, tele = "Charging", c = { 140, 110, 80 } }
-- around itself
S.slam = { name = "Ground Slam", mech = "aoe", windup = 0.9, cd = 7, radius = 8, mult = 1.5, tele = "Charging", draw = "dust", c = { 170, 150, 120 } }
S.stomp = { name = "Stomp", mech = "aoe", windup = 1.1, cd = 9, radius = 12, mult = 1.6, tele = "Charging", draw = "dust", c = { 170, 150, 120 } }
S.frost_nova = { name = "Frost Nova", mech = "aoe", windup = 1, cd = 9, radius = 12, mult = 1.3, tele = "Casting", draw = "burst", c = { 170, 230, 255 } }
S.fire_nova = { name = "Fire Nova", mech = "aoe", windup = 1, cd = 9, radius = 12, mult = 1.35, tele = "Casting", draw = "burst", c = { 255, 130, 50 } }
S.scream = { name = "Shriek", mech = "aoe", windup = 0.7, cd = 8, radius = 14, mult = 0.8, tele = "Casting", draw = "burst", c = { 220, 150, 255 } }
S.ink = { name = "Ink Cloud", mech = "aoe", windup = 0.5, cd = 10, radius = 10, mult = 0.7, tele = "Casting", draw = "cloud", c = { 40, 30, 50 } }
S.tail_sweep = { name = "Tail Sweep", mech = "aoe", windup = 0.55, cd = 6, radius = 7, mult = 1.2, tele = "Charging", draw = "dust", c = { 200, 190, 160 } }
-- in front of it
S.cleave = { name = "Cleave", mech = "cone", windup = 0.6, cd = 5, len = 8, angle = 60, mult = 1.4, tele = "Charging", draw = "burst", c = { 255, 210, 150 } }
S.fire_breath = { name = "Fire Breath", mech = "cone", windup = 1, cd = 9, len = 20, angle = 28, mult = 1.6, tele = "Casting", draw = "cone", c = { 255, 130, 40 } }
S.frost_breath = { name = "Frost Breath", mech = "cone", windup = 1, cd = 9, len = 20, angle = 28, mult = 1.5, tele = "Casting", draw = "cone", c = { 170, 230, 255 } }
S.gaze = { name = "Petrifying Gaze", mech = "cone", windup = 1.1, cd = 10, len = 28, angle = 14, mult = 1.5, tele = "Casting", draw = "beam", c = { 220, 255, 120 } }
-- moves
S.charge = { name = "Charge", mech = "dash", windup = 0.8, cd = 8, range = 40, min = 10, mult = 1.5, speedMult = 2.8, tele = "Charging", c = { 170, 150, 120 } }
S.leap = { name = "Pounce", mech = "jump", windup = 0.45, cd = 6, range = 28, min = 7, radius = 5, mult = 1.3, air = 0.6, tele = "Charging", c = { 170, 150, 120 } }
S.dive = { name = "Dive", mech = "jump", windup = 0.7, cd = 7, range = 45, min = 6, radius = 6, mult = 1.5, air = 0.7, flier = true, tele = "Charging", c = { 200, 200, 220 } }
S.burrow = { name = "Burrow", mech = "burrow", windup = 0.45, cd = 9, range = 45, min = 10, radius = 6, mult = 1.4, under = 1.6, tele = "Charging", c = { 150, 120, 90 } }
S.blink = { name = "Shadow Step", mech = "blink", windup = 0.35, cd = 8, range = 35, min = 5, mult = 1.5, tele = "Casting", c = { 170, 120, 255 } }
S.drain = { name = "Life Drain", mech = "drain", windup = 0.5, cd = 9, range = 28, mult = 1.2, heal = 0.6, tele = "Casting", c = { 170, 90, 255 } }
S.lash = { name = "Lash", mech = "reach", windup = 0.45, cd = 4, range = 13, mult = 1.2, tele = "Charging", c = { 200, 120, 140 } }
S.sting = { name = "Sting", mech = "reach", windup = 0.5, cd = 5, range = 3, mult = 1.8, tele = "Charging", c = { 190, 120, 255 } }
-- for its kin
S.warcry = { name = "War Cry", mech = "buff", windup = 0.8, cd = 16, radius = 35, dur = 8, tele = "Casting", c = { 255, 110, 60 } }
S.howl = { name = "Howl", mech = "buff", windup = 0.8, cd = 16, radius = 35, dur = 8, tele = "Casting", c = { 200, 220, 255 } }
S.heal = { name = "Mend", mech = "heal", windup = 1.6, cd = 7, radius = 35, amount = 0.25, tele = "Casting", c = { 120, 255, 170 } }
S.ward = { name = "Ward", mech = "ward", windup = 0.7, cd = 12, radius = 25, dur = 2.5, tele = "Casting", c = { 150, 210, 255 } }
S.shield = { name = "Guard", mech = "shield", windup = 0.3, cd = 12, dur = 2.5, tele = "Charging", c = { 200, 210, 230 } }
S.summon = { name = "Call Kin", mech = "summon", windup = 1.2, cd = 16, n = 2, cap = 3, tele = "Casting", c = { 170, 90, 255 } }
S.raise = { name = "Raise the Dead", mech = "summon", windup = 1.3, cd = 18, n = 2, cap = 2, tele = "Casting", c = { 120, 220, 255 } }
-- always on
S.split = { name = "Split", mech = "passive", at = 0.5 }
S.enrage = { name = "Frenzy", mech = "passive", at = 0.4 }
S.regen = { name = "Regeneration", mech = "passive", rate = 0.015 }
S.ambush = { name = "Ambush", mech = "passive", mult = 2 }

-- WHAT A SPECIAL LEAVES ON A HUNTER IT LANDS ON (server/HunterLive applies it: the damage over
-- time, the slow, the stun, the curse; the HUD shows it)
MonsterAI.STATUS = {
	firebolt = "burn", firepot = "burn", fire_breath = "burn", fire_nova = "burn", meteor = "burn", scald = "burn",
	spit = "poison", spores = "poison", sting = "poison",
	cleave = "bleed", lash = "bleed", leap = "bleed",
	frostbolt = "chill", frost_nova = "chill", frost_breath = "chill",
	web = "root", ink = "blind",
	gaze = "stun", stomp = "stun", quake = "stun", boulder = "stun", charge = "stun",
	shadowbolt = "weaken", drain = "weaken", scream = "weaken",
}
MonsterAI.MECHS = { "shot", "lob", "mark", "line", "aoe", "cone", "dash", "jump", "burrow", "blink", "drain", "reach", "buff", "heal", "ward", "shield", "summon", "show", "passive" }
MonsterAI.BEHAVIOURS = {
	melee = "closes in and strikes; pack-mates fan out around its target",
	brute = "slower, hits harder, charges and slams",
	swarm = "fast and weak; circles to flank",
	ranged = "keeps its distance and shoots; backs off when you close in",
	caster = "keeps its distance and casts: bolts, novas, marked ground",
	flier = "hovers in and dives",
	burrower = "goes under the street and comes up beneath you",
	healer = "hangs back behind its kin, mends and wards them",
	summoner = "calls up more of its kind",
	leader = "a war cry that drives its pack harder; fights at their head",
}
local KEEP_AWAY = { ranged = true, caster = true, healer = true, summoner = true }
local FOR_KIN = { buff = true, heal = true, ward = true, summon = true }

-- A PACK WITH A MIND (server/HunterLive/PackMind): what a hall's ordinary monsters do before they notice
-- you, and how they come at you together. Every question to it goes through `ask`: whatever fails in there
-- switches it off for that hall, and its monsters fight as they did before there was one. `plain` on a
-- formation does that on purpose. A boss, a mid-boss and a hostile Hunter have their own rules always.
do
	local ok, mind = pcall(function()
		return require(script.Parent:WaitForChild("PackMind"))
	end)
	MonsterAI.Pack = if ok then mind else nil
	if not ok then
		warn("[MonsterAI] no pack mind: " .. tostring(mind))
	end
end
-- (whatever it left on one of them is taken off: when the hall's mind goes, and when the monster falls)
function MonsterAI.unmind(m: any)
	for _, q in { { m.paceWas, m.paceIdle }, { m.rushWas, m.rushPace } } do
		if q[1] and math.abs(m.hum.WalkSpeed - (q[2] or 0)) < 0.05 then
			m.hum.WalkSpeed = q[1]
		end
	end
	m.rushWas, m.rushPace, m.rushTill, m.waitsNow = nil, nil, nil, nil
	m.unaware, m.act, m.actTo, m.rouseAt, m.goTo, m.wokeAt, m.wokeFrom = false, nil, nil, nil, nil, nil, nil
	m.paceWas, m.paceIdle, m.shakenUntil, m.bolts, m.hangs = nil, nil, nil, nil, nil
	m.feintTill, m.jeerUntil, m.shiftTill, m.shiftTo, m.limps = nil, nil, nil, nil, nil
	if MonsterAI.Pack then
		MonsterAI.Pack.unway(m)
	end
	if m.model and m.model.Parent then
		for _, name in { "PackAct", "PackAt", "Eyes", "Feint" } do
			if m.model:GetAttribute(name) ~= nil then
				m.model:SetAttribute(name, nil)
			end
		end
	end
end
function MonsterAI.dull(g: any, why: string?)
	g.plain = true
	if why then
		MonsterAI.dulled = (MonsterAI.dulled or 0) + 1
		warn("[PackMind] off for this hall: " .. why)
	end
	for _, m in g.list or {} do
		pcall(MonsterAI.unmind, m)
	end
end
function MonsterAI.ask(g: any, what: string, ...: any): any
	if g.plain or not MonsterAI.Pack then
		return nil
	end
	local ok, out = pcall(MonsterAI.Pack[what], ...)
	if ok then
		return out
	end
	MonsterAI.dull(g, what .. ": " .. tostring(out))
	return nil
end
-- how much a blow counts on it: double on one it finds asleep, more on one that has lost heart (PackMind.open)
function MonsterAI.open(m: any, now: number, own: boolean): number
	local g = m.formation
	return if g and not g.plain and not m.boss and not m.mid then MonsterAI.ask(g, "open", m, now, own) or 1 else 1
end
-- (one of a hall's ordinary ones, with a mind and a way of its own: server/HunterLive/PackWays. Before its first
-- beat it isn't one of them yet: `unaware` is nil till PackMind.meet)
local function packOf(m: any): any
	return if m.unaware ~= nil and m.formation and not m.formation.plain and not m.boss and not m.mid and not m.npcHunter then m.formation else nil
end
-- those who come out into the street together are a pack too: awake from the first moment, their eyes no better
-- than they were, turns, a leader and their family's way to fight. No horn: a break has waves of its own.
-- before: the pack that came out before them (they share its turns: never more on one Hunter for being two packs);
-- guards: they stand by a boss, and follow nobody else
function MonsterAI.street(now: number, before: any?, guards: boolean?): any
	local g: any = setmetatable({ street = true, awake = now, born = now, parts = true, leaderT = if guards then math.huge else now + 0.6, hornDone = "street" }, { __mode = "k" })
	for target, lanes in before and not before.plain and before or {} do
		if type(lanes) == "table" and lanes.nextSwing then
			g[target] = lanes
		end
	end
	return g
end
-- a Hunter's own blow meets a raised shield: half (from the front), "down" (a heavy one: it is knocked aside), or nil
function MonsterAI.wall(m: any, from: Vector3, heavy: boolean, now: number): any
	return if m.walling and packOf(m) then MonsterAI.ask(m.formation, "wall", m, from, heavy, now) else nil
end
-- (the same strike, when it has landed: from behind, and it looks round at whoever it was)
function MonsterAI.round(m: any, from: Vector3, now: number)
	if m.unaware == nil then
		m.disturbed = true -- (struck in the moment it came: it won't lie down to sleep now)
	elseif packOf(m) then
		MonsterAI.ask(m.formation, "round", m, from, now)
	end
end
-- (a Hunter draws back a heavy blow, to land at `untilT`: those in front who carry a shield put it up)
function MonsterAI.brace(monsters: { any }, from: Vector3, look: Vector3, reach: number, untilT: number, now: number)
	for _, m in monsters do
		local root = m.formation and m.formation.awake and m.hum.Health > 0 and packOf(m) and m.model.PrimaryPart
		if root then
			local off = root.CFrame.Position - from
			local far = Vector3.new(off.X, 0, off.Z).Magnitude
			if far < reach + (m.def.size or 1) and math.abs(off.Y) < 10 and (off.X * look.X + off.Z * look.Z) > far * 0.5 then
				MonsterAI.ask(m.formation, "brace", m, untilT, now)
			end
		end
	end
end
-- (Npcs.stepMonsters, before it picks anybody out for this one: true while it hasn't noticed a soul)
function MonsterAI.unaware(m: any, now: number, ctx: any): boolean
	local g = m.formation
	if g.plain then
		return false
	end
	if m.unaware == nil then
		MonsterAI.ask(g, "meet", m, now)
	end
	MonsterAI.ask(g, "tick", g, now, ctx)
	return m.unaware == true and MonsterAI.ask(g, "before", m, now, ctx) == true
end

-- what's in the air or under the ground: { at, fn }
MonsterAI.pending = {} :: { any }
MonsterAI.lastUpdate = nil :: number?

local function v3(v: Vector3): { number }
	return { v.X, v.Y, v.Z }
end
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function alive(m: any): boolean
	return m.model ~= nil and m.model.Parent ~= nil and m.hum.Health > 0
end
-- (a scene has it, HunterLive/Dungeon hold: what it was about to leap, charge or dig into doesn't begin)
local function filmed(m: any, sp: any): boolean
	if (m.filmUntil or 0) <= os.clock() then
		return false
	end
	pcall(function()
		m.model:SetAttribute(sp.tele, nil)
	end)
	return true
end
local function schedule(at: number, fn: () -> ())
	table.insert(MonsterAI.pending, { at = at, fn = fn })
end

-- MARKED GROUND an NPC Hunter on your side can read (server/HunterLive/Allies steps out of it):
-- every ring, line and cone a monster (or a hostile Hunter) draws before it lands, until it does.
-- { shape = "circle"|"line"|"cone", at, r, dir?, len?, angle?, untilT, dungeon? }
MonsterAI.zones = {} :: { any }
local function zone(m: any, z: any)
	z.dungeon = m.dungeon
	table.insert(MonsterAI.zones, z)
	if #MonsterAI.zones > 64 then
		table.remove(MonsterAI.zones, 1)
	end
end
MonsterAI.zone = zone
-- the way out of marked ground at p (nil when it's clear); only a Gate's own count inside one
function MonsterAI.dangerAt(p: Vector3, dungeon: any?, now: number?): Vector3?
	local t = now or os.clock()
	for _, z in MonsterAI.zones do
		if z.untilT >= t and z.dungeon == dungeon then
			local off = Vector3.new(p.X - z.at.X, 0, p.Z - z.at.Z)
			if z.shape == "ring" and off.Magnitude <= z.r + 1.5 and off.Magnitude >= z.inner - 1.5 then
				-- (into its quiet middle, or out of it: whichever is nearer)
				local out = if off.Magnitude > 0.1 then off.Unit else Vector3.new(1, 0, 0)
				return if off.Magnitude - z.inner < z.r - off.Magnitude then -out else out
			elseif z.shape == "circle" and off.Magnitude <= z.r + 1.5 then
				return if off.Magnitude > 0.1 then off.Unit else Vector3.new(1, 0, 0)
			elseif z.shape == "line" and z.dir then
				local along = off:Dot(z.dir)
				local across = off - z.dir * along
				if along >= -1 and along <= z.len + 1 and across.Magnitude <= z.r + 1.5 then
					return if across.Magnitude > 0.1 then across.Unit else Vector3.new(-z.dir.Z, 0, z.dir.X)
				end
			elseif z.shape == "cone" and z.dir and off.Magnitude <= z.len + 1.5 then
				if off.Magnitude < 2 or off.Unit:Dot(z.dir) >= math.cos(math.rad(z.angle or 60)) then
					local side = Vector3.new(-z.dir.Z, 0, z.dir.X)
					return if off:Dot(side) >= 0 then side else -side
				end
			end
		end
	end
	return nil
end

function MonsterAI.prepare(m: any, now: number)
	m.cds = {}
	m.baseSpeed = m.hum.WalkSpeed
	m.baseHip = m.hum.HipHeight
	m.busyUntil = 0
	m.cool = m.cool or 0
	m.lastHurt = now
	m.lastHp = m.hum.Health
	m.flank = (math.random() * 2 - 1) * (if m.def.beh == "swarm" then 1.6 else 0.9)
	m.summons = 0
	-- (the specials come ready at different times, not all at once)
	for _, id in m.def.sp or {} do
		local sp = S[id]
		if sp and sp.cd then
			m.cds[id] = now + 1 + math.random() * sp.cd * 0.6
		end
	end
	if table.find(m.def.sp or {}, "ambush") then
		m.disguised = true
		m.model:SetAttribute("Disguised", true)
	end
end

-- a blow (or a special's hit) on one victim, through the director's onHit, scaled
-- ITS PACE. Everything that slows a monster or stops it goes through here. Each has its own end, and what is left when one
-- ends decides: a blow that made it reel for a tenth of a second used to leave it at a standstill for as long as a
-- frost that only slowed it (and for good where the frost was laid again and again). server/HunterLive/init.luau
function MonsterAI.pace(m: any, now: number)
	local least, left = math.huge, nil
	for f, untilT in m.holds or {} do
		if untilT <= now + 0.05 then
			m.holds[f] = nil
		else
			least, left = math.min(least, f), true
		end
	end
	if left then
		m.hum.WalkSpeed = (m.def.speed or m.baseSpeed or 16) * least
	elseif m.holds then
		m.holds = nil
		m.hum.WalkSpeed = m.baseSpeed or m.def.speed -- (an angered one is as fast as it was)
	end
end
function MonsterAI.hold(m: any, factor: number, seconds: number, now: number)
	m.holds = m.holds or {}
	m.holds[factor] = math.max(m.holds[factor] or 0, now + seconds)
	m.hum.WalkSpeed = math.min(m.hum.WalkSpeed, (m.def.speed or 16) * factor)
	task.delay(seconds, function()
		if m.hum.Parent and m.hum.Health > 0 then
			MonsterAI.pace(m, os.clock())
		end
	end)
end

local function strike(m: any, v: any, mult: number, ctx: any, sp: any?)
	if sp and (m.hushedUntil or 0) > ctx.now then
		return -- (an heir took its special away: HunterLive/AuthorityArts)
	end
	local base = m.def.dmg
	local boost = (if m.empoweredUntil and m.empoweredUntil > ctx.now then 1.3 else 1) * (if m.enraged then 1.35 else 1)
	m.def.dmg = base * mult * boost
	-- (which special it was, if any: what it leaves on a Hunter it lands on, MonsterAI.STATUS)
	m.hitWith = sp and sp.id or nil
	local ok, err = pcall(ctx.onHit, m, v.kind, v.victim)
	m.hitWith = nil
	m.def.dmg = base
	if not ok then
		warn("[MonsterAI] a hit failed: " .. tostring(err))
	end
end
local function area(m: any, center: Vector3, radius: number, mult: number, ctx: any, sp: any?): number
	local n = 0
	for _, v in ctx.targets(center, radius) do
		strike(m, v, mult, ctx, sp)
		n += 1
	end
	return n
end
MonsterAI.strike = strike

local function face(m: any, at: Vector3)
	local root = m.model.PrimaryPart
	if root then
		local here = root.CFrame.Position
		local look = Vector3.new(at.X, here.Y, at.Z)
		if (look - here).Magnitude > 0.1 then
			root.CFrame = CFrame.lookAt(here, look)
		end
	end
end

local function setTele(m: any, attr: string?, id: string?)
	if attr then
		pcall(m.model.SetAttribute, m.model, attr, id) -- (a hall is put away with whoever was still in the middle of something)
	end
end
local function done(m: any, sp: any)
	setTele(m, sp.tele, nil)
	pcall(function()
		m.model:SetAttribute("Special", (m.model:GetAttribute("Special") or 0) + 1)
	end)
end

local function fx(ctx: any, data: any)
	data.fx = "monster"
	pcall(ctx.fx, data)
end

local function headPos(m: any): Vector3
	local root = m.model.PrimaryPart :: BasePart
	return root.CFrame.Position + Vector3.new(0, root.Size.Y * 0.5 + m.def.size * 0.8, 0)
end

-- A PLAIN BLOW is drawn back before it lands (Charging = "blow": the client leans the monster
-- into it), long enough to see coming: step out of reach, dodge through it, raise a guard, or
-- raise it right as the blow lands to turn it (server/HunterLive strikePlayer). Big things wind
-- up longer; a swarm barely at all; an enraged one quicker. It lands only if the target is
-- still in reach when it does.
MonsterAI.BLOW = { min = 0.3, max = 0.62, perSize = 0.05, swarm = 0.72, enraged = 0.85, slack = 2.5, behind = 0.55 }
local function windOf(m: any): number
	local B = MonsterAI.BLOW
	local w = math.clamp(B.min + (m.def.size or 1) * B.perSize, B.min, B.max)
	if m.def.beh == "swarm" then
		w *= B.swarm
	end
	if m.enraged then
		w *= B.enraged
	end
	if m.swift then
		w *= 0.75 -- (a swift elite gives less warning)
	end
	if m.berserkK then
		-- (a berserk one, less the more it's hurt; never under a fifth of a second)
		w = math.max(0.2, w * (1 - 0.3 * m.berserkK))
	end
	return w
end
MonsterAI.windOf = windOf
local function blow(m: any, tgt: any, mult: number, ctx: any)
	local root = m.model.PrimaryPart :: BasePart
	if not root then
		return
	end
	if m.npcHunter then m.model:SetAttribute("ActionPose","strike") m.model:SetAttribute("ActionAt",workspace:GetServerTimeNow()) end
    local wind = windOf(m)
	local pack = if m.formation and not m.boss and not m.mid and not m.npcHunter then m.formation else nil
	if pack and MonsterAI.ask(pack, "behind", tgt, root) then
		-- (from where you don't look: long enough to hear it and turn round)
		wind = math.max(wind, MonsterAI.BLOW.behind)
		MonsterAI.Pack.count.behind += 1
	end
	face(m, tgt.pos)
	ctx.move(m, root.CFrame.Position)
	-- (how long it draws back, so the client winds it up over just that: client/MonsterAnim)
	local shown = math.floor(wind * 100 + 0.5) / 100
	if m.model:GetAttribute("BlowTime") ~= shown then
		m.model:SetAttribute("BlowTime", shown)
	end
	setTele(m, "Charging", "blow")
	m.busyUntil = ctx.now + wind + 0.12
	m.blows = (m.blows or 0) + 1
	local mine = m.blows
	local reach = m.def.reach + MonsterAI.BLOW.slack
	local started = ctx.now
	schedule(ctx.now + wind, function()
		-- (thrown off it, and already drawing the next one back: that one's arm stays up)
		if m.model and m.model.Parent and m.blows == mine then
			setTele(m, "Charging", nil)
		end
		if not alive(m) then
			return
		end
		-- (staggered or turned while it drew back: the blow never comes)
		if (m.interruptAt or -1) >= started then
			m.interrupted = (m.interrupted or 0) + 1
			return
		end
		-- (the blow comes now, whether it finds anyone or not: the client looses it on this)
		m.model:SetAttribute("BlowOut", (m.model:GetAttribute("BlowOut") or 0) + 1)
		local r = m.model.PrimaryPart :: BasePart
		local p = tgt.live and tgt.live() or tgt.pos
		if r and p and (flat(p - r.CFrame.Position)).Magnitude <= reach
            and (not m.formation or not ctx.navigation or ctx.navigation.visible(r.CFrame.Position,p)) then
			m.landed = (m.landed or 0) + 1
			strike(m, tgt, mult, ctx)
			if pack then
				MonsterAI.ask(pack, "got", m, tgt, ctx.now, ctx)
			end
		else
			m.whiffs = (m.whiffs or 0) + 1
		end
	end)
end
MonsterAI.blow = blow

-- ── starting a special ───────────────────────────────────────────────────────────
local START: { [string]: (any, any, any, any) -> () } = {}

-- shots and lobs: wind up, loose it at where the target stands, it lands later
START.shot = function(m, sp, tgt, ctx)
	if m.npcHunter then m.model:SetAttribute("ActionPose","spell") m.model:SetAttribute("ActionAt",workspace:GetServerTimeNow()) end
    local windup = sp.windup * (if sp.basic then 0.75 else 1)
	face(m, tgt.pos)
	ctx.move(m, m.model.PrimaryPart.CFrame.Position)
	local started = ctx.now
	schedule(ctx.now + windup, function()
		if not alive(m) then
			return
		end
		-- (its everyday shot, thrown off while it drew: nothing leaves the string)
		if sp.basic and not m.boss and (m.interruptAt or -1) >= started then
			m.interrupted = (m.interrupted or 0) + 1
			setTele(m, sp.tele, nil)
			return
		end
		local from = headPos(m)
		local aim = tgt.pos
		if tgt.live then
			local p = tgt.live()
			if p then
				aim = p
			end
		end
		if m.formation and ctx.navigation and not ctx.navigation.visible(from,aim) then
            done(m,sp)
            return
        end
        local travel = math.max(if sp.mech == "lob" then 0.5 else 0.1, (aim - from).Magnitude / sp.speed) -- (what comes in an arc is never down before you have seen its ring)
		local lob = sp.mech == "lob" or sp.lob == true
		fx(ctx, { what = "shot", at = v3(from), to = v3(aim), t = travel, kind = sp.kind, size = (sp.size or 1) * math.max(1, m.def.size * 0.6), c = sp.c, lob = lob })
		if sp.mech == "lob" then
			fx(ctx, { what = "tele_ring", at = v3(aim), r = sp.radius, t = travel, c = { 255, 80, 60 } })
		end
		done(m, sp)
		schedule(ctx.now + windup + travel, function()
			if m.model.Parent then
				area(m, aim, sp.radius, sp.mult, ctx, sp)
				fx(ctx, { what = "burst", at = v3(aim), r = sp.radius * 0.6, c = sp.c })
			end
		end)
	end)
	m.busyUntil = ctx.now + windup + 0.15
	setTele(m, sp.tele, sp.id)
end
START.lob = START.shot

-- marked ground: a ring at your feet that fills, then it falls
START.mark = function(m, sp, tgt, ctx)
	local aim = tgt.pos
	face(m, aim)
	ctx.move(m, m.model.PrimaryPart.CFrame.Position)
	local total = sp.windup + (sp.delay or 0)
	fx(ctx, { what = "tele_ring", at = v3(aim), r = sp.radius, t = total, c = sp.c })
	zone(m, { shape = "circle", at = aim, r = sp.radius, untilT = ctx.now + total + (sp.ticks or 1) - 1 })
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup + 0.1
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		done(m, sp)
		if sp.draw == "rain" or sp.draw == "meteor" then
			fx(ctx, { what = sp.draw, at = v3(aim), r = sp.radius, t = sp.delay, c = sp.c })
		elseif sp.draw == "cloud" then
			fx(ctx, { what = "cloud", at = v3(aim), r = sp.radius, t = (sp.ticks or 1) * 1.0 + 0.5, c = sp.c })
		end
		for k = 1, sp.ticks or 1 do
			schedule(ctx.now + (sp.delay or 0) + (k - 1) * 1.0, function()
				if not m.model.Parent then
					return
				end
				if sp.draw == "bolt" then
					fx(ctx, { what = "bolt", at = v3(aim), r = sp.radius, c = sp.c })
				elseif k == 1 and sp.draw ~= "cloud" then
					fx(ctx, { what = "burst", at = v3(aim), r = sp.radius, c = sp.c })
				end
				area(m, aim, sp.radius, sp.mult, ctx, sp)
			end)
		end
	end)
end

-- a line of upheaval from itself toward you
START.line = function(m, sp, tgt, ctx)
	local root = m.model.PrimaryPart :: BasePart
	local from = root.CFrame.Position
	local dir = flat(tgt.pos - from)
	dir = if dir.Magnitude > 0.1 then dir.Unit else root.CFrame.LookVector
	local to = from + dir * sp.len
	face(m, tgt.pos)
	ctx.move(m, from)
	fx(ctx, { what = "tele_line", at = v3(from), to = v3(to), r = sp.width, t = sp.windup, c = { 255, 90, 60 } })
	zone(m, { shape = "line", at = from, dir = dir, len = sp.len, r = sp.width, untilT = ctx.now + sp.windup + 0.1 })
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup + 0.3
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		done(m, sp)
		fx(ctx, { what = "quake", at = v3(from), to = v3(to), c = sp.c })
		for _, v in ctx.targets((from + to) / 2, sp.len / 2 + sp.width) do
			-- (the distance from the line)
			local rel = v.pos - from
			local along = math.clamp(rel:Dot(dir), 0, sp.len)
			local off = flat(rel - dir * along).Magnitude
			if off <= sp.width then
				strike(m, v, sp.mult, ctx, sp)
			end
		end
	end)
end

-- around itself: a ring on the ground, then it goes off
START.aoe = function(m, sp, tgt, ctx)
	local root = m.model.PrimaryPart :: BasePart
	local r = sp.radius + m.def.size * 1.5
	face(m, tgt.pos)
	ctx.move(m, root.CFrame.Position)
	fx(ctx, { what = "tele_ring", at = v3(root.CFrame.Position), r = r, t = sp.windup, c = sp.c })
	zone(m, { shape = "circle", at = root.CFrame.Position, r = r, untilT = ctx.now + sp.windup + 0.1 })
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup + 0.25
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		done(m, sp)
		local at = (m.model.PrimaryPart :: BasePart).CFrame.Position
		if sp.draw == "cloud" then
			fx(ctx, { what = "cloud", at = v3(at), r = r, t = 1.6, c = sp.c })
		elseif sp.draw == "dust" then
			fx(ctx, { what = "dust", at = v3(at), r = r, c = sp.c })
			fx(ctx, { what = "burst", at = v3(at), r = r * 0.6, c = sp.c })
		else
			fx(ctx, { what = "burst", at = v3(at), r = r, c = sp.c })
		end
		if area(m, at, r, sp.mult, ctx, sp) == 0 and packOf(m) then
			MonsterAI.ask(m.formation, "missed", m, sp, ctx.now, ctx)
		end
	end)
end

-- in front of it: a cone on the ground, then a breath (or a sweep, or a gaze)
START.cone = function(m, sp, tgt, ctx)
	local root = m.model.PrimaryPart :: BasePart
	local len = sp.len + m.def.size * 2
	face(m, tgt.pos)
	ctx.move(m, root.CFrame.Position)
	local dir = flat(tgt.pos - root.CFrame.Position)
	dir = if dir.Magnitude > 0.1 then dir.Unit else flat(root.CFrame.LookVector).Unit
	fx(ctx, { what = "tele_cone", at = v3(root.CFrame.Position), dir = v3(dir), len = len, angle = sp.angle, t = sp.windup, c = sp.c })
	zone(m, { shape = "cone", at = root.CFrame.Position, dir = dir, len = len, angle = sp.angle, untilT = ctx.now + sp.windup + 0.1 })
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup + 0.4
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		done(m, sp)
		local from = (m.model.PrimaryPart :: BasePart).CFrame.Position
		local mouth = headPos(m) + dir * m.def.size
		if sp.draw == "cone" then
			fx(ctx, { what = "cone", at = v3(mouth), dir = v3(dir), len = len, angle = sp.angle, t = 0.7, c = sp.c })
		elseif sp.draw == "beam" then
			fx(ctx, { what = "beam", at = v3(mouth), to = v3(mouth + dir * len), t = 0.6, c = sp.c })
		else
			fx(ctx, { what = "burst", at = v3(from + dir * len * 0.5), r = len * 0.5, c = sp.c })
		end
		local cosA = math.cos(math.rad(sp.angle))
		for _, v in ctx.targets(from + dir * len * 0.5, len * 0.75) do
			local rel = flat(v.pos - from)
			if rel.Magnitude <= len and (rel.Magnitude < 2 or rel.Unit:Dot(dir) >= cosA) then
				strike(m, v, sp.mult, ctx, sp)
			end
		end
	end)
end

-- a charge: lean in, then run through whatever's on the line
START.dash = function(m, sp, tgt, ctx)
	local root = m.model.PrimaryPart :: BasePart
	local from = root.CFrame.Position
	local dir = flat(tgt.pos - from)
	dir = if dir.Magnitude > 0.1 then dir.Unit else flat(root.CFrame.LookVector).Unit
	local len = math.min(sp.range, (flat(tgt.pos - from)).Magnitude + 8)
	-- (one whose way it is runs the whole line, into the wall or the pillar at the end of it)
	local run = packOf(m) and MonsterAI.ask(m.formation, "run", m, from, dir, (flat(tgt.pos - from)).Magnitude, sp)
	if run then
		len = run.len
	end
	local to = from + dir * len
	face(m, tgt.pos)
	ctx.move(m, from)
	fx(ctx, { what = "tele_line", at = v3(from), to = v3(to), r = 3 + m.def.size, t = sp.windup, c = { 255, 120, 60 } })
	setTele(m, sp.tele, sp.id)
	local speed = (m.baseSpeed or 16) * sp.speedMult
	local runFor = len / speed
	m.busyUntil = ctx.now + sp.windup + runFor + 0.2
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		if filmed(m, sp) then
			return
		end
		m.hum.WalkSpeed = speed
		ctx.move(m, to)
		local hit: { [any]: boolean } = {}
		local untilT = ctx.now + runFor
		local function tick()
			if not alive(m) then
				return
			end
			local here = (m.model.PrimaryPart :: BasePart).CFrame.Position
			for _, v in ctx.targets(here, 4 + m.def.size * 1.5) do
				if not hit[v.victim] then
					hit[v.victim] = true
					strike(m, v, sp.mult, ctx, sp)
				end
			end
			fx(ctx, { what = "dust", at = v3(here), r = 2 + m.def.size, c = sp.c })
			if ctx.now < untilT then
				schedule(ctx.now + 0.25, tick)
			else
				m.hum.WalkSpeed = m.baseSpeed
				done(m, sp)
				if run and packOf(m) then
					MonsterAI.ask(m.formation, "ran", m, next(hit) ~= nil, run, ctx.now, ctx)
				end
			end
		end
		tick()
	end)
end

-- a leap (or a flier's dive): crouch, then come down on where you were
START.jump = function(m, sp, tgt, ctx)
	local root = m.model.PrimaryPart :: BasePart
	local aim = tgt.pos
	face(m, aim)
	ctx.move(m, root.CFrame.Position)
	fx(ctx, { what = "tele_ring", at = v3(aim), r = sp.radius, t = sp.windup + sp.air, c = { 255, 90, 60 } })
	zone(m, { shape = "circle", at = aim, r = sp.radius + m.def.size, untilT = ctx.now + sp.windup + sp.air + 0.1 })
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup + sp.air + 0.2
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		if filmed(m, sp) then
			return
		end
		m.model:SetAttribute("Airborne", true)
		local here = (m.model.PrimaryPart :: BasePart).CFrame.Position
		local d = flat(aim - here).Magnitude
		m.hum.WalkSpeed = math.max(m.baseSpeed, d / sp.air)
		ctx.move(m, aim)
		if sp.flier then
			-- (a dive: it drops out of its hover onto you, and climbs back after)
			m.hum.HipHeight = math.min(m.baseHip, math.max(0.5, m.baseHip * 0.25)) -- (one that hardly hovers doesn't rise to dive)
		else
			pcall(function()
				local horiz = flat(aim - here)
				local v = (if horiz.Magnitude > 0.1 then horiz.Unit * (d / sp.air) else Vector3.zero) + Vector3.new(0, 196.2 * sp.air * 0.5, 0)
				root.AssemblyLinearVelocity = v
				m.hum.Jump = true
			end)
		end
		schedule(ctx.now + sp.air, function()
			if not alive(m) then
				return
			end
			m.model:SetAttribute("Airborne", nil)
			m.hum.WalkSpeed = m.baseSpeed
			done(m, sp)
			local land = (m.model.PrimaryPart :: BasePart).CFrame.Position
			fx(ctx, { what = "dust", at = v3(land), r = sp.radius, c = sp.c })
			if area(m, land, sp.radius + m.def.size, sp.mult, ctx, sp) == 0 and packOf(m) then
				MonsterAI.ask(m.formation, "missed", m, sp, ctx.now, ctx)
			end
			if sp.flier then
				schedule(ctx.now + 0.6, function()
					if alive(m) then
						m.hum.HipHeight = m.baseHip
					end
				end)
			end
		end)
	end)
end

-- (a boss that comes up under you, or steps out of the dark: how long the ring is there first)
local SHOWN = 0.95
MonsterAI.SHOWN = SHOWN

-- under the street, after you, and up beneath you
START.burrow = function(m, sp, tgt, ctx)
	local root = m.model.PrimaryPart :: BasePart
	ctx.move(m, root.CFrame.Position)
	setTele(m, sp.tele, sp.id)
	fx(ctx, { what = "dust", at = v3(root.CFrame.Position), r = 3 + m.def.size, c = sp.c })
	m.busyUntil = ctx.now + sp.windup + sp.under + 0.3
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		if filmed(m, sp) then
			return
		end
		m.model:SetAttribute("Burrowed", true)
		local ff = Instance.new("ForceField")
		ff.Visible = false
		ff.Name = "Underground"
		ff.Parent = m.model
		m.hum.WalkSpeed = m.baseSpeed * 1.8
		local untilT = ctx.now + sp.under
		local stops = nil
		local function follow()
			if not alive(m) then
				return
			end
			local p = tgt.live and tgt.live() or tgt.pos
			local here = (m.model.PrimaryPart :: BasePart).CFrame.Position
			-- (one of a hall's pack, or a boss: the mound stops, and a ring shows where it comes up)
			if (packOf(m) or m.boss or m.mid) and not stops and ctx.now >= untilT - (if m.boss or m.mid then SHOWN + 0.25 else 0.65) then
				stops = here
				local left = math.max(0.3, untilT - ctx.now)
				fx(ctx, { what = "tele_ring", at = v3(here), r = sp.radius + m.def.size, t = left, c = { 255, 90, 60 } })
				zone(m, { shape = "circle", at = here, r = sp.radius + m.def.size, untilT = untilT + 0.1 })
			end
			ctx.move(m, stops or p)
			fx(ctx, { what = "dust", at = v3(here), r = 2, c = sp.c })
			if ctx.now < untilT then
				schedule(ctx.now + 0.25, follow)
			else
				m.model:SetAttribute("Burrowed", nil)
				ff:Destroy()
				m.hum.WalkSpeed = m.baseSpeed
				done(m, sp)
				fx(ctx, { what = "burst", at = v3(here), r = sp.radius, c = sp.c })
				fx(ctx, { what = "dust", at = v3(here), r = sp.radius, c = sp.c })
				if area(m, here, sp.radius + m.def.size, sp.mult, ctx, sp) == 0 and packOf(m) then
					MonsterAI.ask(m.formation, "missed", m, sp, ctx.now, ctx)
				end
			end
		end
		follow()
	end)
end

-- a step through the dark to behind you, and a blow
START.blink = function(m, sp, tgt, ctx)
	local root = m.model.PrimaryPart :: BasePart
	setTele(m, sp.tele, sp.id)
	ctx.move(m, root.CFrame.Position)
	m.busyUntil = ctx.now + sp.windup + 0.3
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		local p = tgt.live and tgt.live() or tgt.pos
		local from = root.CFrame.Position
		local dir = flat(p - from)
		dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
		local to = p + dir * 4
		local dest = Vector3.new(to.X, from.Y, to.Z)
		local big = m.boss or m.mid
		if packOf(m) or big then
			-- (one of a hall's pack, or a boss: a ring opens where it will strike, and then it is there. A
			-- boss's own blow bites deeper, so its ring is there longer, and wider)
			local shown, wide = if big then SHOWN else 0.5, if big then 7 else 5.5
			m.busyUntil = ctx.now + shown + 0.35
			if packOf(m) then
				MonsterAI.Pack.count.steps += 1
			end
			fx(ctx, { what = "tele_ring", at = v3(p), r = wide, t = shown, c = sp.c })
			zone(m, { shape = "circle", at = p, r = wide, untilT = ctx.now + shown + 0.1 })
			schedule(ctx.now + shown, function()
				if not alive(m) then
					return
				end
				root.CFrame = CFrame.lookAt(dest, Vector3.new(p.X, from.Y, p.Z))
				fx(ctx, { what = "blink", at = v3(from), to = v3(dest), c = sp.c })
				done(m, sp)
				if area(m, p, wide, sp.mult, ctx, sp) == 0 and packOf(m) then
					MonsterAI.ask(m.formation, "missed", m, sp, ctx.now, ctx)
				end
			end)
			return
		end
		root.CFrame = CFrame.lookAt(dest, Vector3.new(p.X, from.Y, p.Z))
		fx(ctx, { what = "blink", at = v3(from), to = v3(dest), c = sp.c })
		done(m, sp)
		if (flat(p - dest)).Magnitude < 8 then
			strike(m, tgt, sp.mult, ctx, sp)
		end
	end)
end

-- a beam that drinks: it hurts you and mends it
START.drain = function(m, sp, tgt, ctx)
	face(m, tgt.pos)
	ctx.move(m, m.model.PrimaryPart.CFrame.Position)
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup + 0.6
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		local p = tgt.live and tgt.live() or tgt.pos
		if (p - (m.model.PrimaryPart :: BasePart).CFrame.Position).Magnitude > sp.range + 6 then
			done(m, sp)
			return
		end
		fx(ctx, { what = "beam", at = v3(headPos(m)), to = v3(p), t = 0.9, c = sp.c })
		strike(m, tgt, sp.mult, ctx, sp)
		if MonsterAI.mend(m, m.def.dmg * sp.mult * sp.heal / math.max(1, m.hum.MaxHealth), true) > 0 then
			fx(ctx, { what = "heal", at = v3((m.model.PrimaryPart :: BasePart).CFrame.Position), c = sp.c })
		end
		done(m, sp)
	end)
end

-- a long reach: a lash, a sting
START.reach = function(m, sp, tgt, ctx)
	face(m, tgt.pos)
	ctx.move(m, m.model.PrimaryPart.CFrame.Position)
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup + 0.2
	local reach = m.def.reach + sp.range + m.def.size
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		done(m, sp)
		local p = tgt.live and tgt.live() or tgt.pos
		local here = (m.model.PrimaryPart :: BasePart).CFrame.Position
		if (flat(p - here)).Magnitude <= reach + 2 then
			if sp.id == "lash" then
				fx(ctx, { what = "beam", at = v3(here + Vector3.new(0, m.def.size, 0)), to = v3(p), t = 0.25, c = sp.c })
			else
				fx(ctx, { what = "burst", at = v3(p), r = 2, c = sp.c })
			end
			strike(m, tgt, sp.mult, ctx, sp)
		end
	end)
end

-- a war cry: every kin in earshot hits harder and moves faster for a while
START.buff = function(m, sp, tgt, ctx)
	ctx.move(m, m.model.PrimaryPart.CFrame.Position)
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup + 0.2
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		done(m, sp)
		local points = {}
		local kin = ctx.allies(m, sp.radius)
		table.insert(kin, m)
		for _, a in kin do
			a.empoweredUntil = ctx.now + sp.dur
			a.model:SetAttribute("Empowered", true)
			a.hum.WalkSpeed = (a.baseSpeed or a.hum.WalkSpeed) * 1.2
			local ar = a.model.PrimaryPart
			if ar then
				table.insert(points, v3(ar.CFrame.Position))
			end
		end
		fx(ctx, { what = "buff", at = v3((m.model.PrimaryPart :: BasePart).CFrame.Position), r = sp.radius, points = points, c = sp.c })
	end)
	local _ = tgt
end

-- mending the most hurt of its kin (itself included)
local function mostHurt(m: any, radius: number, ctx: any): any?
	local best, worst = nil, 0.85
	local kin = ctx.allies(m, radius)
	table.insert(kin, m)
	for _, a in kin do
		local f = a.hum.Health / math.max(1, a.hum.MaxHealth)
		-- (a boss that has had all the mending it gets is no longer worth the spell)
		local spent = (a.boss and (a.mended or 0) >= MonsterAI.MEND.boss.all) or (a.mid and not a.boss and (a.mended or 0) >= MonsterAI.MEND.mid.all)
		if a.hum.Health > 0 and f < worst and not spent then
			best, worst = a, f
		end
	end
	return best
end
-- A MEND IS A SHARE OF ITS OWN FULL HEALTH, and a boss has twenty to eighty times an ordinary
-- monster's: a goblin shaman gave its chief back 490 at a time, more than a new Hunter deals between
-- two of them, and the fight never ended. (The owner: "they keep healing".) What you take off a boss or
-- a mid-boss stays off, whatever would mend it; an elite gets a little back, once
MonsterAI.MEND = { boss = { each = 0, all = 0 }, mid = { each = 0, all = 0 }, elite = { each = 0.05, all = 0.15 } }
-- own: its own doing (a blow that drains, flesh that grows back, a moment it won): the same limit
-- over the whole fight, only not a mend at a time
function MonsterAI.mend(who: any, share: number, own: boolean?): number
	local rule = if who.boss then MonsterAI.MEND.boss elseif who.mid then MonsterAI.MEND.mid elseif who.elite then MonsterAI.MEND.elite else nil
	if own and not (who.boss or who.mid or who.elite) then
		rule = nil
	end
	if rule then
		share = math.max(0, math.min(share, if own then 1 else rule.each, rule.all - (who.mended or 0)))
	end
	local was = who.hum.Health
	who.hum.Health = math.min(who.hum.MaxHealth, was + who.hum.MaxHealth * share)
	if rule then
		who.mended = (who.mended or 0) + (who.hum.Health - was) / math.max(1, who.hum.MaxHealth)
	end
	return who.hum.Health - was
end
-- TAKE THAT ONE FIRST: while it mends, the healer is lit green and a green line runs from it to the
-- one it is mending. A stun or a heavy breaks the spell (HunterLive's stunMonster): the line snaps,
-- nobody is mended, and it stands there a moment with nothing to show for it
MonsterAI.MEND.dazed = 1.2
local GREEN = Color3.fromRGB(96, 255, 150)
function MonsterAI.unmend(m: any)
	local on = m.mending
	m.mending = nil
	for _, i in (on and on.lit) or {} do
		pcall(i.Destroy, i)
	end
end
local function mendLine(m: any, who: any, sp: any, ctx: any)
	MonsterAI.unmend(m)
	local on = { who = who, sp = sp, ctx = ctx, lit = {} }
	m.mending = on
	pcall(function()
		local function new(class: string, name: string, parent: Instance): any
			local i = Instance.new(class)
			i.Name = name
			i.Parent = parent
			table.insert(on.lit, i)
			return i
		end
		local from, to = m.model.PrimaryPart :: BasePart, who.model.PrimaryPart :: BasePart
		local a = new("Attachment", "MendFrom", from)
		a.Position = Vector3.new(0, (m.def.size or 1) * 1.2, 0)
		if who ~= m then
			-- (a thread of light that swings up and over: a bright core inside a soft glow. One straight flat strip
			-- lay across the floor like tape)
			local b = new("Attachment", "MendTo", to)
			local up = CFrame.Angles(0, 0, math.pi / 2)
			a.CFrame, b.CFrame = CFrame.new(a.Position) * up, up * CFrame.Angles(0, 0, math.pi)
			for i, d in { { 0.1, 0.22, 0 }, { 0.3, 0.6, 0.72 } } do
				local line = new("Beam", if i == 1 then "MendLine" else "MendGlow", from)
				line.Attachment0, line.Attachment1 = a, b
				line.Width0, line.Width1 = d[1], d[2]
				line.CurveSize0, line.CurveSize1 = 5, 5
				line.FaceCamera, line.Segments = true, 14
				line.LightEmission, line.LightInfluence = 1, 0
				line.Color = ColorSequence.new(if i == 1 then GREEN:Lerp(Color3.new(1, 1, 1), 0.55) else GREEN)
				line.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, d[3]), NumberSequenceKeypoint.new(0.88, d[3]), NumberSequenceKeypoint.new(1, 1) })
			end
		end
		local lit = new("Highlight", "MendLit", m.model)
		lit.FillColor, lit.OutlineColor = GREEN, GREEN
		lit.FillTransparency, lit.OutlineTransparency = 0.7, 0
		lit.DepthMode = Enum.HighlightDepthMode.Occluded
	end)
	fx(ctx, { what = "mending", at = v3(headPos(m)), c = sp.c })
end
function MonsterAI.breakMend(m: any): boolean
	local on = m.mending
	if not on then
		return false
	end
	MonsterAI.unmend(m)
	if on.off then
		pcall(on.off)
	end
	setTele(m, on.sp.tele, nil)
	m.busyUntil = os.clock() + MonsterAI.MEND.dazed
	fx(on.ctx, { what = "mendBroken", at = v3(headPos(m)), c = on.sp.c })
	return true
end
START.heal = function(m, sp, tgt, ctx)
	local who = mostHurt(m, sp.radius, ctx)
	if not who then
		return
	end
	ctx.move(m, m.model.PrimaryPart.CFrame.Position)
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup + 0.2
	mendLine(m, who, sp, ctx)
	local mine = m.mending
	schedule(ctx.now + sp.windup, function()
		if m.mending ~= mine then
			return -- (broken)
		end
		MonsterAI.unmend(m)
		if not alive(m) or not alive(who) then
			setTele(m, sp.tele, nil)
			return
		end
		done(m, sp)
		MonsterAI.mend(who, sp.amount)
		fx(ctx, { what = "heal", at = v3(headPos(m)), to = v3((who.model.PrimaryPart :: BasePart).CFrame.Position), points = { v3((who.model.PrimaryPart :: BasePart).CFrame.Position) }, c = sp.c })
	end)
	local _ = tgt
end

-- a ward: a brief shell over its kin (nothing gets through it while it holds)
local function shellOn(m: any, dur: number, ctx: any, color: any)
	local ff = Instance.new("ForceField")
	ff.Name = "Ward"
	ff.Visible = true
	ff.Parent = m.model
	m.model:SetAttribute("Warded", true)
	local r = m.model.PrimaryPart
	if r then
		fx(ctx, { what = "shield", at = v3(r.CFrame.Position), r = 3 + m.def.size * 2, t = dur, c = color })
	end
	schedule(ctx.now + dur, function()
		ff:Destroy()
		if m.model.Parent then
			m.model:SetAttribute("Warded", nil)
		end
	end)
end
START.ward = function(m, sp, tgt, ctx)
	ctx.move(m, m.model.PrimaryPart.CFrame.Position)
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup + 0.2
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		done(m, sp)
		for _, a in ctx.allies(m, sp.radius) do
			-- (never round a boss: with two casters behind it, it could hardly be touched)
			if not a.boss then
				shellOn(a, sp.dur, ctx, sp.c)
			end
		end
	end)
	local _ = tgt
end
START.shield = function(m, sp, tgt, ctx)
	setTele(m, sp.tele, sp.id)
	m.busyUntil = ctx.now + sp.windup
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		done(m, sp)
		shellOn(m, sp.dur, ctx, sp.c)
	end)
	local _ = tgt
end

-- calling up more: its own kind, or what it commands (Monsters' sum)
START.summon = function(m, sp, tgt, ctx)
	local root = m.model.PrimaryPart :: BasePart
	ctx.move(m, root.CFrame.Position)
	setTele(m, sp.tele, sp.id)
	fx(ctx, { what = "summon", at = v3(root.CFrame.Position), r = 5 + m.def.size * 2, t = sp.windup + 0.4, c = sp.c })
	m.busyUntil = ctx.now + sp.windup + 0.2
	schedule(ctx.now + sp.windup, function()
		if not alive(m) then
			return
		end
		done(m, sp)
		local kind = m.def.sum or m.kind
		for k = 1, sp.n do
			if m.summons >= sp.cap then
				break
			end
			local a = k / sp.n * math.pi * 2 + math.random()
			local at = root.CFrame.Position + Vector3.new(math.cos(a) * (4 + m.def.size * 2), 0, math.sin(a) * (4 + m.def.size * 2))
			local s = ctx.spawn(kind, at, m)
			if s then
				m.summons += 1
			end
		end
	end)
	local _ = tgt
end

-- can it use this special now? (in range, something to heal, room for more...)
local function usable(m: any, id: string, sp: any, dist: number, ctx: any): boolean
	local mech = sp.mech
	if mech == "passive" or (m.hushedUntil or 0) > ctx.now then
		return false
	elseif mech == "shot" or mech == "lob" or mech == "mark" or mech == "line" or mech == "dash" or mech == "jump" or mech == "burrow" or mech == "blink" or mech == "drain" then
		if sp.flier and m.def.gait ~= "flyer" then
			return false
		end
		return dist <= sp.range and dist >= (sp.min or 0)
	elseif mech == "aoe" then
		return dist <= sp.radius + m.def.size * 1.5 - 1
	elseif mech == "cone" then
		return dist <= (sp.len + m.def.size * 2) * 0.9
	elseif mech == "reach" then
		return dist <= m.def.reach + sp.range + m.def.size and (sp.range > 4 or dist <= m.def.reach + 3)
	elseif mech == "buff" then
		return dist < 45 and not (m.empoweredUntil and m.empoweredUntil > ctx.now)
	elseif mech == "heal" then
		return mostHurt(m, sp.radius, ctx) ~= nil
	elseif mech == "ward" then
		return dist < 40 and #ctx.allies(m, sp.radius) > 0
	elseif mech == "shield" then
		return dist < m.def.reach + 6 and m.hum.Health < m.hum.MaxHealth * 0.9
	elseif mech == "show" then
		return MonsterAI.Carnival ~= nil and MonsterAI.Carnival.canUse(m, sp, dist, ctx)
	elseif mech == "summon" then
		return dist < 60 and m.summons < sp.cap
	end
	local _ = id
	return false
end
MonsterAI.usable = usable

-- start a special now (the tests call this directly)
function MonsterAI.start(m: any, id: string, tgt: any, ctx: any): boolean
	local sp = S[id]
	local fn = sp and START[sp.mech]
	if not fn then
		return false
	end
	if m.formation and not m.boss and not m.mid and (tgt.kind=="player" or tgt.kind=="responder") then
        local times=m.formation.specials or {}
        m.formation.specials=times
        if (times[tgt.victim] or 0)>ctx.now then return false end
        times[tgt.victim]=ctx.now+math.clamp((sp.windup or .65)*.85,.55,1.25)
    end
    if m.npcHunter then
        m.model:SetAttribute("ActionPose",if m.boss then "ultimate" else "spell")
        m.model:SetAttribute("ActionAt",workspace:GetServerTimeNow())
    end
    local spec = table.clone(sp)
	spec.id = id
	m.cds[id] = ctx.now + sp.cd * (0.85 + math.random() * 0.3) * (if m.veteran then .82 else 1)
	fn(m, spec, tgt, ctx)
	return true
end

-- the always-on ones: splitting, frenzy, regrowth, lying in wait
local function passives(m: any, ctx: any, dt: number)
	local sp = m.def.sp or {}
	local f = m.hum.Health / math.max(1, m.hum.MaxHealth)
	if m.hum.Health < (m.lastHp or m.hum.Health) - 0.01 then
		m.lastHurt = ctx.now
	end
	m.lastHp = m.hum.Health
	if table.find(sp, "split") and not m.didSplit and not m.summoned and f < S.split.at and m.hum.Health > 0 then
		m.didSplit = true
		local root = m.model.PrimaryPart
		if root then
			fx(ctx, { what = "burst", at = v3(root.CFrame.Position), r = 4 + m.def.size * 2, c = { 140, 255, 210 } })
			for k = 1, 2 do
				local a = k * math.pi + math.random()
				ctx.spawn(m.def.sum or m.kind, root.CFrame.Position + Vector3.new(math.cos(a) * 3, 0, math.sin(a) * 3), m)
			end
		end
	end
	if table.find(sp, "enrage") and not m.enraged and f < S.enrage.at and m.hum.Health > 0 then
		m.enraged = true
		m.model:SetAttribute("Enraged", true)
		m.hum.WalkSpeed = (m.baseSpeed or m.hum.WalkSpeed) * 1.25
		m.baseSpeed = m.hum.WalkSpeed
		local root = m.model.PrimaryPart
		if root then
			fx(ctx, { what = "buff", at = v3(root.CFrame.Position), r = 6 + m.def.size * 2, c = { 255, 60, 40 } })
		end
	end
	if table.find(sp, "regen") and m.hum.Health > 0 and m.hum.Health < m.hum.MaxHealth and ctx.now - (m.lastHurt or 0) > 3 then
		MonsterAI.mend(m, S.regen.rate * dt, true)
		m.lastHp = m.hum.Health
	end
end

-- ── one step of one monster ───────────────────────────────────────────────────────
-- target: who it's after (a Player, or a responder/civilian table), kind: "player" |
-- "responder" | "civilian", pos: where they are, dist: how far
-- TACTICS (on top of each kind's way of fighting):
--   a Hunter with their guard up is guarded from the front only: melee monsters circle round
--   behind them (the pack spreads to both sides);
--   a swarm strikes and darts back out of reach, then comes in again;
--   a beast badly hurt backs off for a few seconds to lick its wounds (a little Health back),
--   then returns; a boss or an elite never does.
--   and a Gate's own (m.tactics, set by server/HunterLive/Dungeon by the Gate's rank): an
--   ordinary monster aggroes from further off (aggro), a pack spreads further round a Hunter
--   (flank: at 1 it surrounds them), strikes quicker when it has company on the same Hunter
--   (pressure), the badly hurt fall back to the rest of the pack once (regroup), and those
--   that keep their distance back off sooner and quicker (kite).
MonsterAI.TACTICS = { flankWhenGuarded = true, hitAndRun = { swarm = true }, retreatAt = 0.2, retreatFor = 3.5, retreatHeal = 0.08 }

-- STEERING (a room with things standing in it: server/HunterLive/DungeonBuilder's pillars, cover
-- and ledges, given to each of its monsters as m.obstacles and m.ledge). A monster walks
-- straight at where it's going, so: someone up on a ledge is reached by its nearest ramp (its
-- foot, then up it), and a pillar or cover in the way is walked round (aim past its near side).
local function flatOf(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
function MonsterAI.steer(m: any, from: Vector3, goal: Vector3): Vector3
	local L = m.ledge
	if L then
		local function onLedge(p: Vector3): boolean
			return p.X >= L.x0 - 0.5 and p.X <= L.x1 + 0.5 and p.Z >= L.z0 - 0.5 and p.Z <= L.z1 + 0.5
		end
		if onLedge(goal) and not onLedge(from) then
			local best, bd = nil, math.huge
			for _, r in L.ramps or {} do
				local d = flatOf(r.foot - from).Magnitude + flatOf(goal - r.top).Magnitude
				if d < bd then
					best, bd = r, d
				end
			end
			if best then
				-- (at the foot, or already on the way up: up it)
				local up = flatOf(best.top - best.foot)
				local len = up.Magnitude
				local rel = flatOf(from - best.foot)
				local along = if len > 0 then rel:Dot(up / len) else 0
				local across = if len > 0 then (rel - (up / len) * along).Magnitude else rel.Magnitude
				if rel.Magnitude < 5 or (along > -1 and along < len + 2 and across < 6.5) then
					return best.top
				end
				goal = best.foot
			end
		end
	end
	local obs = m.obstacles
	if obs and #obs > 0 then
		local d = flatOf(goal - from)
		local len = d.Magnitude
		if len > 1 then
			local dir = d / len
			local pad = if m.footing then m.footing.r + 1.5 else 1.5 + (m.def.size or 1) * 1.6
			local best, bt = nil, math.huge
			for _, o in obs do
				local rel = Vector3.new(o.x - from.X, 0, o.z - from.Z)
				local t = rel:Dot(dir)
				if t > -2 and t < len + o.r and rel.Magnitude < 80 then
					local off = (rel - dir * t).Magnitude
					if off < o.r + pad and t < bt and rel.Magnitude > 0.5 then
						best, bt = o, t
					end
				end
			end
			if best then
				-- (round its near side: the one the line to the goal is already on)
				local rel = Vector3.new(best.x - from.X, 0, best.z - from.Z)
				local side = Vector3.new(-dir.Z, 0, dir.X)
				local s = if rel:Dot(side) > 0 then -1 else 1
				local mid = Vector3.new(best.x, goal.Y, best.z) + dir * 2
				local past = mid + side * s * (best.r + pad + 2.5)
				-- (no room for it between that and the hall's wall: round the other side)
				local H = m.leash
				if H and H.size and not m.boss then
					local function inside(p: Vector3): boolean
						return math.abs(p.X - H.center.X) < H.size.X / 2 - pad and math.abs(p.Z - H.center.Z) < H.size.Y / 2 - pad
					end
					local other = mid - side * s * (best.r + pad + 2.5)
					if not inside(past) and inside(other) then
						return other
					end
				end
				return past
			end
		end
	end
	return goal
end
local RETREATS = { beast = true, swarm = true, flier = true }
local function guardedFront(kind: string?, victim: any): (boolean, Vector3?)
	if kind ~= "player" or victim == nil then
		return false, nil
	end
	local ok, ch = pcall(function()
		return (victim :: any).Character
	end)
	if not ok then
		return false, nil
	end
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not ch or not root or ch:GetAttribute("Blocking") ~= true then
		return false, nil
	end
	return true, root.CFrame.LookVector
end
MonsterAI.guardedFront = guardedFront

-- Lease approaches per opponent. Vacancies open on death, target change or retreat.
local function approach(m,target,away,now,ranged)
    local group=m.formation
    local lanes=group[target]
    if not lanes then lanes={nextSwing=0,nextShot=0} group[target]=lanes end
    local first,last=if ranged then 19 else 1,if ranged then 30 else 18
    local best,value=nil,-math.huge
    for i=first,last do
        local lease=lanes[i]
        local old=lease and lease.owner
        if old and (lease.untilAt<now or old.lane~=lease or old.hum.Health<=0 or not old.model.Parent) then
            lanes[i]=nil old=nil
        end
        if not old or old==m then
            local reserve=i>6 and not ranged
            local a=math.pi*2*(if ranged then (i-19)/12 elseif reserve then (i-6.5)/12 else (i-1)/6)
            local dir=Vector3.new(math.cos(a),0,math.sin(a))
            local score=away:Dot(dir)+(if old then 3 else 0)-(if reserve then 7 else 0)
            if score>value then best,value=i,score end
        end
    end
    if not best then m.lane=nil return nil end
    local lease=lanes[best] or {owner=m}
    lanes[best]=lease m.lane=lease lease.untilAt=now+1.25
    local reserve=best>6 and not ranged
    local a=math.pi*2*(if ranged then (best-19)/12 elseif reserve then (best-6.5)/12 else (best-1)/6)
    local dir=Vector3.new(math.cos(a),0,math.sin(a))
    -- Walk around the player to the far side, never aim through their feet.
    local delta=math.atan2(away.X*dir.Z-away.Z*dir.X,away:Dot(dir))
    local turn=math.clamp(delta,-1.02,1.02)
    local side=Vector3.new(-away.Z,0,away.X)
    return away*math.cos(turn)+side*math.sin(turn),lanes,reserve,math.abs(delta)
end

-- (held by something on its way, a chest or a corner: round it, on one side and then on the other)
local function unheld(m: any, here: Vector3, to: Vector3, now: number): Vector3?
	local on = flat(to - here)
	if now >= (m.probeAt or 0) then
		if m.probe and on.Magnitude > 3 and flat(here - m.probe).Magnitude < 1.1 and now - (m.probeAt or 0) < 1 then
			m.escapeUntil = now + 0.8
			m.escapeSign = -(m.escapeSign or (if (m.flank or 0) > 0 then 1 else -1))
		end
		m.probe, m.probeAt = here, now + 0.85
	end
	if (m.escapeUntil or 0) > now and on.Magnitude > 0.1 then
		on = on.Unit
		return here + Vector3.new(-on.Z, 0, on.X) * 10 * m.escapeSign - on * 2
	end
	return nil
end

function MonsterAI.step(m: any, target: any, kind: string?, pos: Vector3?, dist: number, ctx: any)
	local now = ctx.now
	local def = m.def
	local root = m.model.PrimaryPart :: BasePart
	if not root then
		return
	end
	if now < (m.busyUntil or 0) or m.byHand then
		return -- mid-special: let it play out (byHand: everything it does is started by its own fight, HunterLive/IslandDrum)
	end
	if m.footing and pos then
		-- (its middle hangs high over the floor: how far off you are is measured along it)
		local off = pos - root.CFrame.Position
		if math.abs(off.Y) < root.Size.Y / 2 + (m.hum.HipHeight or 0) + 5 then
			dist = flat(off).Magnitude
		end
	end
	-- a mimic lies in wait until something comes close
	if m.disguised then
		if target and dist <= def.aggro then
			m.disguised = false
			m.model:SetAttribute("Disguised", nil)
			m.ambushNext = true
		else
			ctx.move(m, root.CFrame.Position)
			return
		end
	end
	-- (one of a hall's pack: PackMind has a say in where it goes, and when it strikes)
	local pack = if m.formation and not m.formation.plain and not m.boss and not m.mid and not m.npcHunter then m.formation else nil
	if pack and m.shakenUntil then
		-- (its leader fell: it has lost heart, and strikes at nobody)
		local to = MonsterAI.ask(pack, "lost", m, root.CFrame.Position, pos, now)
		if m.shakenUntil then
			ctx.move(m, if to then MonsterAI.steer(m, root.CFrame.Position, to) else root.CFrame.Position)
			return
		end
	end
	if not target or not pos then
		ctx.move(m, pack and MonsterAI.ask(pack, "prowl", m, now, ctx) or m.home or root.CFrame.Position)
		return
	end
	if pack and m.rushWas then
		MonsterAI.ask(pack, "settle", m, now, dist)
	end
	if kind ~= "player" and kind ~= "responder" then
		pack = nil
	end
	-- a badly hurt beast backs off for a moment (never a boss, an elite or a summoned thing)
	local T = MonsterAI.TACTICS
	local fam = tostring(def.family or "")
	if RETREATS[def.beh] or string.find(fam, "beast", 1, true) or string.find(fam, "wolves", 1, true) then
		if not m.boss and not m.mid and not m.elite and not m.retreated and m.hum.Health > 0 and m.hum.Health < m.hum.MaxHealth * T.retreatAt then
			m.retreated = true
			m.retreatUntil = now + T.retreatFor
			m.hum.Health = math.min(m.hum.MaxHealth, m.hum.Health + m.hum.MaxHealth * T.retreatHeal)
		end
	end
	-- (a Gate's monsters, from B up: an ordinary one badly hurt falls back to the rest of the pack,
	-- once, and comes again)
	local tac = m.tactics
	if tac and tac.regroup and not m.retreated and not m.boss and not m.elite and not m.mid and not m.summoned and m.hum.Health > 0 and m.hum.Health < m.hum.MaxHealth * 0.3 then
		local kin = ctx.allies(m, 60)
		local far, fd = nil, 0
		for _, a in kin do
			local ar = a.model.PrimaryPart
			if ar then
				local d = (ar.CFrame.Position - pos).Magnitude
				if d > fd then
					far, fd = ar.CFrame.Position, d
				end
			end
		end
		if far and fd > 14 then
			m.retreated = true
			m.retreatUntil = now + 2.5
			m.regroupTo = far
		end
	end
	-- the one place a monster's path goes round what stands in a room (MonsterAI.steer)
	local function go(p: Vector3)
        if not m.boss and dist and dist<46 then
            local push=Vector3.zero
            for _,ally in ctx.allies(m,10) do
                local other=ally~=m and ally.model and ally.model.PrimaryPart
                if other then
                    local off=(root.CFrame.Position-other.CFrame.Position)*Vector3.new(1,0,1)
                    local space=if ally.boss then 10 else math.clamp((def.reach or 6)*.86,5.5,8)
                    if off.Magnitude<space then
                        push+=(if off.Magnitude>.01 then off.Unit else Vector3.new(math.cos(m.flank*4),0,math.sin(m.flank*4)))*(space-off.Magnitude)
                    end
                end
            end
            if push.Magnitude>.05 then p+=push.Unit*math.min(6,push.Magnitude*1.35) end
        end
		if m.obstacles or m.ledge then
			p = MonsterAI.steer(m, root.CFrame.Position, p)
		end
		ctx.move(m, p)
	end
	-- (its family's own way to fight: server/HunterLive/PackWays. True: it is at it)
	if pack and MonsterAI.ask(pack, "way", m, kind, target, pos, dist, now, ctx) then
		return
	end
	if (m.retreatUntil or 0) > now then
		if pack and not m.limps then
			m.limps = true
			MonsterAI.ask(pack, "act", m, "limp")
		end
		if m.regroupTo then
			go(m.regroupTo)
			return
		end
		local away = Vector3.new(root.CFrame.Position.X - pos.X, 0, root.CFrame.Position.Z - pos.Z)
		away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
		local to = root.CFrame.Position + away * 16
		go(if pack then MonsterAI.ask(pack, "inside", m, to) or to else to)
		return
	end
	m.regroupTo = nil
	if m.limps then
		m.limps = nil
		if pack then
			MonsterAI.ask(pack, "act", m, nil)
		end
	end
	-- (it got one in, and laughs at you from out of reach; or it shot, and is somewhere else before you look)
	if pack and (m.jeerUntil or 0) > now then
		local off = flat(root.CFrame.Position - pos)
		go(MonsterAI.ask(pack, "inside", m, pos + (if off.Magnitude > 0.1 then off.Unit else Vector3.new(1, 0, 0)) * (def.reach + 7)) or root.CFrame.Position)
		return
	end
	if pack and m.shiftTo then
		if (m.shiftTill or 0) > now then
			go(m.shiftTo)
			return
		end
		m.shiftTo = nil
	end
	-- a swarm that has just struck darts back out
	if (T.hitAndRun[def.beh] or m.nips) and (m.dartUntil or 0) > now then
		local away = Vector3.new(root.CFrame.Position.X - pos.X, 0, root.CFrame.Position.Z - pos.Z)
		away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
		go(pack and MonsterAI.ask(pack, "out", m, pos, away) or pos + away * (def.reach + 8)) -- (a wolf goes out to one side)
		return
	end
	if m.formation and (m.npcHunter or (not m.boss and not m.mid)) and (kind=="player" or kind=="responder") and ctx.navigation then
        local blocked,waypoint,routed=ctx.navigation.pursue(m,target,root.CFrame.Position,pos,now)
        m.occluded=if blocked then target else nil
        if blocked then
            m.lane=nil
            -- (out of sight: it looks about where it came from, it doesn't stand there. In a hall just as in the street)
            local to=waypoint or (pack and MonsterAI.ask(pack,"prowl",m,now,ctx)) or ctx.navigation.rally(m,root.CFrame.Position,now)
            local round=unheld(m,root.CFrame.Position,to,now)
            if round or routed then ctx.move(m,round or to)
            else go(to) end
            return
        end
    end
    local tgt = {
		kind = kind,
		victim = target,
		pos = pos,
		live = function(): Vector3?
			return ctx.whereIs and ctx.whereIs(kind, target) or pos
		end,
	}
	-- Veterans punish standing still in melee or shooting from a safe distance.
    -- Use existing marked attacks so guards, interrupts and allies can respond.
    if m.veteran and not m.summoned and not m.watcher and not m.waitsNow then
        local elite=m.boss or m.elite or m.mid
        if not m.counterAt then
            m.counterAt=now+3.5+ctx.rand()*3
        elseif now>=m.counterAt and (elite or m.hum.Health<=m.hum.MaxHealth*.62) then
            local id=if dist<10 then "stomp" elseif dist<=36 then "quake" elseif dist<57 and m.veteran>=5 then "boulder" else nil
            if id and now>=(m.cds[id] or 0) then
                m.counterAt=now+(if elite then 8 else 13)
                if MonsterAI.start(m,id,tgt,ctx) then return end
            end
        end
    end
	-- a special, if one is ready and fits
	if now >= (m.nextSpecial or 0) then
		m.nextSpecial = now + 0.5
		local order = table.clone(def.sp or {})
		if def.late and m.hum.Health < m.hum.MaxHealth * 0.5 then
			table.insert(order, def.late) -- (what it only does once it is hurt)
		end
		for i = #order, 2, -1 do
			local k = math.floor(ctx.rand() * i) + 1
			order[i], order[k] = order[k], order[i]
		end
		for _, id in order do
			local sp = S[id]
			-- (one that waits its turn does nothing to you; what it does for its own kin it may)
			if sp and sp.mech ~= "passive" and (not m.waitsNow or FOR_KIN[sp.mech]) and (m.cds[id] or 0) <= now and usable(m, id, sp, dist, ctx) and ctx.rand() < 0.7 then
				if MonsterAI.start(m, id, tgt, ctx) then return end
			end
		end
	end
	local beh = def.beh
    local lead=Vector3.zero
    if m.dungeon or m.veteran then
        local dt=now-(m.trackAt or now)
        if m.trackTarget==target and dt>.015 and dt<.6 then
            local v=flat(pos-m.trackPos)/dt
            if v.Magnitude<48 then
                m.trackVelocity=(m.trackVelocity or Vector3.zero):Lerp(v,1-math.exp(-dt*6))
                lead=m.trackVelocity*math.clamp((dist-def.reach)*.012,0,.26)
                if lead.Magnitude>6 then lead=lead.Unit*6 end
            else m.trackVelocity=nil end
        else m.trackVelocity=nil end
        m.trackTarget,m.trackAt,m.trackPos=target,now,pos
    end
    local away = flat(root.CFrame.Position - pos)
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
	local lane,group,reserve,angle
    if m.formation and not m.boss and (kind=="player" or kind=="responder") and dist<math.max(65,(def.range or 0)+10) then
        lane,group,reserve,angle=approach(m,target,away,now,KEEP_AWAY[beh])
        -- (in the street they come at you as they always did, not to a place each all round you: you would have to turn
        -- and walk to every one of them)
        if m.formation.street then lane,reserve,angle,m.lane=nil,nil,nil,nil end
    end
	-- (whose turn it is: three to five are on you, by the rank. Whoever waits goes round you, feints, and
	-- gives its place up)
	m.waitsNow = nil
	if pack and group and not KEEP_AWAY[beh] then
		m.waitsNow = MonsterAI.ask(pack, "waits", m, kind, target, group, dist, now, ctx) == true
		if m.waitsNow then
			local to = MonsterAI.ask(pack, "circle", m, tgt, pos, away, dist, group, now, ctx)
			if to then
				m.lane = nil
				go(to)
				return
			end
		end
		if now < (m.busyUntil or 0) then
			return -- (it beats its chest first)
		end
	end
    -- the ones that keep their distance: back off, close in, or hold and shoot
	-- (m.comes: a boss whose rule is a place to fight in comes to whoever stands there: BossRules)
	if KEEP_AWAY[beh] and not m.comes then
		local band = math.max(14, def.range)
		local basic = def.basic and S[def.basic]
		-- (a Gate's, at A and S, keep running: they back off sooner, and further)
		local kite = tac and tac.kite
		local here, to = root.CFrame.Position, nil
		if lane and angle>.28 then
            to = pos+lane*band*.84
        elseif dist < band * (if kite then 0.6 else 0.45) then
			to = here + away * (if kite then 20 else 14)
		elseif dist > band then
			to = pos + lead + away * band * 0.8
		else
			-- (drifting sideways around you while it holds the range)
			local side = Vector3.new(-away.Z, 0, away.X) * (if m.flank > 0 then 1 else -1)
			to = here + side * 4
		end
		if pack then
			-- (never at a wall of the hall, and round whatever holds it)
			to = MonsterAI.ask(pack, "inside", m, to) or to
			local round = unheld(m, here, to, now)
			if round then
				ctx.move(m, round)
			else
				go(to)
			end
		else
			go(to)
		end
		if basic and dist <= basic.range and now > m.cool and (not group or now>=group.nextShot) then
            if group then group.nextShot=now+.32 end
			m.cool = now + def.cd * 1.8
			local spec = table.clone(basic)
			spec.id = def.basic
			spec.basic = true
			START[basic.mech](m, spec, tgt, ctx)
			if pack then
				MonsterAI.ask(pack, "shot", m, pos, away, now, ctx)
			end
			return
		end
		-- (and a blow, if you've come right up to it)
		if dist < def.reach and now > m.cool then
			m.cool = now + def.cd
			blow(m, tgt, 0.8, ctx)
		end
		return
	end
	-- the rest close in; near the target, a pack spreads around it
	local goal = pos+lead
	if lane then
        local radius=if reserve then def.reach+8 elseif angle>1 then math.max(10,def.reach+3) else def.reach*.78
        goal=pos+lead*.5+lane*radius
    elseif dist < 30 and dist > def.reach * 0.6 then
		-- (a Gate's pack from C up spreads further round, at A and S all the way round)
		local a = m.flank * (1 + (if tac then tac.flank or 0 else 0) * 1.4)
		local dir = Vector3.new(away.X * math.cos(a) - away.Z * math.sin(a), 0, away.X * math.sin(a) + away.Z * math.cos(a))
		goal = pos + lead + dir * def.reach * 0.81
	end
	if pack and lane and dist > 13 then
		goal = MonsterAI.ask(pack, "sweep", m, goal, away, dist) or goal -- (from two sides, not in a heap)
	end
	-- (a leader lets its pack go in first, while it still has one)
	if beh == "leader" and dist < 16 and dist > def.reach and m.hum.Health > m.hum.MaxHealth * 0.6 and #ctx.allies(m, 25) >= 2 and math.floor(now) % 6 < 2 then
		goal = pos + away * 12
	end
	-- (a Hunter with their guard up: go round behind them, the pack to both sides)
	if T.flankWhenGuarded and not lane then
		local guarded, look = guardedFront(kind, target)
		if guarded and look then
			local side = if m.flank > 0 then 1 else -1
			local behind = -Vector3.new(look.X, 0, look.Z)
			behind = if behind.Magnitude > 0.1 then behind.Unit else Vector3.new(0, 0, 1)
			local lateral = Vector3.new(-behind.Z, 0, behind.X) * side
			goal = pos + (behind + lateral * 0.6).Unit * math.max(3, def.reach * 0.7)
			m.flanking = true
		else
			m.flanking = nil
		end
	end
    if (m.dungeon or m.veteran) and dist>def.reach+4 then
        local here=root.CFrame.Position
        if now>=(m.probeAt or 0) then
            if m.probe and flat(here-m.probe).Magnitude<1.1 then
                m.escapeUntil=now+.48
                m.escapeSign=-(m.escapeSign or (if m.flank>0 then 1 else -1))
            end
            m.probe,m.probeAt=here,now+.85
        end
        if (m.escapeUntil or 0)>now then goal=here+Vector3.new(-away.Z,0,away.X)*10*m.escapeSign-away*2 end
    end
    if m.footing and dist < root.Size.Z / 2 + 1.5 then goal = root.CFrame.Position end -- (you stand at its body already: it doesn't walk onto you)
	local round = if pack and group and kind == "player" and now > m.cool and dist < def.reach + 2 then MonsterAI.ask(pack, "show", m, tgt, pos, away, now) else nil
    go(round or goal)
	if pack and group and m.cool - now > 0.55 then
		MonsterAI.ask(pack, "tease", m, group, dist, now, ctx)
	end
    if dist < def.reach and now > m.cool and not round then
        if group then
            if group.nextSwing>now or (reserve and dist>def.reach*.55) then return end
            if pack and MonsterAI.ask(pack,"slot",group,now+windOf(m))==false then return end -- (one lands at a time)
            group.nextSwing=now+.24
        end
		if T.hitAndRun[def.beh] then
			m.dartUntil = now + def.cd * 0.7 + 0.5
		elseif pack then
			MonsterAI.ask(pack, "struck", m, now)
		end
		-- (pressure: with company on the same Hunter, it strikes again sooner)
		local cd = def.cd
		if tac and (tac.pressure or 0) > 0 then
			local near = 0
			for _, a in ctx.allies(m, 22) do
				local ar = a.model.PrimaryPart
				if ar and (ar.CFrame.Position - pos).Magnitude < 14 then
					near += 1
				end
			end
			if near >= 2 then
				cd *= 1 - tac.pressure
				m.pressed = (m.pressed or 0) + 1
			end
		end
		if pack and group then
			cd *= MonsterAI.ask(pack, "pace", group) or 1 -- (while others wait, those whose turn it is strike the oftener)
		end
		m.cool = now + cd
		if m.ambushNext then
			-- (out of hiding there's no wind-up: that's the point of an ambush)
			m.ambushNext = nil
			strike(m, tgt, S.ambush.mult, ctx)
		else
			blow(m, tgt, 1, ctx)
		end
	end
end

-- everything in flight, the passives, buffs wearing off, summons fading
function MonsterAI.update(monsters: { any }, ctx: any)
	local now = ctx.now
	local dt = math.clamp(now - (MonsterAI.lastUpdate or now), 0, 1)
	MonsterAI.lastUpdate = now
	-- (what's due: run it; some of it schedules more)
	local due = {}
	local keep = {}
	for _, p in MonsterAI.pending do
		if p.at <= now then
			table.insert(due, p)
		else
			table.insert(keep, p)
		end
	end
	MonsterAI.pending = keep
	for _, p in due do
		local ok, err = pcall(p.fn)
		if not ok then
			warn("[MonsterAI] " .. tostring(err))
		end
	end
	for _, m in monsters do
		if m.mending and (m.hum.Health <= 0 or m.mending.who.hum.Health <= 0) then
			MonsterAI.unmend(m) -- (the line goes with whichever of them falls)
		end
		if m.model.Parent and m.cds then
			if m.hum.Health > 0 then
				if m.holds then
					for _, untilT in m.holds do
						if untilT <= now then
							MonsterAI.pace(m, now)
							break
						end
					end
				end
				passives(m, ctx, dt)
			end
			if m.empoweredUntil and m.empoweredUntil <= now then
				m.empoweredUntil = nil
				m.model:SetAttribute("Empowered", nil)
				m.hum.WalkSpeed = m.baseSpeed or m.hum.WalkSpeed
			end
		end
	end
end

-- (tests: forget everything in flight)
function MonsterAI.reset()
	MonsterAI.pending = {}
	MonsterAI.zones = {}
	MonsterAI.lastUpdate = nil
end

-- the Night Carnival's (Hunter/CarnivalAttacks): landed by a file of their own, each exactly where the floor says
do
	local ok, err = pcall(function()
		MonsterAI.Carnival = require(script.Parent:WaitForChild("CarnivalMoves"))
		MonsterAI.Carnival.install(MonsterAI, {
			START = START, schedule = schedule, zone = zone, strike = strike, face = face, setTele = setTele, done = done, fx = fx,
			headPos = headPos, packOf = packOf, shellOn = shellOn, mendLine = mendLine, mostHurt = mostHurt,
		})
	end)
	if not ok then
		MonsterAI.Carnival = nil
		warn("[MonsterAI] no carnival: " .. tostring(err))
	end
end

if MonsterAI.Pack then
	MonsterAI.Pack.tools = {
		schedule = schedule, area = area, fx = fx, zone = zone, START = START, KEEP_AWAY = KEEP_AWAY, windOf = windOf, strike = strike, S = S,
		players = function(ctx: any, at: Vector3, r: number): { any }
			local out = {}
			for _, v in ctx.targets(at, r) do
				if v.kind == "player" then
					table.insert(out, v)
				end
			end
			return out
		end,
	}
end

return MonsterAI
