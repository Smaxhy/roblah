--[[
	A BOSS THAT READS THE FIGHT (BitLeveling, server; pure: no Roblox services, so the tests drive
	it directly). The owner: "keep working on NPCs' smartness and dungeon bosses".

	server/HunterLive/Dungeon's bossPattern asks this, each time the boss is ready for its next
	marked blow, WHO to go after and WHAT to do, instead of a random Hunter and a random move:

	  - it reads the fight: who has hurt it most lately (threat, fading), who is healing the
	    others, who keeps their distance, who is low, who stands bunched up, who just used their
	    ultimate;
	  - its FAMILY decides how it thinks (BossMind.STYLE): a beast hunts the weak and the lone; a
	    brute punishes whoever hurts it most; a swarm-queen goes for the healer; a flier and a
	    caster punish those who hang back; a tactician (orcs, goblins, elves...) breaks the healer
	    first, then the rest;
	  - its PHASE decides how hard it thinks: phase 1 it probes (the one who hurts it, plain
	    blows), phase 2 it punishes (its family's focus, a two-blow combo), phase 3 and on it goes
	    for the kill (the lowest one standing, combos of three at A and S);
	  - its MOVES fit the target: someone far off gets the charge, the chasing slams, the stones;
	    someone close the sweep and the spin; a bunch the ring, the nova, the slam; a room with
	    pillars the COVER blow (hide behind one), and a charge into a pillar leaves it open;
	  - it REACTS to an ultimate cast near it: a brute braces (takes less for a moment, then
	    answers), a beast leaps clear and charges the caster, a caster answers at once on whoever
	    cast it. Once every so often, never in a loop;
	  - its taunt-holders: whoever provoked it (a Tanker's Provoke, an NPC Tanker's taunt) is its
	    target while the taunt holds. A Tanker really holds a boss.

	Fair, always: every blow is still marked on the floor first (Dungeon's telegraph), a reaction
	has a cooldown, a brace ends with it open to hits, and the numbers (damage, timing) stay the
	Dungeon's own. The existing fight tests clear the same bosses.

		local mind = BossMind.new(boss, family, rank)
		BossMind.noteDealt(mind, who, amount, now)      a blow on the boss
		BossMind.noteCast(mind, who, ab, now)           a move cast in the room (heals, ultimates)
		BossMind.pickTarget(mind, fighters, now, phase, provoker?) -> fighter?, reason
			fighters = { { key, pos, share, class, ally? } }; the boss's place in mind.here
		BossMind.pickMove(mind, pool, ctx, rnd?) -> move, followUps
			ctx = { dist, bunch, phase, rank, enraged, lastMove, cover (the room has pillars) }
		BossMind.react(mind, now) -> reaction?          { kind = "brace"|"evade"|"punish", who }
		BossMind.covered(from, p, obstacles) -> boolean a pillar between the boss and p
		BossMind.styleOf(family) -> style
]]

local BossMind = {}

-- how each family thinks: the moves it likes, who it goes after, how it answers an ultimate,
-- and its combos (a move, then what follows it)
BossMind.STYLE = {
	beast = {
		name = "beast",
		focus = "weakest",
		react = "evade",
		likes = { charge = 3, chase = 2.6, sweep = 2, slam = 1.2, spin = 1.6 },
		combos = { charge = { "sweep" }, chase = { "slam" }, sweep = { "charge" } },
	},
	brute = {
		name = "brute",
		focus = "threat",
		react = "brace",
		likes = { slam = 3, cross = 2.2, ring = 2, lattice = 2, spin = 1.6, meteor = 2 },
		combos = { slam = { "ring" }, cross = { "slam" }, ring = { "cross" } },
	},
	swarm = {
		name = "swarm",
		focus = "healer",
		react = "punish",
		likes = { summon = 3, stones = 2.6, chase = 2, nova = 1.6 },
		combos = { summon = { "stones" }, stones = { "chase" }, chase = { "stones" } },
	},
	flier = {
		name = "flier",
		focus = "ranged",
		react = "evade",
		likes = { stones = 3, charge = 2.4, meteor = 2.4, chase = 2, ring = 1.4 },
		combos = { charge = { "stones" }, stones = { "charge" } },
	},
	caster = {
		name = "caster",
		focus = "ranged",
		react = "punish",
		likes = { light = 3, lattice = 3, nova = 3, ring = 2, stones = 2, cross = 1.4 },
		combos = { ring = { "nova" }, lattice = { "light" }, stones = { "ring" }, cross = { "lattice" } },
	},
	tactician = {
		name = "tactician",
		focus = "healer",
		react = "brace",
		likes = { summon = 2.4, cross = 2, charge = 2, chase = 2, sweep = 1.6 },
		combos = { summon = { "charge" }, charge = { "cross" }, cross = { "chase" } },
	},
}
local FAMILY = {
	wolves = "beast", bears = "beast", boars = "beast", great_cats = "beast", lycans = "beast", hounds = "beast",
	basilisks = "beast", vermin = "beast", dragonkin = "beast",
	giants = "brute", ogres = "brute", trolls = "brute", golems = "brute", constructs = "brute", minotaurs = "brute",
	beetles = "brute", shellbacks = "brute", centaurs = "brute",
	ants = "swarm", spiders = "swarm", mantises = "swarm", centipedes = "swarm", scorpions = "swarm", slimes = "swarm",
	sporefolk = "swarm", plants = "swarm",
	harpies = "flier", drakes = "flier",
	elementals = "caster", demons = "caster", dark_elves = "caster", ice_elves = "caster", naga = "caster",
	goblins = "tactician", kobolds = "tactician", orcs = "tactician", high_orcs = "tactician", dwarves = "tactician",
	forest_elves = "tactician", lizardfolk = "tactician", gremlins = "tactician", aquatic = "caster",
	-- (these had no line here, so a lich, a wraith and a hollow king all fought like a giant)
	undead = "caster", totems = "caster", orreries = "caster", driftjellies = "caster", anglers = "caster", glassborn = "caster", glimmersnails = "caster",
	-- (the Shattered Sky's, the one that got away and the steppe's last: as they always thought, now said)
	sky_low = "brute", sky_cinder = "brute", sky_reef = "brute", sky_rime = "brute", sky_dusk = "brute", sky_noon = "brute", sky_guard = "brute", ga_cast = "brute", steppe_last = "brute",
	rollbacks = "brute", gourdlings = "brute", cinderfolk = "brute", kettlekin = "brute", kettle_lords = "brute", steppe_cast = "brute", lowharbor = "tactician", hermits = "brute", gloomhorns = "beast", woolhorns = "beast",
	skyrays = "flier", foldwings = "flier", rimemoths = "flier", wasps = "swarm", masques = "tactician", marionettes = "tactician", carnival = "tactician", carnival_cast = "tactician",
}
BossMind.FAMILY = FAMILY
-- (a body that fights another way than the rest of its family: the dead who carry a blade, or have wings)
local KIND = { grave_knight = "brute", bone_drake = "flier", hollow_king = "tactician" }
BossMind.KIND = KIND

-- the numbers
BossMind.TUNE = {
	stick = 4, -- seconds it keeps a target before it thinks again (unless something forces it)
	threatFade = 6, -- seconds for a blow's threat to halve
	far = 26, -- this far off counts as hanging back
	bunch = 12, -- this close to the target counts as bunched up with them
	reactEvery = 12, -- seconds between two reactions to an ultimate
	reactWindow = 1.6, -- an ultimate cast this recently is answered
	brace = { take = 0.55, time = 2.2, open = 1.3, openFor = 2 },
}
local T = BossMind.TUNE

local RANGED = { mage = true, ranger = true, healer = true }

function BossMind.styleOf(family: string?, kind: string?): any
	return BossMind.STYLE[KIND[tostring(kind or "")] or FAMILY[tostring(family or "")] or "brute"]
end

function BossMind.new(boss: any?, family: string?, rank: number?): any
	return {
		style = BossMind.styleOf(family, type(boss) == "table" and boss.kind or nil),
		rank = rank or 1,
		threat = {}, -- [key] = { v, at }
		healed = {}, -- [key] = time of the last heal/shield they cast
		ults = {}, -- [key] = time of their last ultimate
		reactedAt = -1e9,
		target = nil,
		targetSince = -1e9,
		reason = nil,
		boss = boss,
		log = {}, -- (tests) what it thought
	}
end

local function fade(e: any?, now: number): number
	if not e then
		return 0
	end
	return e.v * 0.5 ^ ((now - e.at) / T.threatFade)
end
function BossMind.threatOf(mind: any, key: any, now: number): number
	return fade(mind.threat[key], now)
end

function BossMind.noteDealt(mind: any, key: any, amount: number, now: number)
	if not mind or key == nil or not (amount and amount > 0) then
		return
	end
	local v = fade(mind.threat[key], now) + amount
	mind.threat[key] = { v = v, at = now }
end

function BossMind.noteCast(mind: any, key: any, ab: any, now: number)
	if not mind or key == nil or type(ab) ~= "table" then
		return
	end
	if ab.kind == "heal" or (ab.kind == "shield" and ab.allies) or ab.heal then
		mind.healed[key] = now
	end
	if ab.slot == "G" then
		mind.ults[key] = now
	end
end

-- who to go after
function BossMind.pickTarget(mind: any, fighters: { any }, now: number, phase: number, provoker: any?): (any?, string?)
	if #fighters == 0 then
		return nil, nil
	end
	-- (a taunt holds it, while it lasts)
	if provoker ~= nil then
		for _, f in fighters do
			if f.key == provoker then
				mind.target, mind.targetSince, mind.reason = f.key, now, "taunt"
				return f, "taunt"
			end
		end
	end
	-- (it keeps its mind made up for a few seconds)
	if mind.target ~= nil and now - mind.targetSince < T.stick then
		for _, f in fighters do
			if f.key == mind.target then
				return f, mind.reason
			end
		end
	end
	local focus = mind.style.focus
	if phase <= 1 then
		focus = "threat"
	elseif phase >= 3 then
		-- (the kill: the lowest one standing, if anyone is low enough to finish)
		local low, ls = nil, 0.45
		for _, f in fighters do
			if (f.share or 1) < ls then
				low, ls = f, f.share
			end
		end
		if low then
			mind.target, mind.targetSince, mind.reason = low.key, now, "finish"
			return low, "finish"
		end
	end
	local best, bestScore, why = nil, -math.huge, focus
	local maxThreat = 1
	for _, f in fighters do
		maxThreat = math.max(maxThreat, fade(mind.threat[f.key], now))
	end
	for i, f in fighters do
		local threat = fade(mind.threat[f.key], now) / maxThreat -- 0..1
		local score = threat * 10
		local healer = (now - (mind.healed[f.key] or -1e9)) < 8 or f.class == "healer"
		local far = (f.dist or 0) > T.far or RANGED[f.class or ""] == true
		if focus == "healer" and healer then
			score += 14
		elseif focus == "ranged" and far then
			score += 12
		elseif focus == "weakest" then
			score += (1 - (f.share or 1)) * 14 + (if (f.alone or false) then 5 else 0)
		end
		-- (an NPC Hunter is worth less of its time than a player, unless it provoked it)
		if f.ally then
			score -= 4
		end
		-- (and a little of the order they stand in, so a tie goes the same way every time)
		score -= i * 0.01
		if score > bestScore then
			best, bestScore = f, score
			why = if focus == "healer" and healer then "healer" elseif focus == "ranged" and far then "ranged" elseif focus == "weakest" then "weakest" else "threat"
		end
	end
	if best then
		if best.key ~= mind.target then
			mind.switches = (mind.switches or 0) + 1
		end
		mind.target, mind.targetSince, mind.reason = best.key, now, why
		table.insert(mind.log, { at = now, target = best.key, why = why })
		if #mind.log > 40 then
			table.remove(mind.log, 1)
		end
	end
	return best, why
end

-- what to do to them
local CLOSE = { sweep = 2.2, spin = 2, slam = 1.4, cross = 1.2 }
local FAR = { charge = 2.4, chase = 2.6, stones = 2, lattice = 1.4, meteor = 1.2 }
local BUNCH = { slam = 2, nova = 2.4, ring = 2.2, stones = 1.6, meteor = 1.6, cover = 1.4 }
function BossMind.pickMove(mind: any, pool: { string }, ctx: any, rnd: (() -> number)?): (string?, { string })
	if #pool == 0 then
		return nil, {}
	end
	local r = rnd or math.random
	local style = mind.style
	local dist = ctx.dist or 15
	local best, bestScore = nil, -math.huge
	for _, mv in pool do
		local score = (style.likes[mv] or 1)
		if dist > T.far then
			score += FAR[mv] or 0
			-- (a ring leaves its middle safe, a sweep doesn't reach: useless on someone far off)
			if mv == "sweep" or mv == "spin" then
				score -= 2.5
			end
		elseif dist < 14 then
			score += CLOSE[mv] or 0
			if mv == "ring" then
				score -= 2 -- (its middle is safe, and that's where they stand)
			end
		end
		if (ctx.bunch or 0) >= 2 then
			score += BUNCH[mv] or 0
		end
		if mv == "cover" then
			score += if ctx.cover then 1.5 else -99
		end
		if mv == ctx.lastMove then
			score -= 3
		end
		-- (a little chance in it: a boss isn't a clock)
		score += r() * 1.6
		if score > bestScore then
			best, bestScore = mv, score
		end
	end
	-- a combo: phase 2 adds one more blow, phase 3 on (at A and S) two
	local follow = {}
	local phase = ctx.phase or 1
	if best and phase >= 2 then
		local n = if phase >= 3 and (ctx.rank or 1) >= 5 then 2 else 1
		local nextOf = style.combos[best]
		local cur = best
		for _ = 1, n do
			local nx = nextOf and nextOf[1]
			if not nx or not table.find(pool, nx) then
				break
			end
			table.insert(follow, nx)
			cur = nx
			nextOf = style.combos[cur]
		end
	end
	return best, follow
end

-- an ultimate cast near it: how it answers (once in a while)
function BossMind.react(mind: any, now: number): any?
	if now - mind.reactedAt < T.reactEvery then
		return nil
	end
	local who, at = nil, -1e9
	for k, t in mind.ults do
		if now - t <= T.reactWindow and t > at then
			who, at = k, t
		end
	end
	if who == nil then
		return nil
	end
	mind.reactedAt = now
	mind.ults[who] = nil
	return { kind = mind.style.react, who = who }
end

-- a pillar between the boss and a point (cover from a blow across the room)
function BossMind.covered(from: Vector3, p: Vector3, obstacles: { any }?): boolean
	if not obstacles then
		return false
	end
	local d = Vector3.new(p.X - from.X, 0, p.Z - from.Z)
	local len = d.Magnitude
	if len < 2 then
		return false
	end
	local dir = d / len
	for _, o in obstacles do
		local rel = Vector3.new(o.x - from.X, 0, o.z - from.Z)
		local t = rel:Dot(dir)
		if t > 0 and t < len then
			local off = (rel - dir * t).Magnitude
			if off <= (o.r or 3) + 0.5 then
				return true
			end
		end
	end
	return false
end

return BossMind
