--!optimize 2
--[[
	HOW EACH FAMILY FIGHTS AND IS HURT (BitLeveling): the part of client/MonsterAnim that is a
	family's own. MonsterAnim gives the gait, the wind-up and the strike as numbers (0 to 1, a blow
	drawn back as wind and let go as strike); here they become a goblin's hop, a wolf's lunge, a
	golem dropping its weight, a wraith sliding through. And the joints only the remade models have
	(elbows, knees, a jaw, a boss's chest, neck and hand: tools/blender/mk_*.py) are moved with the
	old ones, so nothing swings like a plank.

		Moves.own(r)                               -- this rig's manner, or nil: then the plain blow
		Moves.attack(r, pose, layer, st, w, k)     -- the family's blow; w wound up, k struck
		Moves.hurt(r, pose, layer, h)              -- how it takes one; h 0 to about 2.5
		Moves.finish(r, pose, layer, s)            -- elbows, knees, jaws, a hurt boss's stance
		Moves.wrist(r, pose, w, k)                 -- the hand that holds a weapon (finish calls it)

	A limb turns about its own joint: +X swings an arm or leg forward, +Z lifts a right one outward;
	the trunk leans back with +X and turns its right shoulder forward with +Y. s is the body's size.
]]

local Moves = {}

local function R(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(x, y or 0, z or 0)
end
local P = CFrame.new
local clamp, sin, cos, pi = math.clamp, math.sin, math.cos, math.pi

-- family -> its manner
local MANNER: { [string]: string } = {
	goblins = "hop", kobolds = "hop", gremlins = "hop",
	orcs = "chop", high_orcs = "chop", lizardfolk = "chop", demons = "chop", cinderfolk = "chop", constructs = "chop",
	ogres = "heave", trolls = "heave", giants = "heave", plants = "heave",
	golems = "slab", sporefolk = "slab",
	ice_elves = "fence", forest_elves = "fence", dark_elves = "fence", dwarves = "hew",
	undead = "lurch", marionettes = "slide", masques = "slide",
	wolves = "lunge", hounds = "lunge", great_cats = "pounce", bears = "maul", lycans = "maul",
	boars = "gore", gloomhorns = "gore", rollbacks = "gore", woolhorns = "gore", minotaurs = "bull",
	drakes = "snap", dragonkin = "snap", basilisks = "snap", shellbacks = "snap",
	spiders = "rear", ants = "rear", mantises = "rear", beetles = "rear", hermits = "rear",
	harpies = "stoop", wasps = "stoop", skyrays = "stoop", rimemoths = "stoop", foldwings = "stoop",
	centaurs = "chop",
}

local MELEE = { swing = true, slam = true, claw = true, bite = true, horn = true, lunge = true, peck = true, sting = true }
local ATTACK: { [string]: any } = {}
local HURT: { [string]: any } = {}

function Moves.own(r: any): string?
	local m = r.manner
	if m == nil then
		m = if r.joints and r.joints.Lid then "chest" else MANNER[r.family] or false
		if m == "lurch" and r.gait == "float" then
			m = "slide"
		elseif m == "lurch" and r.gait ~= "biped" then
			m = false
		end
		r.manner = m
	end
	return m or nil
end

-- both of a pair: fn(side) gives the right one's turn as x, y, z (mirrored for the left)
local function pair(add: any, name: string, x: number, y: number?, z: number?)
	add(name .. "R", R(x, y or 0, z or 0))
	add(name .. "L", R(x, -(y or 0), -(z or 0)))
end

-- ── goblins and their like: a crouch, a hop, the weapon brought down in the air; hit, they duck ──
ATTACK.hop = function(add: any, w: number, k: number, s: number, st: string, _r: any)
	local up = sin(clamp(k, 0, 1) * pi)
	add("Torso", P(0, (-0.30 * w + 0.55 * up - 0.18 * k) * s, (0.30 * w - 0.60 * k) * s) * R(0.18 * w - 0.62 * k, -0.45 * w + 0.35 * k, 0))
	add("LegR", P(0, (0.05 * w + 0.50 * up) * s, -0.35 * k * s) * R(0.55 * w - 0.45 * k + 0.5 * up))
	add("LegL", P(0, (0.05 * w + 0.50 * up) * s, -0.35 * k * s) * R(-0.35 * w + 0.70 * k + 0.4 * up))
	add("ShinR", R(-0.75 * w - 0.9 * up))
	add("ShinL", R(-0.75 * w - 0.9 * up))
	add("Head", R(0.25 * w + 0.30 * k, 0.35 * w - 0.25 * k, 0))
	add("ArmR", R(2.75 * w + 0.75 * k, 0, 0.30 * w))
	add("ForeR", R(1.15 * w + 0.10 * k))
	add("ArmL", R(0.55 * w - 0.95 * k, 0, -0.55 * w - 0.35 * k))
	add("ForeL", R(0.9 * w + 0.3 * k))
	add("Jaw", R(0.15 * w + 0.55 * k))
	add("Tail", R(0.4 * w - 0.6 * k))
end
HURT.hop = function(add: any, h: number, s: number, _r: any)
	-- (folded small, arms over its head, a hop back)
	add("Torso", P(0, -0.32 * h * s, 0.22 * h * s) * R(-0.55 * h, 0, 0.12 * h))
	add("Head", R(-0.45 * h, 0.25 * h, 0))
	pair(add, "Arm", 1.9 * h, 0, -0.35 * h)
	pair(add, "Fore", 1.3 * h)
	add("LegR", P(0, 0.1 * h * s, 0) * R(0.7 * h))
	add("LegL", R(0.35 * h))
	pair(add, "Shin", -1.0 * h)
	add("Jaw", R(0.4 * h))
end

-- ── orcs, demons, lizardfolk: turned right round behind the weapon, a step, a chop across ──
ATTACK.chop = function(add: any, w: number, k: number, s: number, _st: string, _r: any)
	add("Torso", P(0, (-0.08 * w - 0.14 * k) * s, (0.10 * w - 0.34 * k) * s) * R(0.12 * w - 0.34 * k, -0.75 * w + 0.62 * k, -0.10 * w + 0.12 * k))
	add("Chest", R(0, -0.30 * w + 0.35 * k, 0))
	add("Head", R(0.05 * w + 0.12 * k, 0.70 * w - 0.45 * k, 0))
	add("ArmR", R(2.05 * w + 1.15 * k, -0.5 * k, 0.75 * w - 0.45 * k))
	add("ForeR", R(1.20 * w + 0.15 * k))
	add("HandR", R(0.35 * w - 0.45 * k))
	add("ArmL", R(0.75 * w - 0.55 * k, 0, -0.30 * w - 0.45 * k))
	add("ForeL", R(1.0 * w + 0.6 * k))
	add("LegL", R(-0.10 * w + 0.62 * k))
	add("LegR", R(0.10 * w - 0.48 * k))
	add("ShinL", R(-0.10 * w - 0.55 * k))
	add("ShinR", R(-0.30 * w - 0.25 * k))
	add("Jaw", R(0.55 * k))
end
HURT.chop = function(add: any, h: number, s: number, _r: any)
	-- (one shoulder knocked back, the head whipped round)
	add("Torso", P(0, -0.06 * h * s, 0.20 * h * s) * R(0.16 * h, -0.55 * h, 0.12 * h))
	add("Head", R(0.10 * h, -0.45 * h, 0.22 * h))
	add("ArmR", R(-0.55 * h, 0, 0.35 * h))
	add("ArmL", R(0.75 * h, 0, -0.15 * h))
	add("ForeL", R(1.1 * h))
	add("ForeR", R(0.4 * h))
	add("LegR", R(-0.42 * h))
	add("ShinR", R(-0.35 * h))
	add("ShinL", R(-0.25 * h))
	add("Jaw", R(0.35 * h))
end

-- ── ogres, trolls, giants: belly out and the club behind the head, then all of it into the floor ──
ATTACK.heave = function(add: any, w: number, k: number, s: number, st: string, _r: any)
	local both = if st == "slam" or st == "claw" then 1 else 0.35
	add("Torso", P(0, (0.05 * w - 0.42 * k) * s, (0.22 * w - 0.38 * k) * s) * R(0.42 * w - 0.86 * k, -0.35 * w + 0.22 * k, 0))
	add("Head", R(-0.20 * w + 0.45 * k, 0.25 * w, 0))
	add("ArmR", R(2.90 * w + 1.35 * k, 0, 0.18 * w))
	add("ForeR", R(1.25 * w + 0.05 * k))
	add("ArmL", R((0.9 + 2.0 * both) * w + (0.15 + 1.1 * both) * k, 0, -0.45 * w + 0.15 * k))
	add("ForeL", R(0.6 * w + 0.3 * k))
	add("LegL", P(0, 0.42 * w * s, 0) * R(0.75 * w + 0.30 * k))
	add("ShinL", R(-1.0 * w - 0.55 * k))
	add("LegR", R(-0.10 * w - 0.35 * k))
	add("ShinR", R(-0.15 * w - 0.55 * k))
	add("Jaw", R(0.20 * w + 0.70 * k))
end
HURT.heave = function(add: any, h: number, s: number, _r: any)
	-- (too big to be thrown: it rocks onto one leg, belly out, an arm up over its face)
	add("Torso", P(0.10 * h * s, -0.05 * h * s, 0.10 * h * s) * R(0.34 * h, 0.12 * h, -0.20 * h))
	add("Head", R(0.42 * h, -0.30 * h, 0))
	add("ArmL", R(2.0 * h, 0, 0.30 * h))
	add("ForeL", R(1.25 * h))
	add("ArmR", R(-0.45 * h, 0, 0.65 * h))
	add("LegL", P(0, 0.18 * h * s, 0) * R(0.55 * h))
	add("ShinL", R(-0.7 * h))
	add("Jaw", R(0.7 * h))
end

-- ── a mimic: it rears back with its lid thrown wide, jumps, and the lid slams shut on you ──
ATTACK.chest = function(add: any, w: number, k: number, s: number, _st: string, _r: any)
	add("Body", P(0, (0.18 * w + 0.12 * k) * s, (0.25 * w - 0.55 * k) * s) * R(0.42 * w - 0.30 * k))
	add("Lid", R(0.75 * w - 0.45 * k))
	for i = 1, 2 do
		add("LegR" .. i, R(-0.35 * w + 0.45 * k, 0, 0.30 * w))
		add("LegL" .. i, R(-0.35 * w + 0.45 * k, 0, -0.30 * w))
	end
end
HURT.chest = function(add: any, h: number, s: number, _r: any)
	add("Body", P(0, 0.10 * h * s, 0.20 * h * s) * R(0.25 * h, 0.12 * h, 0.14 * h))
	add("Lid", R(0.55 * h))
end

-- ── golems: it lifts a foot, lets its whole weight go; hit, the stones jolt apart and settle ──
ATTACK.slab = function(add: any, w: number, k: number, s: number, st: string, _r: any)
	local one = if st == "swing" or st == "claw" then 0.35 else 1
	add("Torso", P(0, (0.28 * w - 0.62 * k) * s, (0.10 * w - 0.30 * k) * s) * R(0.30 * w - 0.55 * k, 0.25 * w * (1 - one), 0))
	add("Head", R(0.25 * w - 0.10 * k))
	add("ArmR", P(0.10 * w * s, 0.30 * w * s, 0) * R(2.95 * w + 1.10 * k, 0, 0.10 * w))
	add("ArmL", P(-0.10 * w * s, 0.30 * w * one * s, 0) * R((2.95 * w + 1.10 * k) * one, 0, -0.10 * w))
	add("ForeR", R(0.55 * w - 0.05 * k))
	add("ForeL", R(0.55 * w * one))
	add("LegR", P(0, (0.45 * w - 0.10 * k) * s, 0) * R(0.55 * w + 0.10 * k))
	add("LegL", P(0, -0.10 * k * s, 0) * R(-0.10 * w - 0.15 * k))
	add("ShinR", R(-0.60 * w - 0.35 * k))
	add("ShinL", R(-0.10 * w - 0.35 * k))
end
HURT.slab = function(add: any, h: number, s: number, _r: any)
	local g = 0.17 * math.min(1.6, h) * s
	add("Torso", P(0, 0, g * 0.8) * R(0.10 * h, 0.14 * h, 0))
	add("Head", P(0.4 * g, 1.3 * g, 0) * R(0.12 * h, 0.35 * h, 0.22 * h))
	add("ArmR", P(1.4 * g, -0.3 * g, 0) * R(-0.15 * h, 0, 0.22 * h))
	add("ArmL", P(-1.6 * g, 0.5 * g, 0) * R(0.20 * h, 0, -0.30 * h))
	add("ForeR", P(0.2 * g, -1.0 * g, 0))
	add("ForeL", P(-0.2 * g, -1.2 * g, 0) * R(0.2 * h))
	add("LegR", R(-0.12 * h, 0, 0.06 * h))
	add("LegL", R(0.10 * h, 0, -0.06 * h))
end

-- ── elves: side-on, the point drawn to the hip, one long thrust; hit, they turn it past them ──
ATTACK.fence = function(add: any, w: number, k: number, s: number, _st: string, _r: any)
	add("Torso", P(0, (-0.06 * w - 0.34 * k) * s, (0.24 * w - 0.72 * k) * s) * R(0.02 * w - 0.22 * k, -1.05 * w + 0.70 * k, 0))
	add("Head", R(0.08 * k, 1.00 * w - 0.62 * k, 0))
	add("ArmR", R(-0.55 * w + 1.62 * k, 0, 0.35 * w - 0.10 * k))
	add("ForeR", R(1.65 * w - 0.05 * k))
	add("HandR", R(0.1 * w - 0.35 * k))
	add("ArmL", R(1.15 * w - 1.00 * k, 0, -0.25 * w - 0.65 * k))
	add("ForeL", R(0.35 * w + 0.35 * k))
	add("LegR", P(0, 0, 0) * R(0.12 * w + 0.98 * k))
	add("ShinR", R(-0.30 * w - 0.85 * k))
	add("LegL", R(-0.15 * w - 0.80 * k))
	add("ShinL", R(-0.35 * w - 0.10 * k))
end
HURT.fence = function(add: any, h: number, s: number, _r: any)
	add("Torso", P(-0.22 * h * s, -0.10 * h * s, 0.14 * h * s) * R(-0.12 * h, 0.75 * h, -0.18 * h))
	add("Head", R(-0.10 * h, -0.55 * h, 0.10 * h))
	add("ArmR", R(1.2 * h, 0, -0.35 * h))
	add("ForeR", R(1.2 * h))
	add("ArmL", R(-0.7 * h, 0, -0.55 * h))
	add("LegL", R(-0.55 * h))
	add("LegR", R(0.35 * h))
	pair(add, "Shin", -0.5 * h)
end

-- ── dwarves: the hammer over the shoulder, both feet off the ground behind it; hit, they dig in ──
ATTACK.hew = function(add: any, w: number, k: number, s: number, _st: string, _r: any)
	local up = sin(clamp(k, 0, 1) * pi)
	add("Torso", P(0, (-0.10 * w + 0.30 * up - 0.20 * k) * s, -0.25 * k * s) * R(0.22 * w - 0.72 * k, -0.60 * w + 0.30 * k, 0.14 * w))
	add("Head", R(0.40 * k, 0.50 * w - 0.20 * k, 0))
	add("ArmR", R(2.35 * w + 1.10 * k, 0, 0.45 * w - 0.10 * k))
	add("ForeR", R(1.45 * w + 0.10 * k))
	add("ArmL", R(1.75 * w + 0.95 * k, 0, 0.65 * w + 0.35 * k))
	add("ForeL", R(1.10 * w + 0.35 * k))
	pair(add, "Leg", 0.25 * w + 0.45 * up - 0.15 * k, 0, 0.10 * w)
	pair(add, "Shin", -0.55 * w - 0.85 * up - 0.20 * k)
end
HURT.hew = function(add: any, h: number, s: number, _r: any)
	add("Torso", P(0, -0.16 * h * s, 0.16 * h * s) * R(-0.22 * h, 0.35 * h, 0))
	add("Head", P(0, -0.08 * h * s, 0) * R(-0.35 * h, -0.20 * h, 0))
	add("ArmL", R(1.35 * h, 0, 0.25 * h))
	add("ForeL", R(1.3 * h))
	add("ArmR", R(-0.30 * h, 0, 0.25 * h))
	pair(add, "Leg", 0.35 * h, 0, 0.22 * h)
	pair(add, "Shin", -0.70 * h)
end

-- ── the walking dead: the arms flung after a lurch; hit, something slips out of its socket ──
ATTACK.lurch = function(add: any, w: number, k: number, s: number, _st: string, _r: any)
	add("Torso", P(0.10 * k * s, -0.16 * k * s, (0.16 * w - 0.42 * k) * s) * R(0.20 * w - 0.48 * k, -0.50 * w + 0.50 * k, 0.28 * w - 0.24 * k))
	add("Head", R(0.35 * w - 0.10 * k, 0.20 * w, -0.45 * w + 0.35 * k))
	add("ArmR", R(2.45 * w + 1.30 * k, 0, 0.65 * w - 0.35 * k))
	add("ForeR", R(0.35 * w + 0.75 * k))
	add("ArmL", R(-0.35 * w + 1.45 * k, 0, -0.20 * w + 0.25 * k))
	add("ForeL", R(0.15 * w + 0.30 * k))
	add("LegR", R(0.10 * w - 0.40 * k))
	add("LegL", R(-0.10 * w + 0.65 * k))
	add("ShinL", R(-0.45 * k))
	add("ShinR", R(-0.55 * w - 0.2 * k))
	add("Jaw", R(0.25 * w + 0.65 * k))
end
HURT.lurch = function(add: any, h: number, s: number, _r: any)
	add("Torso", P(0, -0.10 * h * s, 0.16 * h * s) * R(0.24 * h, 0.20 * h, -0.30 * h))
	add("Head", P(0.10 * h * s, 0.06 * h * s, 0) * R(0.20 * h, 0.55 * h, 0.55 * h))
	add("ArmR", P(0.08 * h * s, -0.10 * h * s, 0) * R(-0.35 * h, 0, 0.20 * h))
	add("ForeR", R(-0.10 * h, 0, 0.35 * h))
	add("ArmL", R(0.85 * h, 0, -0.75 * h))
	add("ForeL", R(-0.35 * h))
	add("LegR", R(0.30 * h, 0, 0.12 * h))
	pair(add, "Shin", -0.55 * h)
	add("Jaw", R(0.75 * h))
end

-- ── ghosts, puppets, masques: drawn away like cloth, then through you; hit, they tear and rejoin ──
ATTACK.slide = function(add: any, w: number, k: number, s: number, _st: string, _r: any)
	local through = sin(clamp(k, 0, 1) * pi * 0.5)
	add("Torso", P(0, (0.30 * w - 0.45 * through) * s, (0.55 * w - 1.55 * through) * s) * R(0.38 * w - 0.85 * k, -0.65 * w + 0.80 * k, 0.18 * w))
	add("Head", R(-0.15 * w + 0.60 * k, 0.55 * w - 0.45 * k, 0))
	add("ArmR", R(1.85 * w + 0.55 * k, -0.35 * k, 1.05 * w - 0.55 * k))
	add("ForeR", R(0.75 * w + 0.10 * k))
	add("ArmL", R(1.35 * w - 1.05 * k, 0, -0.35 * w - 0.65 * k))
	add("ForeL", R(0.55 * w))
	add("Tail", R(-0.35 * w + 0.55 * k))
	add("Tail2", R(-0.25 * w + 0.65 * k))
	add("Jaw", R(0.60 * k))
end
HURT.slide = function(add: any, h: number, s: number, r: any)
	local rip = (if r.seed % 2 > 1 then 1 else -1) * h
	add("Torso", P(0.32 * rip * s, 0.10 * h * s, 0.30 * h * s) * R(0.22 * h, 0, -0.26 * rip))
	add("Head", P(-0.30 * rip * s, 0.14 * h * s, 0.05 * h * s) * R(0.40 * h, 0, 0.42 * rip))
	pair(add, "Arm", -0.65 * h, 0, 1.05 * h)
	pair(add, "Fore", 0.55 * h)
	add("Tail", P(-0.16 * rip * s, 0, 0) * R(0.45 * h, 0, 0.30 * rip))
	add("Tail2", R(0.45 * h, 0, 0.35 * rip))
	add("Jaw", R(0.9 * h))
end

-- ── four-footed: Body carries the legs, the head, the tail ──
local function legs(add: any, f: number, b: number, fk: number, bk: number, wide: number?)
	add("LegR1", R(f, 0, wide or 0))
	add("LegL1", R(f, 0, -(wide or 0)))
	add("LegR2", R(b))
	add("LegL2", R(b))
	add("ShinR1", R(fk))
	add("ShinL1", R(fk))
	add("ShinR2", R(bk))
	add("ShinL2", R(bk))
end
-- a wolf gathers on its haunches and is in the air with its jaws wide; hit, it yelps and sidesteps
ATTACK.lunge = function(add: any, w: number, k: number, s: number, _st: string, _r: any)
	local up = sin(clamp(k, 0, 1) * pi * 0.85)
	add("Body", P(0, (-0.26 * w + 0.42 * up) * s, (0.42 * w - 1.05 * k) * s) * R(-0.12 * w + 0.34 * up - 0.08 * k))
	legs(add, 0.40 * w + 1.05 * k, 0.55 * w - 0.95 * k, -0.45 * w - 0.55 * up, -0.55 * w + 0.35 * k)
	add("Head", P(0, 0, -0.10 * k * s) * R(-0.30 * w + 0.12 * k))
	add("Jaw", R(0.35 * w + 1.10 * up))
	add("Tail", R(-0.35 * w + 0.55 * k))
	add("Tail2", R(-0.20 * w + 0.35 * k))
end
HURT.lunge = function(add: any, h: number, s: number, r: any)
	local d = if r.seed % 2 > 1 then 1 else -1
	add("Body", P(0.34 * d * h * s, -0.10 * h * s, 0.10 * h * s) * R(0, 0.42 * d * h, -0.34 * d * h))
	add("Head", R(0.35 * h, 0.70 * d * h, -0.25 * d * h))
	add("Jaw", R(0.75 * h))
	add("LegR1", R(0.65 * h, 0, 0.30 * h))
	add("ShinR1", R(-1.1 * h))
	add("LegL1", R(-0.15 * h, 0, -0.25 * h))
	add("LegR2", R(0.30 * h))
	add("LegL2", R(0.40 * h, 0, -0.20 * h))
	add("Tail", R(-0.95 * h, 0.25 * h, 0))
	add("Tail2", R(-0.60 * h))
end
-- a cat sinks flat, then swats with one paw from a rearing twist; hit, back arched, ears of a spring
ATTACK.pounce = function(add: any, w: number, k: number, s: number, _st: string, _r: any)
	add("Body", P(0, (-0.42 * w + 0.36 * k) * s, (0.25 * w - 0.62 * k) * s) * R(-0.10 * w + 0.42 * k, -0.15 * w + 0.40 * k, 0.10 * k))
	legs(add, 0.55 * w + 0.35 * k, 0.60 * w - 0.55 * k, -0.95 * w - 0.25 * k, -0.85 * w + 0.30 * k)
	add("LegR1", R(0.20 * w + 1.45 * k, 0, 0.55 * w - 0.25 * k))
	add("ShinR1", R(-0.40 * w + 0.35 * k))
	add("Head", R(0.10 * w - 0.30 * k, 0.15 * w - 0.30 * k, 0))
	add("Jaw", R(0.20 * w + 0.75 * k))
	add("Tail", R(0.45 * w - 0.25 * k, 0.5 * w - 0.5 * k, 0))
	add("Tail2", R(0.25 * w, 0.5 * w - 0.6 * k, 0))
end
HURT.pounce = function(add: any, h: number, s: number, _r: any)
	add("Body", P(0, 0.30 * h * s, 0.22 * h * s) * R(-0.10 * h, 0.20 * h, 0))
	add("Head", R(-0.45 * h, -0.35 * h, 0))
	add("Jaw", R(0.85 * h))
	legs(add, -0.35 * h, 0.45 * h, 0.15 * h, -0.20 * h, 0.18 * h)
	add("Tail", R(0.95 * h))
	add("Tail2", R(0.55 * h))
end
-- a bear stands up over you and comes down with a paw; hit, it sits back and bawls
ATTACK.maul = function(add: any, w: number, k: number, s: number, _st: string, r: any)
	if r.gait == "quad" then
		add("Body", P(0, (0.75 * w - 0.05 * k) * s, (0.45 * w - 0.50 * k) * s) * R(0.95 * w - 0.05 * k, 0, 0.10 * w))
		legs(add, 0.25 * w + 0.20 * k, -0.95 * w, -0.35 * w, 0.10 * w)
		add("LegR1", R(1.65 * w + 0.60 * k, 0, 0.85 * w - 0.25 * k))
		add("LegL1", R(0.85 * w - 0.10 * k, 0, -0.55 * w))
		add("ShinR1", R(-0.55 * w + 0.20 * k))
		add("Head", R(-0.65 * w - 0.10 * k, 0.15 * w - 0.25 * k, 0))
	else
		-- (a werewolf: both claws, one after the other, bent low)
		add("Torso", P(0, (-0.14 * w - 0.22 * k) * s, (0.16 * w - 0.62 * k) * s) * R(0.26 * w - 0.62 * k, -0.55 * w + 0.65 * k, 0))
		add("ArmR", R(1.85 * w + 1.05 * k, -0.45 * k, 1.05 * w - 0.55 * k))
		add("ForeR", R(0.95 * w + 0.35 * k))
		add("ArmL", R(0.95 * w - 0.55 * k, 0, -0.95 * w + 0.15 * k))
		add("ForeL", R(1.15 * w + 0.25 * k))
		add("LegR", R(0.30 * w - 0.55 * k))
		add("LegL", R(0.15 * w + 0.55 * k))
		pair(add, "Shin", -0.35 * w - 0.35 * k)
		add("Head", R(0.35 * w + 0.35 * k, 0.45 * w - 0.45 * k, 0))
	end
	add("Jaw", R(0.45 * w + 0.60 * k))
end
HURT.maul = function(add: any, h: number, s: number, r: any)
	if r.gait == "quad" then
		add("Body", P(0, 0.06 * h * s, 0.18 * h * s) * R(0.42 * h, 0.12 * h, 0.10 * h))
		legs(add, 0.55 * h, 0.35 * h, -0.55 * h, -0.45 * h, 0.12 * h)
	else
		add("Torso", P(0, -0.16 * h * s, 0.20 * h * s) * R(0.35 * h, 0.35 * h, 0))
		pair(add, "Arm", 0.55 * h, 0, 0.95 * h)
		pair(add, "Fore", 1.1 * h)
		pair(add, "Leg", 0.35 * h)
		pair(add, "Shin", -0.55 * h)
	end
	add("Head", R(0.62 * h, -0.25 * h, 0.12 * h))
	add("Jaw", R(0.95 * h))
	add("Tail", R(-0.4 * h))
end
-- horns and tusks: a hoof dragged, the head down, thrown up at the end; hit, the head shakes it off
ATTACK.gore = function(add: any, w: number, k: number, s: number, _st: string, _r: any)
	local toss = sin(clamp(k, 0, 1) * pi)
	add("Body", P(0, (-0.10 * w + 0.10 * k) * s, (0.38 * w - 0.95 * k) * s) * R(-0.20 * w + 0.22 * k))
	legs(add, 0.15 * w + 0.45 * k, 0.25 * w - 0.55 * k, -0.20 * w - 0.25 * k, -0.25 * w)
	add("LegR1", R(-0.65 * w + 0.35 * k))
	add("ShinR1", R(-0.55 * w))
	add("Head", P(0, -0.06 * w * s, 0) * R(-0.75 * w - 0.45 * toss + 0.75 * k, 0, 0.12 * k))
	add("Jaw", R(0.25 * k))
	add("Tail", R(0.55 * w + 0.4 * k))
end
HURT.gore = function(add: any, h: number, s: number, r: any)
	local q = sin(clamp(h, 0, 1) * pi * 3)
	add("Body", P(0.05 * q * s, -0.08 * h * s, 0.20 * h * s) * R(0.06 * h, 0.10 * q, 0.05 * q))
	add("Head", R(-0.30 * h, 0.55 * q + 0.15 * h, 0.35 * q))
	legs(add, 0.35 * h, 0.25 * h, -0.25 * h, -0.30 * h, 0.15 * h)
	add("Jaw", R(0.35 * h))
	add("Tail", R(0.5 * h))
end
-- drakes, basilisks, turtles: the neck coiled back, the bite, a shake; hit, the neck knots up
ATTACK.snap = function(add: any, w: number, k: number, s: number, st: string, r: any)
	local B = if r.joints.Body then "Body" else "Torso"
	add(B, P(0, (-0.12 * w + 0.04 * k) * s, (0.30 * w - 0.55 * k) * s) * R(0.20 * w - 0.22 * k, -0.18 * w + 0.12 * k, 0))
	add("Neck", R(0.55 * w - 0.35 * k, 0.15 * w, 0))
	add("Head", P(0, 0.10 * w * s, (0.12 * w - 0.60 * k) * s) * R(-0.25 * w - 0.05 * k, 0.20 * w - 0.15 * k, 0.25 * sin(k * pi * 2)))
	add("Jaw", R(0.75 * w + 0.45 * sin(clamp(k, 0, 1) * pi)))
	legs(add, 0.25 * w + 0.35 * k, 0.25 * w - 0.45 * k, -0.45 * w - 0.10 * k, -0.35 * w)
	pair(add, "Wing", 0, 0, 0.55 * w - 0.35 * k)
	add("Tail", R(0.25 * w, 0.45 * w - 0.65 * k, 0))
	add("Tail2", R(0.15 * w, 0.45 * w - 0.75 * k, 0))
	if r.joints.ArmR then
		-- (a dragon-kin on two legs strikes with its weapon too)
		ATTACK.chop(add, w, k * 0.8, s, st, r)
	end
end
HURT.snap = function(add: any, h: number, s: number, r: any)
	local B = if r.joints.Body then "Body" else "Torso"
	add(B, P(0, -0.12 * h * s, 0.22 * h * s) * R(0.10 * h, 0.22 * h, 0.12 * h))
	add("Neck", R(0.55 * h, -0.35 * h, 0))
	add("Head", P(0, 0.06 * h * s, 0.16 * h * s) * R(-0.45 * h, -0.55 * h, 0.25 * h))
	add("Jaw", R(0.85 * h))
	legs(add, 0.30 * h, 0.35 * h, -0.40 * h, -0.40 * h, 0.15 * h)
	pair(add, "Wing", 0, 0.2 * h, 0.8 * h)
	add("Tail", R(0, 0.65 * h, 0))
	add("Tail2", R(0, 0.65 * h, 0))
	pair(add, "Arm", 0.45 * h, 0, 0.45 * h)
end

-- ── a minotaur, and the champion: the shoulder turned, the horns down, then the long sweep round ──
ATTACK.bull = function(add: any, w: number, k: number, s: number, st: string, r: any)
	if st == "horn" and not r.model:GetAttribute("Boss") then
		local toss = sin(clamp(k, 0, 1) * pi)
		add("Torso", P(0, (-0.30 * w - 0.05 * k) * s, (0.32 * w - 0.95 * k) * s) * R(-0.55 * w - 0.65 * toss + 0.20 * k))
		add("Head", R(-0.30 * w - 0.20 * toss + 0.85 * k))
		pair(add, "Arm", -0.55 * w - 0.75 * k, 0, 0.35 * w + 0.25 * k)
		pair(add, "Fore", 0.9 * w + 0.4 * k)
		add("LegR", R(-0.75 * w + 0.65 * k))
		add("ShinR", R(-0.75 * w - 0.35 * k))
		add("LegL", R(0.35 * w - 0.55 * k))
		add("ShinL", R(-0.35 * w))
		return
	end
	add("Torso", P(0, (-0.16 * w - 0.20 * k) * s, (0.14 * w - 0.40 * k) * s) * R(-0.10 * w - 0.20 * k, -0.60 * w + 0.55 * k, 0))
	add("Chest", R(0.05 * w - 0.12 * k, -0.62 * w + 0.70 * k, 0))
	add("Neck", R(-0.10 * w, 0.40 * w - 0.35 * k, 0))
	add("Head", R(-0.15 * w + 0.10 * k, 0.60 * w - 0.55 * k, 0))
	-- (the axe out wide behind, brought right round at the height of a chest)
	add("ArmR", R(0.95 * w + 1.35 * k, -0.55 * w + 0.75 * k, 1.45 * w + 0.15 * k))
	add("ForeR", R(0.55 * w + 0.15 * k))
	add("HandR", R(0.25 * w - 0.35 * k, 0, 0.3 * w))
	-- (the shield before it, then flung aside)
	add("ArmL", R(1.35 * w - 0.30 * k, 0, 0.35 * w - 0.95 * k))
	add("ForeL", R(1.15 * w + 0.35 * k))
	add("LegL", R(0.35 * w + 0.35 * k))
	add("LegR", R(-0.45 * w - 0.25 * k))
	add("ShinL", R(-0.35 * w - 0.30 * k))
	add("ShinR", R(-0.45 * w - 0.10 * k))
	add("Jaw", R(0.15 * w + 0.45 * k))
end
HURT.bull = function(add: any, h: number, s: number, _r: any)
	-- (down on one knee behind the other arm, the head dropped and shaken)
	add("Torso", P(0, -0.50 * h * s, 0.10 * h * s) * R(-0.30 * h, 0.40 * h, 0))
	add("Chest", R(-0.10 * h, 0.20 * h, 0))
	add("Head", R(-0.35 * h, -0.55 * h, 0.20 * h))
	add("ArmL", R(1.45 * h, 0, 0.40 * h))
	add("ForeL", R(1.10 * h))
	add("ArmR", R(-0.40 * h, 0, 0.45 * h))
	add("LegR", R(-0.05 * h))
	add("ShinR", R(-1.35 * h))
	add("LegL", P(0, -0.10 * h * s, 0) * R(1.15 * h))
	add("ShinL", R(-1.15 * h))
	add("Jaw", R(0.55 * h))
end

-- ── spiders, ants, beetles: reared up with the front legs spread, then dropped on you; hit, they
--    clench ──
ATTACK.rear = function(add: any, w: number, k: number, s: number, _st: string, r: any)
	add("Body", P(0, (0.38 * w - 0.22 * k) * s, (0.35 * w - 0.75 * k) * s) * R(0.55 * w - 0.32 * k))
	add("Abdomen", R(-0.35 * w + 0.30 * k))
	add("Head", R(0.05 * w - 0.25 * k))
	for i = 1, #r.legsR do
		local front = i <= math.max(1, #r.legsR // 2)
		if front then
			local d = if i == 1 then 1 else 0.6
			add("LegR" .. i, R(0.35 * w * d + 0.25 * k, 0.45 * w * d - 0.35 * k, (1.05 * w - 0.35 * k) * d))
			add("LegL" .. i, R(0.35 * w * d + 0.25 * k, -(0.45 * w * d - 0.35 * k), -(1.05 * w - 0.35 * k) * d))
		else
			add("LegR" .. i, R(-0.35 * w + 0.15 * k, 0, -0.20 * w + 0.15 * k))
			add("LegL" .. i, R(-0.35 * w + 0.15 * k, 0, 0.20 * w - 0.15 * k))
		end
	end
	pair(add, "Mand", 0, 0.70 * w - 0.35 * k)
	pair(add, "Arm", 1.35 * w + 0.35 * k, 0, 0.45 * w - 0.25 * k)
	pair(add, "Fore", 0.6 * w - 0.4 * k)
	add("Jaw", R(0.6 * w))
end
HURT.rear = function(add: any, h: number, s: number, r: any)
	add("Body", P(0, -0.34 * h * s, 0.20 * h * s) * R(-0.10 * h, 0.22 * h, 0.12 * h))
	add("Abdomen", R(0.42 * h))
	for i = 1, #r.legsR do
		local a = 0.62 * h * (if i % 2 == 0 then 1 else 0.75)
		add("LegR" .. i, R(0, 0.15 * h, a))
		add("LegL" .. i, R(0, -0.15 * h, -a))
	end
	pair(add, "Arm", 0.9 * h, 0, -0.3 * h)
	pair(add, "Fore", 0.9 * h)
	pair(add, "Mand", 0, -0.5 * h)
end

-- ── whatever flies at you: up and back on spread wings, then down feet or sting first; hit, it
--    drops a wing and tumbles ──
ATTACK.stoop = function(add: any, w: number, k: number, s: number, st: string, r: any)
	local B = if r.joints.Torso and not r.joints.Body then "Torso" else "Body"
	local sting = st == "sting"
	add(B, P(0, (0.55 * w - 0.70 * k) * s, (0.40 * w - 1.00 * k) * s) * R(0.45 * w + (if sting then 0.55 else -0.45) * k, 0.15 * w, 0))
	pair(add, "Wing", 0, 0.30 * w - 0.55 * k, 0.65 * w - 0.45 * k)
	pair(add, "Leg", 0.35 * w + 0.95 * k)
	pair(add, "Shin", -0.75 * w + 0.35 * k)
	add("Head", R(-0.30 * w + 0.20 * k))
	add("Jaw", R(0.35 * w + 0.65 * k))
	add("Abdomen", R(0.30 * w - 0.85 * k))
	for i, q in { "Tail", "Tail2", "Tail3", "Tail4" } do
		add(q, R((if sting then -0.35 * w + 0.55 * k else 0.15 * w - 0.25 * k) / (1 + 0.2 * i)))
	end
	pair(add, "Arm", 0.45 * w + 0.85 * k, 0, 0.55 * w - 0.25 * k)
end
HURT.stoop = function(add: any, h: number, s: number, r: any)
	local B = if r.joints.Torso and not r.joints.Body then "Torso" else "Body"
	local d = if r.seed % 2 > 1 then 1 else -1
	add(B, P(0.20 * d * h * s, -0.42 * h * s, 0.28 * h * s) * R(0.35 * h, 0.20 * d * h, -0.62 * d * h))
	add(if d > 0 then "WingR" else "WingL", R(0, 0.55 * d * h, -0.85 * d * h))
	add(if d > 0 then "WingL" else "WingR", R(0, 0, -0.55 * d * h))
	pair(add, "Leg", 0.75 * h, 0, 0.25 * h)
	add("Head", R(0.35 * h, -0.35 * d * h, 0))
	add("Jaw", R(0.8 * h))
	add("Tail", R(0.55 * h, 0, 0.35 * d * h))
end

-- ── THE WRIST ────────────────────────────────────────────────────────────────
-- A weapon held nearly upright turned with the arm, and as the blow fell it pointed back over the
-- shoulder: the fist did the hitting. A hand that holds one has a joint of its own now (HandR, HandL:
-- tools/blender/mk_wrist.py), and here it turns through every blow, whoever's: the weapon goes up and
-- back with the wind-up, comes round, points at whoever is struck as it lands, its edge first, goes a
-- little past, and lies back in the hand as it stood. A spear is levelled at them and thrust along
-- its own length; a scythe comes round from the side with its inside edge.
--   TipR   (an attachment on the hand's part) where the blade points
--   EdgeR  the side that cuts;  EdgesR either side does;  HookR a scythe's;  none: it thrusts
-- how much a family's blow goes across rather than down, and how far back it is drawn
local ACROSS: { [string]: number } = { bull = 0.9, slide = 0.6, maul = 0.5, chop = 0.35, lurch = 0.3 }
local BACK, BACK_THRUST = 2.35, 0.9 -- radians
local PLAYERS: any = nil

local function wrists(r: any): { any }
	local out = r.wrists
	if out then
		return out
	end
	out = {}
	r.wrists = out
	local function of(part: any): string?
		for name, m in r.joints do
			if part and m.Part1 == part then
				return name
			end
		end
		return nil
	end
	for _, side in { "R", "L" } do
		local name = "Hand" .. side
		local m = r.joints[name]
		local part = m and m.Part1
		local tip = part and part:FindFirstChild("Tip" .. side)
		if tip then
			local edge, how = nil, "thrust"
			for _, q in { "Edge", "Edges", "Hook" } do
				local e = part:FindFirstChild(q .. side)
				if e then
					edge, how = e, q
				end
			end
			-- (the joints from the root out to the hand)
			local chain, at = {}, of(m.Part0)
			while at do
				table.insert(chain, 1, at)
				at = of(r.joints[at].Part0)
			end
			table.insert(out, { name = name, joint = m, tip = tip, edge = edge, how = how, chain = chain, out = if side == "R" then 1 else -1 })
		end
	end
	return out
end

-- where the blow is meant, in the root's own space: the one who plays, if they stand before it and in
-- reach of the weapon, else as far off as it reaches, at a Hunter's height
local function aim(r: any, fist: Vector3, long: number): Vector3
	local root = r.root
	local low = 2.6 - r.hip - root.Size.Y / 2
	if PLAYERS == nil then
		local ok, P_ = pcall(function()
			return game:GetService("Players")
		end)
		PLAYERS = if ok and P_ then P_ else false
	end
	local me = PLAYERS and PLAYERS.LocalPlayer
	local body = me and me.Character and me.Character.PrimaryPart
	if body then
		local at = root.CFrame:PointToObjectSpace(body.CFrame.Position)
		local flat = math.sqrt(at.X * at.X + at.Z * at.Z)
		if at.Z < 0 and math.abs(at.X) < -at.Z and flat < 1.5 * (long + math.abs(fist.Z)) + 4 and flat > 0.3 * long then
			return at
		end
	end
	local drop = fist.Y - low
	local ahead = math.max(long, math.sqrt(math.max(0, long * long - drop * drop)))
	return Vector3.new(0, low, math.min(fist.Z, 0) - ahead)
end

local function frame(b: Vector3, e: Vector3): CFrame
	local y = (e - b * e:Dot(b)).Unit
	return CFrame.fromMatrix(Vector3.zero, b, y, b:Cross(y))
end

-- a boss's own great blows are timed by the moment they land, not by a wind-up (BossImpact: MonsterAnim
-- draws the arms so): the same two numbers out of that
local SPELLS = { prism = true, light = true, eclipse = true, summon = true, overture = true }
local function great(m: Model): (number, number)
	local lands = m:GetAttribute("BossImpact")
	if type(lands) ~= "number" or SPELLS[m:GetAttribute("BossMotion")] then
		return 0, 0
	end
	local age = game:GetService("Workspace"):GetServerTimeNow() - lands
	local long = math.max(0.1, (m:GetAttribute("BossWind") or 1) :: number)
	if age < -long or age > 0.68 then
		return 0, 0
	end
	local w = math.sin(clamp((age + long) / (long * 0.84), 0, 1) * math.pi / 2) * (1 - clamp((age + 0.16) / 0.16, 0, 1))
	return w, if age < 0 then clamp((age + 0.16) / 0.16, 0, 1) else 1 - clamp(age / 0.68, 0, 1)
end

-- (w wound up, k struck; the rest of the body is posed already). False: no such hand
function Moves.wrist(r: any, pose: any, w: number, k: number): boolean
	local list = wrists(r)
	if not list[1] then
		return false
	end
	local melee = MELEE[r.atk]
	if r.model:GetAttribute("Boss") then
		local w2, k2 = great(r.model)
		if w2 + k2 > w + k then
			w, k, melee = w2, k2, true
		end
	end
	local on = clamp(w + k, 0, 1)
	for _, h in list do
		local m = h.joint
		if on < 1e-3 or not melee or r.deathT then
			pose[h.name], h.way = nil, nil
			continue
		end
		local rest = m.C1:Inverse()
		local tip = rest * h.tip.CFrame.Position
		local long = tip.Magnitude
		local b = tip / long
		local at = CFrame.identity
		for _, name in h.chain do
			local x = r.joints[name]
			at = at * x.C0 * (pose[name] or CFrame.identity) * x.C1:Inverse()
		end
		at = at * m.C0
		local to = aim(r, at.Position, long) - at.Position
		local d = to.Unit
		local across = ACROSS[Moves.own(r) or ""] or 0.2
		local back = BACK
		if h.how == "Hook" then
			across = 0.9
		elseif h.how == "thrust" then
			back = 0
		elseif Moves.own(r) == "fence" then
			back = BACK_THRUST
		end
		-- (from where it is drawn back to, over the shoulder or out to the side, to where it lands)
		local over = Vector3.new(h.out * across, 1 - across * 0.75, 0)
		-- (with a little of a plain chop in it: who stands right under the raised fist gives no side to turn about)
		local axis = d:Cross(over) + Vector3.new(0.3, 0, 0)
		axis -= d * axis:Dot(d)
		axis = if axis.Magnitude > 0.02 then axis.Unit else Vector3.new(0, 0, 1)
		local turn = back * (1 - k / math.max(1e-3, w + k)) - 0.7 * math.max(0, k - 1)
		if h.how == "thrust" then
			turn = 0
		end
		local fist = at.Rotation:Inverse()
		local full: CFrame
		if h.edge then
			local e = (rest * h.edge.CFrame.Position)
			e = (e - b * e:Dot(b)).Unit
			local first = d:Cross(axis) -- (the way it goes)
			if h.how == "Edges" then
				h.sign = h.sign or (if e:Dot(first - b * 0.01) < 0 then -1 else 1)
				e *= h.sign
			end
			full = fist * CFrame.fromAxisAngle(axis, turn) * frame(d, first) * frame(b, e):Inverse()
		else
			-- (levelled as it would be from upright, its front side down: no other way round can come of it)
			local front = Vector3.new(0, 0, -1)
			front = if math.abs(b.Z) > 0.95 then Vector3.new(0, -1, 0) else front
			local under = Vector3.new(0, -1, 0)
			under = if math.abs(d.Y) > 0.98 then Vector3.new(0, 0, if d.Y > 0 then -1 else 1) else under
			full = fist * frame(d, under) * frame(b, front):Inverse()
		end
		-- (there are two ways round to it, and near half a circle the shorter one is now this, now the
		-- other: whichever it set out on, it keeps, or the blade is on the other side from one frame to the next)
		local ax, by = full:ToAxisAngle()
		if ax.Magnitude < 0.5 or by ~= by then
			ax, by = Vector3.new(0, 1, 0), 0
		end
		if by > math.pi then
			ax, by = -ax, 2 * math.pi - by
		end
		local turns = if h.way then math.floor((h.way:Dot(ax) - by) / (2 * math.pi) + 0.5) else 0
		local way = ax * (by + turns * 2 * math.pi)
		h.way = way
		local round = way.Magnitude
		pose[h.name] = if round > 1e-4 then CFrame.fromAxisAngle(way / round, round * on) else nil
	end
	return true
end

-- ── what MonsterAnim calls ───────────────────────────────────────────────────
function Moves.attack(r: any, pose: any, layer: any, st: string, w: number, k: number): boolean
	local m = Moves.own(r)
	if not m or not MELEE[st] then
		return false
	end
	ATTACK[m](function(name: string, cf: CFrame)
		layer(pose, name, cf)
	end, w, k, r.size, st, r)
	return true
end

function Moves.hurt(r: any, pose: any, layer: any, h: number): boolean
	local m = Moves.own(r)
	if not m then
		return false
	end
	HURT[m](function(name: string, cf: CFrame)
		layer(pose, name, cf)
	end, math.min(h, 1.7) * 0.72, r.size, r)
	return true
end

-- the joints the remade models have and the old did not. s = { t, p (the stride), moving, speed,
-- wind, strike, cast, charge, breathe, own (the family's own blow was drawn) }
function Moves.finish(r: any, pose: any, layer: any, s: any)
	local j = r.joints
	local t, p, moving = s.t, s.p, s.moving
	local gait = r.gait
	local w, k = s.wind, s.strike
	if j.ForeR or j.ForeL then
		-- elbows: loose at rest, bent as it runs, cocked by the plain wind-up and straightened by the blow
		local ease = 0.16 + 0.05 * sin(t * 1.3 + r.seed)
		local run = 0.55 * moving
		local plain = if s.own then 0 else 1.05 * w + 0.10 * k
		local cast = 0.75 * s.cast
		layer(pose, "ForeR", R(ease + run * (0.6 - 0.4 * sin(p)) + plain + cast + 0.5 * s.charge))
		layer(pose, "ForeL", R(ease + run * (0.6 + 0.4 * sin(p)) + plain * 0.7 + cast + 0.5 * s.charge))
	end
	if j.ShinR and (gait ~= "flyer") then
		-- knees: the leg that comes forward folds, the one that carries is straight
		local amp = (if gait == "golem" then 0.55 elseif gait == "stomp" then 0.75 else 1.05) * moving
		local bend = 0.06 + 0.22 * s.charge + (if s.own then 0 else 0.25 * w)
		layer(pose, "ShinR", R(-math.max(0, cos(p)) * amp - bend))
		layer(pose, "ShinL", R(-math.max(0, -cos(p)) * amp - bend))
		layer(pose, "LegR", R(bend * 0.5))
		layer(pose, "LegL", R(bend * 0.5))
	elseif j.ShinR then
		layer(pose, "ShinR", R(-0.35 + 0.1 * sin(t * 2)))
		layer(pose, "ShinL", R(-0.35 + 0.1 * sin(t * 2 + 1)))
	end
	if j.ShinR1 then
		-- (four-footed: diagonal pairs)
		for i = 1, 2 do
			local d = if i % 2 == 0 then 0 else pi
			local a = 0.95 * moving
			layer(pose, "ShinR" .. i, R(-math.max(0, cos(p + d)) * a - 0.12 * s.charge))
			layer(pose, "ShinL" .. i, R(-math.max(0, cos(p + d + pi)) * a - 0.12 * s.charge))
		end
	end
	if j.Jaw and gait ~= "quad" then
		-- (breathing through its teeth; a roar as it winds up a special)
		local open = 0.05 + 0.05 * sin(t * 1.7 + r.seed) + 0.10 * moving + 0.55 * math.max(s.cast, s.charge) + (if s.own then 0 else 0.4 * k)
		layer(pose, "Jaw", R(open))
	end
	if j.Chest then
		layer(pose, "Chest", R(s.breathe * 0.8, -sin(p) * 0.10 * moving + (if s.own then 0 else -0.30 * w + 0.40 * k), 0))
	end
	if j.Neck and j.Torso then
		layer(pose, "Neck", R(-s.breathe * 0.4, sin(t * 0.43 + r.seed) * 0.12 * (1 - moving), 0))
	end
	if j.Cape then
		-- (a cloak hangs, sways, blows out behind a runner, and swings after a blow)
		layer(pose, "Cape", R(0.05 + 0.04 * sin(t * 1.2 + r.seed) + (0.42 + 0.10 * sin(p * 2)) * moving + 0.35 * k - 0.10 * w, 0, 0.05 * sin(t * 0.9 + r.seed)))
	end
	if r.deathT then
		Moves.limp(r, pose, layer, clamp((t - r.deathT) / 0.55, 0, 1))
	end
	if j.HandR and not wrists(r)[1] then
		layer(pose, "HandR", R(0.08 * sin(t * 1.1 + r.seed) + (if s.own then 0 else 0.30 * w - 0.35 * k), 0, 0))
	end
	-- badly hurt (a boss's second phase): lower, wider, breathing hard, never quite still
	local ph = r.model:GetAttribute("Phase")
	local want = if r.model:GetAttribute("Boss") and (r.model:GetAttribute("Enraged") == true or (type(ph) == "number" and ph >= 2)) then 1 else 0
	r.rageK = (r.rageK or want) + (want - (r.rageK or want)) * math.min(1, s.dt * 2.5)
	local g = r.rageK
	if g > 0.01 then
		local heave = sin(t * 3.4 + r.seed)
		if j.Torso and (j.LegR or gait == "float" or gait == "serpent") then
			layer(pose, "Torso", P(0, (-0.16 + 0.03 * heave) * r.size * g, 0) * R((-0.20 + 0.05 * heave) * g, 0, 0.05 * g))
			layer(pose, "Head", R((0.16 - 0.04 * heave) * g, 0, -0.10 * g))
			layer(pose, "ArmR", R(0.10 * g, 0, (0.26 + 0.05 * heave) * g))
			layer(pose, "ArmL", R(0.22 * g, 0, -(0.26 + 0.05 * heave) * g))
			layer(pose, "ForeR", R(0.45 * g))
			layer(pose, "ForeL", R(0.65 * g))
			layer(pose, "LegR", R(0.24 * g, 0, 0.16 * g))
			layer(pose, "LegL", R(0.24 * g, 0, -0.16 * g))
			layer(pose, "ShinR", R(-0.42 * g))
			layer(pose, "ShinL", R(-0.42 * g))
		elseif j.Body then
			layer(pose, "Body", P(0, (-0.12 + 0.03 * heave) * r.size * g, 0) * R(-0.05 * g))
			layer(pose, "Head", R((-0.14 + 0.05 * heave) * g))
			layer(pose, "Neck", R(-0.10 * g))
		end
		layer(pose, "Jaw", R((0.22 + 0.10 * heave) * g))
	end
	if j.HandR or j.HandL then
		Moves.wrist(r, pose, w, k) -- (last: it answers to all the rest)
	end
end

-- ── how it dies ──────────────────────────────────────────────────────────────
-- which way a body goes down: "back" (an insect, legs up), "side" (four feet), "heap" (stone comes
-- apart), "rise" (a ghost, a spark: up and gone), "face" (two legs: the knees, then on its front)
local FALL_GAIT = { crawler = "back", spider = "back", insect = "back", quad = "side", gallop = "side", golem = "heap", stomp = "face", float = "rise", orbit = "rise", biped = "face", hop = "face" }
local function falls(r: any): string?
	local f = r.fallsHow
	if f == nil then
		local j = r.joints
		f = FALL_GAIT[r.gait] or false
		if #(r.legsR or {}) >= 3 then
			f = "back"
		elseif j.LegR2 and j.Body then
			f = "side"
		elseif not f and j.Torso and j.LegR and not j.WingR then
			f = "face"
		end
		if f == "face" and not (j.Torso and j.LegR) or f == "back" and not j.Body or f == "side" and not j.Body then
			f = false
		end
		r.fallsHow = f
	end
	return f or nil
end

-- the joints of one going down: e 0 to 1
function Moves.limp(r: any, pose: any, layer: any, e: number)
	local how = falls(r)
	local s = r.size
	local side = if r.seed % 2 > 1 then 1 else -1
	local buckle = sin(clamp(e * 1.6, 0, 1) * pi) -- (the knees go first)
	if how == "back" then
		for i = 1, 4 do
			layer(pose, "LegR" .. i, R(0, 0, 0.95 * e))
			layer(pose, "LegL" .. i, R(0, 0, -0.95 * e))
		end
		layer(pose, "Abdomen", R(0.35 * e))
		pair(function(n: string, cf: CFrame)
			layer(pose, n, cf)
		end, "Arm", 1.1 * e, 0, -0.4 * e)
	elseif how == "side" then
		for i = 1, 2 do
			layer(pose, "LegR" .. i, R((if i == 1 then 0.55 else -0.45) * e))
			layer(pose, "LegL" .. i, R((if i == 1 then 0.25 else -0.75) * e))
			layer(pose, "ShinR" .. i, R(-0.7 * buckle))
			layer(pose, "ShinL" .. i, R(-0.7 * buckle))
		end
		layer(pose, "Head", R(0.25 * e, 0, side * 0.35 * e))
		layer(pose, "Jaw", R(0.5 * e))
	elseif how == "heap" then
		layer(pose, "Head", P(0, -0.9 * s * e, -0.5 * s * e) * R(-0.8 * e, 0.4 * e, 0))
		layer(pose, "ArmR", P(0.4 * s * e, -0.8 * s * e * e, 0) * R(0.5 * e, 0, -0.5 * e))
		layer(pose, "ArmL", P(-0.4 * s * e, -0.8 * s * e * e, 0) * R(-0.4 * e, 0, 0.5 * e))
		layer(pose, "ForeR", R(0.8 * e))
		layer(pose, "ForeL", R(0.6 * e))
	elseif how == "face" then
		layer(pose, "LegR", R(0.75 * buckle))
		layer(pose, "LegL", R(0.55 * buckle))
		layer(pose, "ShinR", R(-1.25 * buckle))
		layer(pose, "ShinL", R(-1.05 * buckle))
		layer(pose, "ArmR", R(1.6 * e * e, 0, 0.35 * e))
		layer(pose, "ArmL", R(0.6 * buckle, 0, -0.55 * e))
		layer(pose, "Head", R(-0.35 * buckle + 0.3 * e, side * 0.7 * e, 0))
		layer(pose, "Jaw", R(0.4 * e))
	elseif how == "rise" then
		layer(pose, "Head", R(0.7 * e))
		layer(pose, "ArmR", R(0.3 * e, 0, 1.3 * e))
		layer(pose, "ArmL", R(0.3 * e, 0, -1.3 * e))
	end
end

-- the whole body going down, in the root's own space (h = the root's height over the ground);
-- nil: MonsterAnim's plain fall
function Moves.fall(r: any, e: number, h: number): CFrame?
	local how = falls(r)
	local s = r.size
	local side = if r.seed % 2 > 1 then 1 else -1
	if how == "back" then
		return P(0, 0.9 * s * sin(clamp(e, 0, 1) * pi) - h * 0.25 * e, 0) * R(0, 0, side * 2.95 * e)
	elseif how == "side" then
		return P(-side * h * 0.35 * e, -h * 0.55 * e, 0) * R(0.05 * e, 0, side * 1.42 * e)
	elseif how == "face" then
		local k = clamp((e - 0.25) / 0.75, 0, 1)
		return P(0, -0.28 * h * sin(clamp(e * 1.6, 0, 1) * pi), 0) * P(0, -h + 0.45 * s * k, 0) * R(-1.45 * k * k, 0, side * 0.12 * k) * P(0, h, 0)
	elseif how == "heap" then
		return P(0, -h * 0.42 * e * e, 0) * R(-0.30 * e, 0, side * 0.16 * e)
	elseif how == "rise" then
		return P(0, 1.6 * s * e, 0) * R(0, side * 2.4 * e * e, 0)
	end
	return nil
end

Moves.MANNER, Moves.ATTACK, Moves.HURT = MANNER, ATTACK, HURT
return Moves
