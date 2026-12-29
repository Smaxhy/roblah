--[[
	WEAPON GRIPS (BitLeveling): how every weapon family is held, carried and swung, in one table.
	The look of a weapon is Hunter/WeaponModels (its builders); this is where it goes on the body
	and how it fights. R6 has no hands: the grip point is the bottom of the arm (Roblox's
	RightGripAttachment), and a weapon turns there on an unseen WRIST joint.

	Every family in Hunter/Weapons.FAMILIES has an entry:
		hold      "one"     one weapon in the right hand
		          "two"     a two-handed weapon: the right hand holds it, the left hand takes the
		                    handle too (client/PlayerAnim reaches the left arm to `support`)
		          "pole"    a pole (spear, lance, staff...): held in the right hand; `twoHanded`
		                    poles have the left hand forward on the shaft
		          "dual"    one in each hand
		          "shield"  a shield strapped on the left forearm, a weapon in the right
		          "fist"    worn on the arms' ends (gauntlets, claws): nothing to aim or carry
		          "bow"     a bow in the left hand (the arrows from the quiver on the back)
		          "focus"   an orb, a lantern, a book, a bell: held up, not swung like a blade
		          "thrown"  knives, stars, javelins: one in hand, the rest on the belt or back
		twoHanded true when both arms are in the pose and the left hand sits on the weapon
		support   (two-handed) studs along the weapon from the grip to the left hand: less than 0
		          toward the pommel or butt (a sword's long grip), more than 0 toward the tip (a
		          spear's front hand)
		aim       true when the wrist points the weapon where the blow goes; false keeps it as
		          built (a hanging lantern, a shield, a bow, a book)
		stance    the fight stance (client/PlayerAnim.STANCES)
		m1        the M1 chain (client/PlayerAnim.CHAINS; the server's hitbox follows it)
		reach     studs to the centre of what is hit (plus its size), for the M1
		arc       how wide the M1 reaches: the cosine of the half angle in front (-1: all round)
		width     (thrusts) the half width of the line a thrust hits, in studs
		ranged    "bolt" (a spell), "arrow", "throw": the M1 flies to the nearest foe in front,
		          up to `range` studs
		heal      true: each M1 mends you and the Hunters near you (and still bonks)
		carry     where it sits when not in hand (Sheathed): "hipL" (a sword at the left hip),
		          "hipR" (a wand, a lantern down the right thigh), "hips" (a pair, one down each
		          thigh), "lowBack" (daggers across the small of the back), "backUp" (an axe or a
		          mace on the back, head up), "back" (big blades across the back, handle over the
		          right shoulder), "backPole" (poles, staffs and bows across the back, head up),
		          "backX" (a pair crossed on the back), "backFlat" (a shield flat on the back),
		          "worn" (stays on). Hunter/Holsters lays it against whatever is worn there

		WeaponGrips.of(family)                 the entry (a sword's for an unknown family)
		WeaponGrips.hitbox(family, heavy)      reach, arc, width for one blow
		WeaponGrips.inReach(family, heavy, off, look, size)   whether a blow lands on a foe there
		WeaponGrips.healShare(last, landed, roleMult)          a healing M1's share of Health
		WeaponGrips.carryOf(family, side)      { dir, flat, place } for the carry slot
		WeaponGrips.FAMILY_LIST                every family with an entry
		WeaponGrips.HOLDS, STANCES, M1S, CARRIES   the values each field takes
]]

local WeaponGrips = {}

WeaponGrips.HOLDS = { "one", "two", "pole", "dual", "shield", "fist", "bow", "focus", "thrown" }
WeaponGrips.STANCES = { "blade", "twohand", "dual", "spear", "lance", "heavy", "dagger", "bow", "staff", "wand", "focus", "shield", "fists", "thrown" }
WeaponGrips.M1S = { "slash", "cleave", "chop", "smash", "thrust", "lance", "polearm", "stab", "dual", "punch", "lash", "bash", "shot", "throw", "cast", "gust", "heal" }
WeaponGrips.CARRIES = { "hipL", "hipR", "hips", "beltR", "lowBack", "backUp", "back", "backPole", "backX", "backFlat", "worn" }

-- the shared shapes, then each family as one of them with its own numbers on top
local KINDS = {
	blade = { hold = "one", aim = true, stance = "blade", m1 = "slash", reach = 9, arc = 0.25, carry = "hipL" },
	greatblade = { hold = "two", twoHanded = true, support = -0.55, aim = true, stance = "twohand", m1 = "cleave", reach = 10.5, arc = 0.05, carry = "back" },
	chopper = { hold = "one", aim = true, stance = "heavy", m1 = "chop", reach = 8.5, arc = 0.35, carry = "backUp" },
	mace = { hold = "one", aim = true, stance = "heavy", m1 = "smash", reach = 7.5, arc = 0.0, carry = "backUp" },
	maul = { hold = "two", twoHanded = true, support = -0.6, aim = true, stance = "twohand", m1 = "smash", reach = 8.5, arc = -0.05, carry = "backPole" },
	spear = { hold = "pole", twoHanded = true, support = 1.5, aim = true, stance = "spear", m1 = "thrust", reach = 13, arc = 0.82, width = 2.6, carry = "backPole" },
	polearm = { hold = "pole", twoHanded = true, support = 1.4, aim = true, stance = "spear", m1 = "polearm", reach = 12, arc = 0.3, carry = "backPole" },
	dagger = { hold = "one", aim = true, stance = "dagger", m1 = "stab", reach = 6.5, arc = 0.45, carry = "lowBack" },
	pair = { hold = "dual", aim = true, stance = "dual", m1 = "dual", reach = 8, arc = 0.25, carry = "lowBack" },
	knives = { hold = "dual", aim = true, stance = "dagger", m1 = "stab", reach = 6.5, arc = 0.4, carry = "lowBack" },
	fists = { hold = "fist", aim = false, stance = "fists", m1 = "punch", reach = 6.5, arc = 0.45, carry = "worn" },
	lash = { hold = "one", aim = true, stance = "blade", m1 = "lash", reach = 12, arc = 0.55, carry = "hipR" },
	shield = { hold = "shield", aim = true, stance = "shield", m1 = "bash", reach = 7, arc = 0.2, carry = "backFlat" },
	bow = { hold = "bow", aim = true, stance = "bow", m1 = "shot", reach = 9, arc = 0.25, ranged = "arrow", range = 86, carry = "backPole" },
	crossbow = { hold = "one", aim = true, stance = "wand", m1 = "shot", reach = 9, arc = 0.25, ranged = "arrow", range = 86, carry = "hipR" },
	thrown = { hold = "thrown", aim = false, stance = "thrown", m1 = "throw", reach = 8, arc = 0.3, ranged = "throw", range = 58, carry = "hipR" },
	staff = { hold = "pole", aim = true, stance = "staff", m1 = "cast", reach = 8, arc = 0.3, ranged = "bolt", range = 118, carry = "backPole" },
	wand = { hold = "one", aim = true, stance = "wand", m1 = "cast", reach = 8, arc = 0.3, ranged = "bolt", range = 118, carry = "hipR" },
	focus = { hold = "focus", aim = false, stance = "focus", m1 = "cast", reach = 8, arc = 0.3, ranged = "bolt", range = 118, carry = "hipR" },
	healstaff = { hold = "pole", aim = true, stance = "staff", m1 = "heal", reach = 7.5, arc = 0.2, heal = true, carry = "backPole" },
	healwand = { hold = "one", aim = true, stance = "wand", m1 = "heal", reach = 7, arc = 0.2, heal = true, carry = "hipR" },
	healfocus = { hold = "focus", aim = false, stance = "focus", m1 = "heal", reach = 7, arc = 0.2, heal = true, carry = "hipR" },
}

local function as(kind: string, extra: { [string]: any }?): any
	local e = table.clone(KINDS[kind])
	e.kind = kind
	for k, v in extra or {} do
		e[k] = v
	end
	return e
end

WeaponGrips.FAMILIES = {
	-- fighter
	sword = as("blade"),
	katana = as("blade", { reach = 9.5 }),
	odachi = as("greatblade", { support = -0.75, m1 = "slash", reach = 11 }),
	twinswords = as("pair", { carry = "backX" }),
	greatsword = as("greatblade"),
	cleaver = as("chopper", { reach = 8 }),
	scythe = as("polearm", { support = 1.2, stance = "twohand", m1 = "polearm", reach = 11.5, arc = -0.1 }),
	spear = as("spear"),
	trident = as("spear", { reach = 12.5 }),
	axe = as("chopper"),
	axes = as("pair", { m1 = "chop", arc = 0.3, carry = "backUp" }),
	greataxe = as("maul", { m1 = "chop", reach = 10, arc = 0.15 }),
	warhammer = as("maul", { reach = 9 }),
	gauntlets = as("fists"),
	falchion = as("blade"),
	-- tanker
	shield = as("shield"),
	buckler = as("shield", { reach = 7.5, arc = 0.25 }),
	towershield = as("shield", { reach = 6.5, arc = 0.1 }),
	mace = as("mace"),
	hammer = as("maul"),
	flail = as("mace", { reach = 9, arc = 0.15, carry = "hipR" }),
	halberd = as("polearm", { reach = 12.5 }),
	glaive = as("polearm", { reach = 12.5, arc = 0.25 }),
	-- (a lance is couched under the right arm, one-handed; the left arm guards)
	lance = as("spear", { twoHanded = false, support = false, stance = "lance", m1 = "lance", reach = 13.5, arc = 0.86, width = 2.4 }),
	warpick = as("mace", { m1 = "chop", reach = 8, arc = 0.3 }),
	bardiche = as("polearm", { reach = 12, arc = 0.2 }),
	spikeshield = as("shield", { m1 = "punch", aim = false, reach = 6.5, arc = 0.4, carry = "worn" }),
	roundshield = as("shield", { m1 = "chop" }),
	warclub = as("maul", { hold = "one", twoHanded = false, stance = "heavy" }),
	shieldspear = as("shield", { m1 = "thrust", reach = 12, arc = 0.78, width = 2.4 }),
	-- assassin
	dagger = as("dagger"),
	daggers = as("knives"),
	rapier = as("blade", { m1 = "thrust", reach = 10, arc = 0.75, width = 2 }),
	sai = as("knives"),
	katar = as("fists"),
	claws = as("fists"),
	whip = as("lash"),
	chainblade = as("lash", { reach = 11 }),
	kusarigama = as("lash", { hold = "dual", stance = "dual", reach = 11, carry = "lowBack" }),
	tanto = as("dagger"),
	karambit = as("knives", { m1 = "dual", reach = 6, arc = 0.35 }),
	hookswords = as("pair", { carry = "backX" }),
	sickles = as("pair", { reach = 7, arc = 0.3 }),
	shuriken = as("thrown", { range = 62 }),
	tonfa = as("pair", { m1 = "punch", reach = 6.5, arc = 0.4 }),
	-- ranger
	bow = as("bow"),
	longbow = as("bow", { range = 96 }),
	crossbow = as("crossbow"),
	arbalest = as("crossbow", { hold = "two", twoHanded = true, support = 1.1, range = 92, carry = "backPole" }),
	javelin = as("thrown", { hold = "thrown", aim = true, stance = "spear", range = 56, carry = "backPole" }),
	kunai = as("thrown"),
	chakram = as("thrown", { hold = "dual", stance = "dual", range = 52, carry = "hips" }),
	recurve = as("bow"),
	compound = as("bow", { range = 92 }),
	handbows = as("crossbow", { hold = "dual", stance = "dual", range = 70, carry = "hips" }),
	sling = as("thrown", { range = 60 }),
	boomerang = as("thrown", { range = 52 }),
	throwingaxes = as("thrown", { range = 50 }),
	blowgun = as("thrown", { m1 = "shot", ranged = "arrow", aim = true, stance = "wand", range = 70 }),
	bolas = as("thrown", { range = 50 }),
	-- mage
	staff = as("staff"),
	wand = as("wand"),
	orb = as("focus"),
	crystal = as("focus"),
	tome = as("focus"),
	codex = as("focus"),
	tablet = as("focus"),
	warfan = as("wand", { m1 = "gust", ranged = nil, range = nil, reach = 13, arc = 0.5 }),
	spellblade = as("blade"),
	twinorbs = as("focus", { hold = "dual", stance = "focus", carry = "hips" }),
	prism = as("focus"),
	hourglass = as("focus"),
	quill = as("wand"),
	runegauntlet = as("fists"),
	runestones = as("focus"),
	-- healer
	censer = as("healfocus"),
	thurible = as("healfocus"),
	bell = as("healfocus"),
	rod = as("healstaff", { ranged = "bolt", range = 96 }),
	scepter = as("healwand", { ranged = "bolt", range = 96 }),
	crescent = as("healstaff"),
	lotus = as("healstaff"),
	sundisc = as("healfocus"),
	beads = as("healfocus"),
	vessel = as("healfocus"),
	dewwand = as("healwand"),
	harp = as("healfocus"),
	featherfan = as("healwand", { m1 = "gust", reach = 12, arc = 0.45 }),
	mirror = as("healfocus"),
	parasol = as("healstaff", { m1 = "bash", stance = "blade", carry = "backPole" }),
}

WeaponGrips.FAMILY_LIST = {}
for id in WeaponGrips.FAMILIES do
	table.insert(WeaponGrips.FAMILY_LIST, id)
end
table.sort(WeaponGrips.FAMILY_LIST)

local DEFAULT = WeaponGrips.FAMILIES.sword
-- what an empty hand does: fists
WeaponGrips.BARE = as("fists")

function WeaponGrips.of(family: string?): any
	if family == nil or family == "" then
		return WeaponGrips.BARE
	end
	return WeaponGrips.FAMILIES[family] or DEFAULT
end

-- the M1's hitbox: how far (to the centre of what is hit, plus its size), how wide (the cosine
-- of the half angle), and for a thrust the half width of its line. A heavy blow reaches a
-- little further and wider; a ranged weapon's own blow up close is a short bonk.
function WeaponGrips.hitbox(family: string?, heavy: boolean?): (number, number, number?)
	local g = WeaponGrips.of(family)
	local reach, arc, width = g.reach or 9, g.arc or 0.25, g.width
	if heavy then
		reach += 2
		arc = math.max(-1, arc - 0.25)
		width = if width then width + 0.6 else nil
	end
	return reach, arc, width
end

-- whether an M1 lands on something `off` away (from the Hunter to it, studs) of size `size`,
-- the Hunter facing `look` (flat, unit): close enough, and in the blow's arc or, for a thrust, in
-- its line (server/HunterLive's M1 asks this for every foe)
function WeaponGrips.inReach(family: string?, heavy: boolean?, off: Vector3, look: Vector3, size: number?): boolean
	local reach, arc, width = WeaponGrips.hitbox(family, heavy)
	local sz = size or 1
	local flatOff = Vector3.new(off.X, 0, off.Z)
	-- (its middle may be far over your head while it stands right before you: what counts is how far off
	-- its body is, up or down as well as along the floor)
	local over = math.max(0, math.abs(off.Y) - 2 - sz * 3)
	local d = math.sqrt(flatOff.Magnitude ^ 2 + over ^ 2)
	if d >= reach + sz * 2 then
		return false
	end
	if d < 3 then
		return true
	end
	if flatOff.Magnitude < 0.05 or look:Dot(flatOff.Unit) > arc then
		return true
	end
	local ahead = look:Dot(flatOff)
	return width ~= nil and ahead > 0 and (flatOff - look * ahead).Magnitude < width + sz
end
-- how much of the most Health a healing weapon's M1 gives back to you and the Hunters near you:
-- every blow mends (more when it lands, most on a chain's last), a Healer's a little more
WeaponGrips.HEAL_RADIUS = 16
function WeaponGrips.healShare(last: boolean?, landed: boolean?, roleMult: number?): number
	return (if last then 0.04 else 0.015) * (roleMult or 1) * (if landed then 1 else 0.6)
end

-- the sides a family holds something in (which arms get a wrist)
function WeaponGrips.hands(family: string?): { string }
	local g = WeaponGrips.of(family)
	if g.hold == "dual" or g.hold == "fist" then
		return { "Right", "Left" }
	elseif g.hold == "bow" then
		return { "Left" }
	elseif g.hold == "shield" then
		return { "Right", "Left" }
	end
	return { "Right" }
end

-- whether the wrist on this side points the weapon in a fight (a shield's arm and a bow's
-- never do: they stay as strapped and as drawn)
function WeaponGrips.aims(family: string?, side: string): boolean
	local g = WeaponGrips.of(family)
	if not g.aim then
		return false
	end
	if g.hold == "shield" and side == "Left" then
		return false
	end
	if family == "tonfa" then
		return false -- (its bar lies along the forearm: the arm points it)
	end
	return true
end

--[[ THE CARRY SLOTS, in the Torso's space (X right, Y up, -Z forward, +Z the back):
		dir    where the weapon's tip points (from its grip)
		flat   where the weapon's flat side faces (its thinnest way)
		place  { x, y, z } where its middle goes across the body, or with `at` the point that many
		       studs from the grip toward the tip; "maxY" its top at that y; "side" 1 / -1 it rests
		       against the right / left hip (otherwise against the back)
	How far out it sits is never written here: Hunter/Holsters brings it in until it touches.
	A pair puts the left hand's piece on the other side (x and dir mirrored). ]]
-- (a script without Roblox's Vector3, such as a plain data check that loads Hunter/Abilities,
-- gets plain { X, Y, Z } tables instead)
local function v3(x: number, y: number, z: number): any
	if Vector3 ~= nil then
		return Vector3.new(x, y, z)
	end
	return { X = x, Y = y, Z = z }
end
local function unit(x: number, y: number, z: number): any
	local m = math.sqrt(x * x + y * y + z * z)
	return v3(x / m, y / m, z / m)
end
WeaponGrips.CARRY = {
	-- a sword at the left hip: the guard by the belt just ahead of the hanging hand, the hilt
	-- forward and up, the blade back and down past the thigh
	hipL = { dir = unit(0, -0.5, 0.86), flat = v3(1, 0, 0), place = { side = -1, at = 0.52, y = -1.12, z = -0.62 } },
	-- a wand, a lantern, a crossbow hanging down the right thigh, below the hand
	hipR = { dir = unit(0, -0.99, 0.12), flat = v3(1, 0, 0), place = { side = 1, maxY = -1.06, z = 0 } },
	-- a pair of small things, one down each thigh
	hips = { dir = unit(0, -0.99, 0.12), flat = v3(1, 0, 0), place = { side = 1, maxY = -1.06, z = 0 } },
	-- a book, an orb, a cup at the right hip, the right way up, below the hand
	beltR = { dir = unit(0, 1, 0), flat = v3(1, 0, 0), place = { side = 1, maxY = -1.06, z = 0 } },
	-- a dagger or a pair of them across the small of the back, a handle out past each side
	lowBack = { dir = unit(-0.95, -0.3, 0), flat = v3(0, 0, 1), place = { x = 0.12, y = -0.66 } },
	-- an axe or a mace across the back, its head up behind the right shoulder
	backUp = { dir = unit(0.5, 0.87, 0), flat = v3(0, 0, 1), place = { x = 0.12, y = -0.05 } },
	-- a big blade across the back: the handle over the right shoulder, the tip by the left hip
	back = { dir = unit(-0.5, -0.86, 0), flat = v3(0, 0, 1), place = { x = 0.22, y = 0.1 } },
	-- a pole, a staff, a bow across the back, the head up over the right shoulder
	backPole = { dir = unit(0.42, 0.9, 0), flat = v3(0, 0, 1), place = { x = 0.35, y = 0.4 } },
	-- a pair crossed on the back, the handles over both shoulders
	backX = { dir = unit(-0.55, -0.83, 0), flat = v3(0, 0, 1), place = { x = 0.1, y = 0.15 } },
	-- a shield flat on the back
	backFlat = { dir = unit(0, 1, 0), flat = v3(0, 0, 1), upright = true, place = { x = 0, y = 0.05 } },
}
-- the longest thing that hangs down a thigh clear of the floor (studs)
WeaponGrips.THIGH = 1.85

-- the carry slot for one side's piece: a pair's left piece mirrored to the left. own: a weapon that
-- sits elsewhere than its family; len: how long it is (too long for a thigh, it goes on the back)
function WeaponGrips.carryOf(family: string?, side: string?, own: string?, len: number?): any?
	local g = WeaponGrips.of(family)
	local slot = own or g.carry
	if slot == "worn" or slot == nil then
		return nil
	end
	-- (a shield's right hand weapon: a sword at the left hip, a short one down the right thigh; the
	-- shield itself on the back)
	if g.hold == "shield" and side == "Right" then
		slot = if (len or 3) > 4.6 then "backPole" elseif (len or 3) > WeaponGrips.THIGH then "hipL" else "hipR"
	elseif (slot == "hipR" or slot == "hips") and len and len > WeaponGrips.THIGH then
		slot = "backUp"
	end
	local c = WeaponGrips.CARRY[slot]
	if not c then
		return nil
	end
	local out = { slot = slot, dir = c.dir, flat = c.flat, upright = c.upright, place = table.clone(c.place) }
	if side == "Left" and g.hold ~= "shield" and g.hold ~= "bow" and slot ~= "backFlat" then
		out.dir = Vector3.new(-c.dir.X, c.dir.Y, c.dir.Z)
		local p = out.place
		if p.side then
			p.side = -p.side
		end
		if type(p.x) == "number" then
			p.x = -p.x
		end
	end
	return out
end

return WeaponGrips
