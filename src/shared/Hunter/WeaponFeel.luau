--[[
	HOW A WEAPON FEELS (BitLeveling): its weight, and everything that follows from it, in one table
	both sides read, so what the server lands and what the client shows are the same blow.

	WEIGHTS   light (knives, fists, wands), medium (swords, spears, staffs, bows), heavy (axes,
	          maces, polearms, shields), crushing (greatswords, mauls):
		tempo     how long each blow takes against a medium one (and the same share harder, so
		          the damage over time doesn't change: the server multiplies by it)
		contact   where in a blow it lands (0 to 1 of its time); fin: the same for a chain's last
		stop      hit-stop in seconds: a chain's blow, its last, a heavy blow
		knock     how hard a landed blow pushes (the server, on anything but a boss), the same three
		flinch    how far the struck body is thrown on screen (client/MonsterAnim.struck)
		kick      how far the camera is knocked along the blow (client/CombatFx.nudge)
		step      studs a second the attacker is carried into the blow (client/HunterLive)

	SIGNATURES  a weapon's HEAVY attack (right click, or a held attack): what it is called, how long
	          until it lands and how long it takes, in frames at 30 a second (ready 0 / wound up /
	          lands / recovered), after the Raid Kit's own timing table. The poses are
	          client/WeaponMoves' (the same ids), the effects client/SignatureFx's.

		WeaponFeel.weightOf(family) -> "light" | "medium" | "heavy" | "crushing"
		WeaponFeel.of(family) -> the weight's row
		WeaponFeel.blow(family, step, haste) -> { wait, dur, contact, mult }   one blow of the chain:
		          seconds to the next, seconds it is drawn over, seconds until it lands
		WeaponFeel.signatureOf(family, weaponId?) -> id, row    row: { wind, hit, total } in seconds
		WeaponFeel.heavy(family, weaponId?, haste) -> { hit, total, wait, recover, id, hits = { { seconds, share } } }
		WeaponFeel.EARLY   how much too early the server still takes a press (seconds)
]]
local WeaponGrips = require(script.Parent:WaitForChild("WeaponGrips"))

local WeaponFeel = {}

WeaponFeel.WEIGHTS = {
	light = { tempo = 0.86, contact = 0.3, fin = 0.36, stop = { 0.028, 0.055, 0.075 }, knock = { 0, 12, 20 }, flinch = 0.7, kick = 0.6, step = 15 },
	medium = { tempo = 1, contact = 0.33, fin = 0.4, stop = { 0.04, 0.08, 0.1 }, knock = { 4, 18, 28 }, flinch = 1, kick = 1, step = 13 },
	heavy = { tempo = 1.2, contact = 0.42, fin = 0.47, stop = { 0.058, 0.1, 0.12 }, knock = { 8, 24, 34 }, flinch = 1.4, kick = 1.4, step = 11 },
	crushing = { tempo = 1.42, contact = 0.47, fin = 0.52, stop = { 0.075, 0.12, 0.14 }, knock = { 12, 30, 40 }, flinch = 1.9, kick = 1.9, step = 10 },
}

-- by how a family is held (Hunter/WeaponGrips' kinds), then the ones that differ
local OF_KIND = {
	blade = "medium", greatblade = "crushing", chopper = "heavy", mace = "heavy", maul = "crushing", spear = "medium", polearm = "heavy",
	dagger = "light", pair = "medium", knives = "light", fists = "light", lash = "medium", shield = "heavy", bow = "medium", crossbow = "medium",
	thrown = "light", staff = "medium", wand = "light", focus = "medium", healstaff = "medium", healwand = "light", healfocus = "medium",
}
local OF_FAMILY = { rapier = "light", lance = "heavy", kusarigama = "light", karambit = "light", sickles = "light", tonfa = "light", arbalest = "heavy", handbows = "light", buckler = "medium", axes = "heavy", javelin = "medium", throwingaxes = "medium" }

function WeaponFeel.weightOf(family: string?): string
	if family and OF_FAMILY[family] then
		return OF_FAMILY[family]
	end
	return OF_KIND[WeaponGrips.of(family).kind] or "medium"
end
function WeaponFeel.of(family: string?): any
	return WeaponFeel.WEIGHTS[WeaponFeel.weightOf(family)]
end

-- the chain, at a medium weapon's tempo: the wait before the next blow, and how long one takes
WeaponFeel.STEP_WAIT = { 0.34, 0.38, 0.44, 0.78 }
WeaponFeel.STEP_DUR = { 0.34, 0.38, 0.44, 0.62 }
WeaponFeel.CHAIN_GAP = 1.05 -- (a pause longer than this starts the chain again)
WeaponFeel.EARLY = 0.07
function WeaponFeel.blow(family: string?, step: number?, haste: number?): any
	local w = WeaponFeel.of(family)
	local i = math.clamp(math.floor(step or 1), 1, 4)
	local k = w.tempo * math.clamp(haste or 1, 0.5, 1.6)
	local dur = WeaponFeel.STEP_DUR[i] * k
	return { wait = WeaponFeel.STEP_WAIT[i] * k, dur = dur, contact = dur * (if i == 4 then w.fin else w.contact), mult = w.tempo, gap = math.max(WeaponFeel.CHAIN_GAP, WeaponFeel.STEP_WAIT[i] * k + 0.55) }
end

-- (frames at 30 a second: wound up / lands / recovered)
local function F(wind: number, hit: number, total: number, weight: string?): any
	return { wind = wind / 30, hit = hit / 30, total = total / 30, weight = weight }
end
WeaponFeel.SIGNATURES = {
	crossSlash = F(5, 9, 19), -- Rift Fangs: both blades across, an X left hanging
	needleThrust = F(6, 10, 22), -- Night Needle: a straight line, through
	bloomRings = F(12, 18, 32), -- Dawnbloom: the crown raised, then three rings
	pageSweep = F(10, 20, 36), -- Seraph: a hand swept over the open pages
	starBolt = F(10, 15, 29), -- Orbit: a star loosed from the ring
	orbThrow = F(14, 19, 35), -- Eclipse: the orb thrown, and back
	floorSlam = F(15, 22, 42), -- Kiln: over the head and into the floor
	risingCut = F(7, 11, 24), -- Sunder: from the hip, up through the body
	shieldBash = F(9, 14, 28), -- Bastion: the shoulder and the shield driven in
	groundStrike = F(18, 26, 48), -- Iron Vow: everything it weighs, brought down
	jabPair = F(5, 8, 24), -- Aegis: left, then right (its own two blows: see hits)
	redlineShot = F(12, 17, 32), -- Redline: a full draw
	-- (families the kit has no weapon for)
	driveThrust = F(9, 14, 28), -- spears and lances: the whole body behind the point
	reapSweep = F(12, 18, 34), -- halberds, glaives, scythes: a full turn at the waist
	lashCrack = F(8, 14, 28), -- whips and chains
	fanThrow = F(7, 11, 24), -- knives, stars, axes thrown
	gustFan = F(9, 14, 28), -- war fans
}
-- (a move that lands more than once: when, and each one's share of the blow)
WeaponFeel.SIGNATURES.jabPair.hits = { { 8 / 30, 0.45 }, { 14 / 30, 0.55 } }
local SIG_KIND = {
	blade = "risingCut", greatblade = "floorSlam", chopper = "groundStrike", mace = "groundStrike", maul = "groundStrike", spear = "driveThrust", polearm = "reapSweep",
	dagger = "needleThrust", pair = "crossSlash", knives = "crossSlash", fists = "jabPair", lash = "lashCrack", shield = "shieldBash", bow = "redlineShot", crossbow = "redlineShot",
	thrown = "fanThrow", staff = "starBolt", wand = "starBolt", focus = "orbThrow", healstaff = "bloomRings", healwand = "bloomRings", healfocus = "bloomRings",
}
local SIG_FAMILY = { rapier = "needleThrust", tome = "pageSweep", codex = "pageSweep", tablet = "pageSweep", mirror = "pageSweep", warfan = "gustFan", featherfan = "gustFan", blowgun = "redlineShot", kusarigama = "lashCrack", spikeshield = "jabPair" }
-- the Raid Kit's own weapons, by a piece of their id or name (whatever family they are filed in)
WeaponFeel.KIT = {
	{ "rift", "fang", "crossSlash" }, { "night", "needle", "needleThrust" }, { "dawnbloom", "", "bloomRings" }, { "seraph", "", "pageSweep" },
	{ "orbit", "", "starBolt" }, { "eclipse", "", "orbThrow" }, { "kiln", "", "floorSlam" }, { "sunder", "", "risingCut" }, { "bastion", "", "shieldBash" },
	{ "iron", "vow", "groundStrike" }, { "aegis", "", "jabPair" }, { "redline", "", "redlineShot" },
}
-- the kit weapons whose move doesn't fit another way of holding (a shield named Aegis still bashes)
local NEEDS = { jabPair = { fists = true }, shieldBash = { shield = true }, redlineShot = { bow = true, crossbow = true }, crossSlash = { knives = true, pair = true }, orbThrow = { focus = true }, pageSweep = { focus = true, healfocus = true } }
-- one of the kit's own (it keeps its own colours when it has no element)
function WeaponFeel.isKit(weaponId: string?): boolean
	if type(weaponId) == "string" and weaponId ~= "" then
		local id = string.lower(weaponId)
		for _, k in WeaponFeel.KIT do
			if string.find(id, k[1], 1, true) and string.find(id, k[2], 1, true) then
				return true
			end
		end
	end
	return false
end
-- how long a shot of it is in the air over `studs` (the server has already landed it: quick)
function WeaponFeel.flight(sig: string?, arrow: boolean?, studs: number): number
	if sig == "orbThrow" then
		return math.clamp(studs / 190, 0.08, 0.24)
	elseif sig == "starBolt" then
		return math.clamp(studs / 260, 0.05, 0.2)
	elseif sig == "redlineShot" then
		return math.clamp(studs / 420, 0.03, 0.14)
	elseif arrow then
		return math.clamp(studs / 300, 0.05, 0.22)
	end
	return 0
end
function WeaponFeel.signatureOf(family: string?, weaponId: string?): (string, any)
	local kind = WeaponGrips.of(family).kind
	if type(weaponId) == "string" and weaponId ~= "" then
		local id = string.lower(weaponId)
		for _, k in WeaponFeel.KIT do
			if string.find(id, k[1], 1, true) and string.find(id, k[2], 1, true) and (NEEDS[k[3]] == nil or NEEDS[k[3]][kind]) then
				return k[3], WeaponFeel.SIGNATURES[k[3]]
			end
		end
	end
	local id = (family and SIG_FAMILY[family]) or SIG_KIND[kind] or "risingCut"
	return id, WeaponFeel.SIGNATURES[id]
end
-- a heavy blow: when it lands, how long it takes, and the wait before another blow of any kind
function WeaponFeel.heavy(family: string?, weaponId: string?, haste: number?): any
	local id, s = WeaponFeel.signatureOf(family, weaponId)
	local k = math.clamp(haste or 1, 0.7, 1.3)
	local hits = {}
	for i, h in s.hits or { { s.hit, 1 } } do
		hits[i] = { h[1] * k, h[2] }
	end
	return { id = id, hits = hits, wind = s.wind * k, hit = s.hit * k, total = s.total * k, wait = math.max(1.5 * k, s.total * k), recover = math.max(s.hit * k + 0.2, s.total * k - 0.12) }
end

-- how heavy one blow is, 0 (a light jab) to 3 (a crushing finisher): what the effects size by
function WeaponFeel.force(family: string?, step: number?, heavy: boolean?): number
	local base = ({ light = 0.35, medium = 0.75, heavy = 1.15, crushing = 1.6 })[WeaponFeel.weightOf(family)] or 0.75
	local i = math.clamp(math.floor(step or 1), 1, 4)
	return math.clamp(base + (if heavy then 1.25 elseif i == 4 then 0.95 else (i - 1) * 0.12), 0, 3)
end
-- a row's three numbers (stop, knock): a chain's blow, its last, a heavy one
function WeaponFeel.pick(list: { number }, step: number?, heavy: boolean?): number
	return if heavy then list[3] elseif (step or 1) >= 4 then list[2] else list[1]
end

return WeaponFeel
