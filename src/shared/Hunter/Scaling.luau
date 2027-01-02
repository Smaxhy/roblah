--[[
	ONE DAMAGE MODEL (BitLeveling). Every number a fight is made of is worked out here: what a
	blow and a move do, how much of a blow gets through, a Hunter's Health, and how strong the
	monsters of a Gate are. The server decides (server/HunterLive/Power gathers what a Hunter
	has and asks this file); the client may ask the same questions for a tooltip, because it is
	all plain numbers: no Roblox globals, no dice, nothing kept. The tables it was tuned against,
	before and after, are in docs/BALANCE.md; tests/scaling_check holds them there.

	THE BLOW

		unit   = BASE[rank] x (1 + STAT) x (1 + GEAR) x (1 + TRAINING) x (1 + RISE) x (1 + MOMENT)
		blow   = unit x the blow's own share (1, 1.1, 1.3, 1.8 along a chain; 2.6 heavy)
		move   = unit x the move's own multiplier (Hunter/Abilities, by slot and tier)
		landed = soft ceiling of (blow or move x (1 + TARGET) x crit)

	There are six groups. Inside a group bonuses ADD; past a group's soft cap each further point
	is worth less and less, so nothing is ever useless and nothing explodes. Two groups never
	meet except by one multiplication.

		STAT       the stats the weapon scales on (its letters, Hunter/Attributes), life, worn,
		           and build points together
		GEAR       the weapon: its grade and stars and shine, made more by its level, Keen, an
		           Infusion, every stat step its Hunter has reached and all it asks being met;
		           then a scroll and damage worn. Short of what it asks, part of it is lost
		TRAINING   what the Hunter knows: class skills, constellation, title, archetype, build
		RISE       what the Hunter has become: the class upgrade (S+..SSS+), a move's mastery
		MOMENT     what is true for a while: an aura, the upgraded form, rage, a full MP bar
		TARGET     what the foe is suffering: marked, broken, frozen, launched, struck from
		           behind, nearly down, a boss to a Gatebreaker

	THE OTHER WAY

		taken  = blow x 1 / (1 + armour) x guard     (armour points add; 1 point halves a blow)
		Health = RANK_HP[rank] x (1 + Vitality + HEALTH group)

	THE MONSTERS  a Gate's trash, elites and bosses have Health measured in blows of a TYPICAL
	Hunter of that rank (Scaling.TYPICAL), and that is all they are measured by: the Gate's rank,
	its kind, its difficulty, and how many real players opened the door. Never by how strong the
	Hunter in front of them is.
]]

local Scaling = {}

-- ── the soft cap: x up to the knee, then less and less, never past knee + room ──────────────
function Scaling.soft(x: number, knee: number, room: number): number
	if x <= knee then
		return x
	end
	local over = x - knee
	return knee + over / (1 + over / room)
end
local soft = Scaling.soft

-- what a rank's bare hands are worth (E..S)
Scaling.BASE = { 5.7, 10.3, 18.4, 32.5, 57, 120 }
-- the groups: where each starts to give less, and the most it can still add past that
Scaling.GROUPS = {
	gear = { knee = 1.0, power = 0.75 }, -- (a weapon is never "enough": it bends, it doesn't stop)
	training = { knee = 0.7, room = 0.3 },
	rise = { knee = 1.4, room = 0.6 },
	moment = { knee = 0.4, room = 0.4 },
	target = { knee = 0.5, room = 0.7 },
	health = { knee = 0.5, room = 0.7 },
	own = { knee = 0.35, room = 0.25 }, -- (what only a Leveler has: Hunter/Leveler `own`, and an heir's path)
}
local function group(name: string, x: number): number
	local g = Scaling.GROUPS[name]
	if g.power then
		-- (past the knee it grows as a power of itself: a weapon twice as good is always clearly
		-- better. What goes in is bounded: Scaling.CHANNEL, and a weapon has a last level)
		return if x <= g.knee then math.max(-0.6, x) else g.knee + ((x / g.knee) ^ g.power - 1) / g.power * g.knee
	end
	return if x < 0 then math.max(-0.6, x) else soft(x, g.knee, g.room)
end
Scaling.group = group

-- ── STAT ──
-- WHAT STATS ARE WORTH is measured from the USUAL Hunter of a class and rank: at their stats a
-- number is what the curve below says, and every point more or less MULTIPLIES it (worth, times).
-- So ten points are felt wherever you stand: 7 to 9% of what the stat is for up to 120, 6% to 200,
-- 4% to 600; and somebody who let a stat lie is clearly behind somebody who trained it.
-- (measured on typical Hunters in the live rules: tests/scaling_rig; what is worn and the points
-- of a fair Hunter Level are in these)
Scaling.USUAL = {
	fighter = {
		strength = { 77, 106, 153, 205, 293, 411 },
		agility = { 28, 35, 44, 58, 75, 113 },
		intelligence = { 27, 34, 42, 55, 72, 110 },
		vitality = { 35, 51, 78, 121, 159, 244 },
		willpower = { 27, 34, 42, 55, 72, 110 },
		luck = { 27, 34, 46, 59, 76, 114 },
		charisma = { 27, 34, 42, 55, 72, 110 },
	},
	tanker = {
		strength = { 48, 66, 91, 129, 169, 246 },
		agility = { 34, 41, 49, 58, 75, 113 },
		intelligence = { 27, 34, 42, 55, 72, 110 },
		vitality = { 43, 65, 104, 167, 218, 323 },
		willpower = { 27, 34, 42, 55, 72, 110 },
		luck = { 30, 37, 48, 59, 76, 114 },
		charisma = { 27, 34, 42, 55, 72, 110 },
	},
	assassin = {
		strength = { 48, 66, 91, 129, 162, 239 },
		agility = { 78, 107, 151, 202, 264, 382 },
		intelligence = { 27, 34, 42, 55, 72, 110 },
		vitality = { 28, 36, 50, 83, 110, 177 },
		willpower = { 27, 34, 42, 55, 72, 110 },
		luck = { 30, 37, 48, 59, 76, 114 },
		charisma = { 27, 34, 42, 55, 72, 110 },
	},
	ranger = {
		strength = { 27, 34, 42, 61, 72, 110 },
		agility = { 78, 107, 151, 213, 275, 393 },
		intelligence = { 48, 66, 91, 127, 166, 243 },
		vitality = { 28, 36, 49, 72, 103, 168 },
		willpower = { 27, 34, 42, 55, 72, 110 },
		luck = { 30, 37, 48, 59, 76, 114 },
		charisma = { 27, 34, 42, 55, 72, 110 },
	},
	mage = {
		strength = { 27, 34, 42, 61, 72, 110 },
		agility = { 34, 41, 49, 58, 75, 113 },
		intelligence = { 71, 100, 144, 199, 277, 395 },
		vitality = { 28, 36, 49, 82, 103, 168 },
		willpower = { 48, 66, 91, 123, 162, 239 },
		luck = { 30, 37, 48, 59, 76, 114 },
		charisma = { 27, 34, 42, 55, 72, 110 },
	},
	healer = {
		strength = { 27, 34, 42, 61, 72, 110 },
		agility = { 34, 41, 49, 58, 75, 113 },
		intelligence = { 48, 66, 91, 123, 162, 239 },
		vitality = { 28, 36, 49, 82, 107, 173 },
		willpower = { 71, 100, 144, 199, 261, 379 },
		luck = { 30, 37, 48, 59, 76, 114 },
		charisma = { 27, 34, 42, 55, 72, 110 },
	},
}
local USUAL_ANY = { 27, 34, 42, 55, 72, 110 }
function Scaling.usual(class: string?, rank: number?, stat: string): number
	local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
	local row = class and Scaling.USUAL[class]
	return if row and row[stat] then row[stat][r] else USUAL_ANY[r]
end
function Scaling.worth(stat: number?): number
	local s = math.max(0, tonumber(stat) or 0)
	return math.min(s, 120) * 0.008 + math.clamp(s - 120, 0, 80) * 0.006 + math.clamp(s - 200, 0, 400) * 0.0043 + math.max(0, s - 600) * 0.001
end
-- past somewhat over twice the usual (and under six tenths of it) a point gives less and less
Scaling.SPREAD = { over = 0.4, overRoom = 0.2, under = 0.5, underRoom = 0.45 }
-- x: a sum of (share of the stat x how much more it is worth than the usual one)
function Scaling.times(x: number): number
	local S = Scaling.SPREAD
	return math.exp(if x >= 0 then soft(x, S.over, S.overRoom) else -soft(-x, S.under, S.underRoom))
end
-- how much more (or less) this Hunter's stat is worth than the usual one's
function Scaling.ahead(stat: string, have: number?, rank: number?, class: string?): number
	return Scaling.worth(have) - Scaling.worth(Scaling.usual(class, rank, stat))
end
-- the usual Hunter's own number, before that: quick to 150, slower to 300, slow after
function Scaling.curve(stat: number?): number
	local s = math.max(0, tonumber(stat) or 0)
	local a = math.min(s, 150) * 0.008
	local b = math.clamp(s - 150, 0, 150) * 0.0045
	local c = math.max(0, s - 300) * 0.002
	return a + b + c
end
Scaling.LETTER = { S = 1.0, A = 0.82, B = 0.62, C = 0.42, D = 0.25, E = 0.12 }
Scaling.LETTERS = { "S", "A", "B", "C", "D", "E" }
-- (and how much of a point more each letter passes on)
Scaling.LETTER_MORE = { S = 1.05, A = 0.95, B = 0.6, C = 0.3, D = 0.2, E = 0.1 }
-- letters: { strength = "A", agility = "C" }; stats: { [stat] = number } -> the group, and the sum
-- behind the points' part of it (a move takes a share of that: Attributes.moveStat)
function Scaling.statGroup(letters: any, stats: any, rank: number?, class: string?): (number, number)
	local n, x = 0, 0
	for stat, letter in letters or {} do
		n += (Scaling.LETTER[letter] or 0) * Scaling.curve(Scaling.usual(class, rank, stat))
		x += (Scaling.LETTER_MORE[letter] or 0) * Scaling.ahead(stat, stats and stats[stat], rank, class)
	end
	return (1 + n) * Scaling.times(x) - 1, x
end

-- ── GEAR ──
-- a weapon's power (Hunter/Weapons.power: 2 for a plain E, 14 for a plain S) into the group
Scaling.POWER_UNIT = 15
-- what a weapon's own part grows by: each stat step its Hunter has reached (Attributes.STEPS), and
-- everything it asks being met
Scaling.STEP = 0.2
Scaling.MET = 0.1
Scaling.LEAST_GROWTH = 0.3
-- how much of the weapon's own part is lost for being short of what it asks (0: meets it;
-- 0.25: a quarter short). Never all of it: an old save's weapon still works.
function Scaling.lost(short: number?): number
	local s = math.clamp(tonumber(short) or 0, 0, 1)
	return if s <= 0 then 0 else math.min(0.7, 0.05 + s)
end
-- and how much of a weapon a body of each rank can put to use: an S-rank blade in an E-rank's
-- hands is still held by an E-rank
-- (each a little over what the best weapon of the rank's own grade comes to: with that, everything
-- done to it counts)
Scaling.CHANNEL = { 1.3, 2, 3.4, 5, 7.6, 11.5 }
-- (a weapon above S, Hunter/Weapons.OVER, lets more of itself through, whoever holds it. g.over)
Scaling.CHANNEL_OVER = 2.4
-- g: { rank, power, level (share), enchant (share), steps (stat steps reached), met (it asks for
-- something, and has it), short, scroll (share), worn (share), over (it is above S) }
-- a weapon's own part, before its rank's limit: what a weapon page shows a Hunter growing
function Scaling.weaponOwn(g: any): number
	local more = (g.level or 0) + (g.enchant or 0) + (g.steps or 0) * Scaling.STEP + (if g.met then Scaling.MET else 0)
	local p = (g.power or 0) / Scaling.POWER_UNIT
	-- (what is done to a small weapon counts as if it were not quite so small: a first sword's levels
	-- are felt too)
	return (p + (if p > 0 then math.max(p, Scaling.LEAST_GROWTH) else 0) * more) * (1 - Scaling.lost(g.short))
end
function Scaling.gearGroup(g: any): number
	g = g or {}
	local own = math.min(Scaling.weaponOwn(g), Scaling.CHANNEL[math.clamp(math.floor(g.rank or 6), 1, 6)] * (if g.over then Scaling.CHANNEL_OVER else 1))
	return group("gear", own + (g.scroll or 0) + (g.worn or 0))
end
-- THE NUMBER ON A WEAPON'S PAGE: its power as it is now, stars, shine, level and enchants and all
-- (a plain E sword 20, a plain S 140, the best there can be about 1,050). Any hands: a Hunter's own
-- blow with it is Power.compare's
function Scaling.rating(power: number, level: number?, enchant: number?): number
	return math.floor((power or 0) * 10 * (1 + (level or 0) + (enchant or 0)) + 0.5)
end

-- ── the unit: one share of damage for this Hunter ──
-- h: { rank, stat, gear, training, rise, moment } (stat and gear already grouped; the rest raw
-- sums). Returns the unit and the factors it is made of, for a screen that explains it.
function Scaling.unit(h: any): (number, any)
	local base = Scaling.BASE[math.clamp(math.floor(h.rank or 1), 1, 6)]
	local f = {
		base = base,
		stat = 1 + (h.stat or 0),
		gear = 1 + (h.gear or 0),
		training = 1 + group("training", h.training or 0),
		rise = 1 + group("rise", h.rise or 0),
		moment = 1 + group("moment", h.moment or 0),
		own = 1 + group("own", h.own or 0),
	}
	-- (hands: what their class puts into a blow or into a move, Hunter/ClassWays.HANDS)
	return base * (h.hands or 1) * f.stat * f.gear * f.training * f.rise * f.moment * f.own, f
end

-- ── CRITS ──
Scaling.CRIT = { chanceKnee = 0.3, chanceRoom = 0.1, base = 0.6, knee = 0.3, room = 0.25 }
-- how much sooner blows can follow each other (a share off the wait), whatever Agility and gear say
Scaling.HASTE = { knee = 0.2, room = 0.1 }
function Scaling.haste(share: number): number
	return 1 - soft(share, Scaling.HASTE.knee, Scaling.HASTE.room)
end
function Scaling.critChance(x: number): number
	local C = Scaling.CRIT
	return soft(math.max(0, x), C.chanceKnee, C.chanceRoom)
end
-- extra: what is added to a crit's own +60% (Ruin, a worn piece, an archetype)
function Scaling.critMult(extra: number): number
	local C = Scaling.CRIT
	return 1 + C.base + soft(math.max(0, extra), C.knee, C.room)
end

-- ── TARGET ── sum: the bonuses that are true of the foe, added (0.3 for a backstab...)
function Scaling.target(sum: number): number
	return 1 + group("target", sum)
end

-- ── THE CEILING: one blow, whatever stacks. Up to the knee it is untouched; past it, it bends;
-- it can never reach twice the knee. And no blow of an A-rank or under ever passes RANKED_MOST, whatever
-- they carry, rose to or were lent (the owner: "A ranks even with super strong gear can't deal 100K").
-- An S-rank risen all the way: about 415,000 for a perfect ultimate.
Scaling.CEILING = { 1100, 2600, 6200, 15000, 38000, 130000 }
Scaling.CEILING_UP = { [0] = 1, 1.15, 1.27, 1.45 }
function Scaling.ceiling(rank: number, up: number?): number
	return Scaling.CEILING[math.clamp(math.floor(rank or 1), 1, 6)] * (Scaling.CEILING_UP[math.clamp(math.floor(up or 0), 0, 3)] or 1)
end
-- (and two have more room than that: whoever holds a weapon above S, Hunter/Weapons.OVER, and the Arch Monarch while the
-- six wings are out. An S-rank's alone: RANKED_MOST is everybody else's lid, whatever they hold)
Scaling.ROOM = { over = 2, wings = 3, both = 4.2 }
-- (an ultimate has all of it; a move and a plain blow less, so an ultimate stays the biggest)
Scaling.WEIGHT = { Q = 0.5, E = 0.5, R = 0.65, T = 0.65, G = 1.7, blow = 0.4 } -- (G: with Abilities.ULT)
Scaling.WEIGHT_ULT_A = 1.1 -- (an A-rank's ultimate bends sooner: a typical one is nowhere near it, only the best gear there is)
Scaling.RANKED_MOST = 99000
function Scaling.weightOf(slot: string, rank: number?): number
	return if slot == "G" and rank == 5 then Scaling.WEIGHT_ULT_A else Scaling.WEIGHT[slot] or Scaling.WEIGHT.blow
end
Scaling.WEIGHT_TICK = 0.16 -- (x that, for one hit of a field or a construct that says nothing of its share)
-- the ceiling one hit of a move has. share: how much of the whole move it is (server/HunterLive/Plays).
-- A field or a construct with a play goes by that alone: one great throw has all of the ceiling, 25 bites
-- a 25th each, so all its hits together have it once. (It used to be cut by WEIGHT_TICK as well:
-- "Heaven of Edges" landed 66,000 of 181,000. tests/scaling_check holds every such move to the sum)
function Scaling.hitWeight(ab: any, slot: string, rank: number?, share: number?): number
	local w = Scaling.weightOf(slot, rank)
	local many = ab.kind == "zone" or ab.kind == "construct"
	if many and ab.play then
		return w * math.clamp(share or 1, 0.001, 1)
	end
	return w * (if many then Scaling.WEIGHT_TICK else 1) * math.clamp(share or 1, 0.05, 1)
end
function Scaling.landed(amount: number, rank: number, up: number?, weight: number?): number
	local knee = Scaling.ceiling(rank, up) * (weight or Scaling.WEIGHT.blow)
	local most = soft(amount, knee, knee)
	return if rank <= 5 then math.min(most, Scaling.RANKED_MOST) else most
end
-- ALL OF ONE CAST ON ONE FOE. The shares of a move's hits come to a little over one when everything goes right,
-- and so do their ceilings: with the best gear there is and every die a crit, an A-rank who never rose landed
-- 100,568 with one cast of Thousand Knives. RANKED_MOST is the lid of that sum too; nobody but such a Hunter
-- comes near it. had: what this cast has landed on each foe so far (a table of the cast's own) -> what lands
-- A Healer's cast throws lights as well (Hunter/ClassWays, Overflow: what a heal gives past full Health), and
-- they are the cast's too: Pulse of Light came to 268,000 on one foe with them, 1,000,000 at an S-rank's.
-- light: this is one of those. It takes a part of what is left at most, and what the move's own hits still have
-- to land is not left: they keep their room. share: how much of the whole move this hit of its own is.
-- Above an A-rank who never rose only the lights have a lid (LIGHT_MOST), and they give way to the move's own
-- hits. A Monarch (SSS+, HunterLive/AfterCrown) has none at all: they are meant to be as strong as they are
Scaling.LIGHT_PART = 0.2
Scaling.LIGHT_MOST = { risen = 320000, s = 510000 }
local function castLid(rank: number, up: number): number
	if rank <= 5 and up <= 0 then
		return Scaling.RANKED_MOST
	elseif up >= 3 then
		return math.huge
	end
	return if rank > 5 then Scaling.LIGHT_MOST.s else Scaling.LIGHT_MOST.risen
end
-- what a light may still take of a foe's room under the lid
local function lightRoom(had: { [any]: any }, who: any, lid: number): number
	local due = had.due and had.due[who]
	local still = if due and due[2] > 0 then due[1] / due[2] * math.max(0, 1 - due[2]) else 0
	return (lid - (had[who] or 0) - still) * Scaling.LIGHT_PART
end
function Scaling.whole(had: { [any]: any }, who: any, amount: number, rank: number, up: number?, light: boolean?, share: number?): number
	local lid = castLid(rank, up or 0)
	if lid == math.huge then
		return amount
	end
	local was = had[who] or 0
	had.due, had.lights = had.due or {}, had.lights or {}
	local lent = had.lights[who] or 0
	local got = amount
	if light then
		got = math.min(amount, math.max(1, lightRoom(had, who, lid)))
		had.lights[who] = lent + got
	else
		if lid == Scaling.RANKED_MOST then
			got = math.min(amount, math.max(1, lid - was))
		elseif lent > 0 then
			got = math.max(1, amount - math.clamp(was + amount - lid, 0, lent))
			had.lights[who] = lent - (amount - got)
		end
		local due = had.due[who] or { 0, 0 }
		had.due[who] = { due[1] + amount, due[2] + (share or 1) }
	end
	had[who] = was + got
	return got
end
-- is there anything left for a light to add? (none: it still flies, and says no number)
function Scaling.lightLeft(had: { [any]: any }, who: any, rank: number, up: number?): boolean
	local lid = castLid(rank, up or 0)
	return lid == math.huge or lightRoom(had, who, lid) >= 1
end

-- ── MOVES THAT KEEP WORKING (fields, storms, constructs, whole hosts) ──
-- one hit of such a move (ab: as this Hunter casts it; base: Hunter/Abilities' own). What all of
-- its hits come to is what the move was written for; the upgrades that make it last longer, or
-- call up more of them, add a fifth at the very most (they used to multiply)
Scaling.OVER_TIME = { host = 1.1, most = 1.15, share = 0.6, swing = 0.9 } -- (a construct swings every 0.9 s)
function Scaling.perHit(ab: any, base: any?): number
	local raw = ab.raw or ab.mult or 0
	if raw <= 0 or ab.play or (ab.kind ~= "zone" and ab.kind ~= "construct") or not ab.tick or not ab.duration then
		return raw
	end
	local b = base or ab
	local O = Scaling.OVER_TIME
	local function hits(m: any): number
		local army = math.max(1, tonumber(m.army) or 1)
		return math.max(1, m.duration / (if m.kind == "construct" then O.swing else m.tick)) * (if army > 1 then army * O.share else 1)
	end
	local now, was = hits(ab), hits(b)
	local bRaw = b.raw or b.mult or raw
	-- (a construct is written as 0.9 of its whole for each second it stands)
	local whole = if ab.kind == "zone" then bRaw * was else bRaw * b.duration / 0.9 * O.host
	return whole * math.min(O.most, math.sqrt(math.max(1, now / was))) / now
end

-- ── ARMOUR ──
-- every "x% less damage" a Hunter has (armour, skills, stars, sets) was a factor; stacked, they
-- came to nothing at all getting through. Now each is POINTS: a factor t is -ln(t) points
-- (15% less: 0.16; half: 0.69), points add, and p points let 1 / (1 + p) of a blow through.
Scaling.ARMOUR_FLOOR = 0.24 -- (of a blow, however much is worn)
Scaling.GUARD_FLOOR = 0.12 -- (with a guard up on top)
function Scaling.points(factor: number): number
	return if factor <= 0 then 6 else -math.log(math.clamp(factor, 0.0025, 4))
end
-- points: the sum; more than 0 is less damage taken, below 0 more
function Scaling.through(points: number): number
	if points < 0 then
		return math.min(2, 1 - points)
	end
	return math.max(Scaling.ARMOUR_FLOOR, 1 / (1 + points))
end

-- ── HEALTH ──
Scaling.RANK_HP = { [0] = 100, 160, 260, 420, 700, 1100, 2000 }
Scaling.VIT_HEALTH = 0.25 -- (x the curve of the usual Vitality)
-- A HUNTER'S EDGE ("make the hunter a tiny bit stronger"): every blow and every move of a player's Hunter, and their
-- Health, times this (server/HunterLive/Power). On top of everything, and nothing that lives in a Gate is measured
-- by it: TYPICAL below is who a Gate is made for, without it
Scaling.EDGE = { blow = 1.1, health = 1.08 }
Scaling.VIT_MORE = 1.1 -- (and of a point more: ten are 9% of all of it at E, 4.8% at S)
-- more: the sum of the shares that add to it (stars, Vigor, worn, the class upgrade)
function Scaling.health(rank: number, vitality: number?, more: number?, class: string?): number
	local base = Scaling.RANK_HP[math.clamp(math.floor(rank or 0), 0, 6)] or 100
	local own = 1 + Scaling.VIT_HEALTH * Scaling.curve(Scaling.usual(class, rank, "vitality")) + group("health", more or 0)
	return math.max(1, math.floor(base * math.max(0.4, own) * Scaling.times(Scaling.VIT_MORE * Scaling.ahead("vitality", vitality, rank, class)) + 0.5))
end

-- ══ THE MONSTERS ═══════════════════════════════════════════════════════════════════════════
-- a TYPICAL Hunter of each rank: the one a Gate of that rank is made for. Main stat at half of
-- what the rank allows, a second stat behind it, the build points of a fair Hunter Level, a
-- plain or fine weapon of the rank's grade, the class's first path of skills, some stars.
Scaling.TYPICAL = {
	main = { 80, 112, 140, 185, 250, 345 },
	second = { 48, 64, 76, 98, 135, 195 },
	power = { 2, 3, 5, 9.4, 13.5, 18.9 },
	level = { 0.06, 0.09, 0.12, 0.15, 0.18, 0.21 },
	enchant = { 0, 0, 0.06, 0.06, 0.06, 0.06 },
	steps = { 0, 1, 1, 1, 2, 2 },
	training = { 0.12, 0.22, 0.38, 0.52, 0.66, 0.8 },
	rise = { 0, 0, 0, 0, 0, 0.05 },
}
local AVERAGE_BLOW = 1.3 -- (a chain's four blows, on average)
function Scaling.typicalUnit(rank: number): number
	local T, r = Scaling.TYPICAL, math.clamp(math.floor(rank or 1), 1, 6)
	local unit = Scaling.unit({
		rank = r,
		stat = Scaling.LETTER.A * Scaling.curve(T.main[r]) + Scaling.LETTER.C * Scaling.curve(T.second[r]),
		gear = Scaling.gearGroup({ rank = r, power = T.power[r], level = T.level[r], enchant = T.enchant[r], steps = T.steps[r], met = r >= 2 }),
		training = T.training[r],
		rise = T.rise[r],
	})
	return unit
end
-- one plain blow of a typical Hunter: what monsters' Health is counted in
function Scaling.typicalBlow(rank: number): number
	return Scaling.typicalUnit(rank) * AVERAGE_BLOW
end

-- every rank's typical unit (what a duel, a world boss and an event's score are measured in)
function Scaling.units(): { number }
	local out = {}
	for r = 1, 6 do
		out[r] = Scaling.typicalUnit(r)
	end
	return out
end
-- an NPC Hunter's blow before their class's own factor (server/HunterLive/Allies): a party of
-- three beside you is worth about as much as you are
Scaling.ALLY = 0.2
-- AT A PLAYER'S SIDE (asked along, a guild's own, one you freed) it goes by that player instead: a
-- companion is a clear help and never the main damage, about 20 to 35% of what you do yourself,
-- whatever their rank. `help` evens the ranks out (at some, your own moves are far more of what you do)
-- and `class` the classes; measured by tests/ally_share_check. One over your rank does a tenth more,
-- each rank under it a quarter less; a class upgrade it has of its own counts a tenth too, not double.
Scaling.BESIDE = {
	help = { 2, 1.9, 4.4, 4.4, 4, 3.1 }, over = 1.1, under = 0.75,
	class = { assassin = 0.6, mage = 1.2, ranger = 1.15, tanker = 1.2 },
}
function Scaling.beside(unit: number, rank: number, ally: number, class: string?): number
	local B, d = Scaling.BESIDE, math.floor(ally) - math.floor(rank)
	return unit * Scaling.EDGE.blow * Scaling.ALLY * B.help[math.clamp(math.floor(rank), 1, 6)] * ((B.class :: any)[class or ""] or 1) * (if d > 0 then B.over else B.under ^ -d)
end
function Scaling.allyDamage(): { number }
	local out = {}
	for r = 1, 6 do
		out[r] = Scaling.typicalUnit(r) * Scaling.ALLY
	end
	return out
end

-- every monster's own numbers (Hunter/Monsters), by rank, wherever it stands: a street, an
-- island, a story's Gate. Three typical blows for an ordinary fighter of the rank.
Scaling.SOFT_HP = { 1, 1.05, 1.1, 1.4, 1.9, 2.6 }
Scaling.SOFT_DMG = { 1, 1, 1.05, 1.1, 1.15, 1.25 }
-- a walked raid's, on top (server/HunterLive/Dungeon CURVE_HP, CURVE_DMG): about five
Scaling.RAID_HP = { 1.45, 1.4, 1.65, 1.75, 1.9, 1.9 }
Scaling.RAID_DMG = { 1.1, 1.1, 1.15, 1.3, 1.4, 1.55 }
-- (a raid's halls hold mostly their own rank's monsters, DungeonBuilder.monstersFor: this keeps a hall
-- as long and as hard as when half of it came from the rank below. Not guardians, bosses or a break)
Scaling.HALL = { hp = { 1, 0.85, 0.84, 0.76, 0.76, 0.92 }, dmg = { 1, 0.85, 0.89, 0.84, 0.84, 0.96 } }

-- GATES ABOVE S (Games/BitLeveling/DungeonTypes.PLUS; S+, SS+, SSS+): an S-rank raid's numbers times
-- these. They open only for a Hunter who holds that class upgrade (Hunter/Ladder), whose own hits
-- are that much heavier; the haul grows a little faster than the fight does.
-- set: and written for a Hunter so many times a typical S-rank (Scaling.setFor)
Scaling.PLUS = { { hp = 1.45, dmg = 1.16, haul = 1.5, set = 2.4 }, { hp = 1.9, dmg = 1.3, haul = 2.2, set = 3.1 }, { hp = 2.5, dmg = 1.45, haul = 3.2, set = 3.9 } }
-- WHAT A GATE'S GOAL PAYS at its end (server/HunterLive/DungeonGoals): crystals and a chest by how much it
-- asks on top of the fighting. Half the crystals and the small chest when some of it went wrong.
Scaling.GOAL = {
	crystals = 3, big = 1.3, -- (an effort of `big` and more leaves the big chest, from C-rank up)
	effort = {
		clear = 0.7, lamps = 1, thief = 1.1, pup = 1.2, stones = 1.1, hoard = 1.35, source = 1.2, captives = 1.2, carry = 1.4, sleepers = 1.4,
		seal = 1.3, hunt = 1.2, feud = 1, escort = 1.6, fall = 1.2, follower = 1.4, siege = 1.6, stalker = 1.5,
	},
}

-- ── NOTHING ANSWERS THE HUNTER ──
-- A monster's Health and blows come from its Gate: the rank, the kind of Gate, the difficulty, and how
-- many real players walked in. Never from how strong they are: better stats, gear or a higher level are
-- kept whole. A few fights are written for somebody well over a typical Hunter of the rank (a class
-- trial, a Gate above S): `times` as strong, once, whoever comes. A fight set for them has this much more
-- Health (a pack, an elite, a boss) and heavier blows
Scaling.SET = { from = 1.2, hp = 0.7, elite = 0.77, boss = 0.86, dmg = 0.28, trial = { 2.4, 3.1, 3.9 } }
-- (trial: the Sealed Gates of the class upgrades, by tier. foe: the most of a difficulty's own boss
-- Health one of these takes on top: it is written for somebody strong already)
Scaling.SET.foe = 1.25
function Scaling.setFor(times: number?, kind: string?): (number, number)
	local P = Scaling.SET
	local x = math.max(1, (tonumber(times) or 1) / P.from)
	return x ^ (if kind == "boss" then P.boss elseif kind == "elite" then P.elite else P.hp), x ^ P.dmg
end

-- ── going in together ──
-- the same for everyone: each real player in a room of the Gate after the first, when its door opens,
-- adds this much to everything in it (a boss's Health has its own row, BOSS.party). Counted once: who
-- falls, leaves or comes in after that changes nothing. (Dungeon.raidScale)
Scaling.PARTY = { peer = 0.4, peerDmg = 0.12, most = 5 }
function Scaling.party(peers: number): (number, number)
	local P = Scaling.PARTY
	local n = math.clamp(peers, 0, P.most)
	return 1 + P.peer * n, 1 + P.peerDmg * n
end

-- A HEAVY BLOW, by how long it holds the Hunter (Hunter/WeaponFeel.heavy at no haste: recover, in
-- seconds). Woven between light ones it is worth about 15% more damage a second whatever the
-- weapon: a pair of blades' cross is quick and small, a great maul's slam slow and enormous.
Scaling.HEAVY = { perSecond = 3.3, least = 1.7, most = 4.6 }
function Scaling.heavyBlow(recover: number): number
	local H = Scaling.HEAVY
	return math.clamp(H.perSecond * recover, H.least, H.most)
end

-- BOSSES OUT IN THE WORLD (a world boss, an island's lord, the swarm's queen, an invasion's
-- generals and the voice behind them, the Hunt's quarry): a crowd's fight, never one Hunter's.
-- Health is a time: `few` seconds for five typical Hunters of its rank, `many` for ten or more, by
-- who is really fighting it (server/HunterLive/WorkKit.fit counts again as they come and go). It is
-- never set for fewer than `floor`, so alone it outlasts anyone. rate: how many units (Scaling.unit)
-- a typical Hunter puts into a boss a second over a whole fight, dodging and all; dmg: its blows, over
-- what its event gives it.
Scaling.OPEN = { rate = { 3.35, 3.85, 4.75, 5.4, 6.65, 6.95 }, dmg = 1.4, few = 390, many = 240, from = 5, to = 10, floor = 4 }
function Scaling.openTime(n: number): number
	local O = Scaling.OPEN
	return O.few + (O.many - O.few) * math.clamp((n - O.from) / (O.to - O.from), 0, 1)
end
-- n: Hunters fighting, each one's share of a typical Hunter of the rank; part: how much of a whole
-- fight it is meant to be; floor: another least number
function Scaling.openBoss(rank: number, n: number, part: number?, floor: number?): number
	local O = Scaling.OPEN
	local r = math.clamp(math.floor(rank), 1, 6)
	return Scaling.typicalUnit(r) * O.rate[r] * math.max(floor or O.floor, n) * Scaling.openTime(n) * (part or 1)
end

-- AN ISLAND'S ARC, one every six hours or so: for a full crew of S-ranks with real builds, and most crews
-- lose it. Written for a prepared crew (forged S weapons, a class upgrade: about three times a typical
-- S-rank), and the same whoever sails: typical ones almost never take it. On top of OPEN: hp and dmg times the lord's; floor: its Health is never set for fewer;
-- (all of that for a full crew: Scaling.islandCrew has it for fewer);
-- pack and elite: Health of what holds the island over an ordinary one of the rank, bite: its blows;
-- warden: what gets through to a pack while its warden stands; dance: a mark's share of full Health,
-- and once it is wild; gather: a blow split between everyone standing in it; frenzy: what a failed
-- split leaves the lord in for a while, never any Health back (time; its blows and marks; how soon the
-- next dance comes); toll: what each task lost adds to it (Health, blows); returns: falls
-- a Hunter comes back from. tests/island_hard_check plays it out.
Scaling.ISLAND = {
	rank = 6, floor = 8, hp = 3.8, dmg = 1.56,
	pack = 11.5, elite = 1.2, bite = 4.55, warden = 0.4,
	dance = { 0.5, 0.6 }, gather = 2, split = 0.6, frenzy = { time = 14, dmg = 1.3, pace = 0.7 }, toll = { 0.06, 0.05 }, returns = 1,
}
-- who is really there: ISLAND is a full crew's (`floor` of them or more), `alone` is one Hunter's, and between the two it
-- goes slowly at first (cubed: evenly, four and seven Hunters had it harder than two or twelve). (It was eight Hunters' island whoever came: alone, everything had eleven times its Health and a blow on the
-- lord counted for a quarter, so that even an SSS+ did nothing to them.) n: how many Hunters there are
Scaling.ISLAND.alone = { pack = 2.2, bite = 1.7, warden = 0.75, hp = 1.6, dmg = 1.15, gather = 0.9, split = 0.85, mark = 0.6 }
Scaling.ISLAND.mark = 1 -- (times `dance`, what its great blows take)
function Scaling.islandCrew(n: number): any
	local I = Scaling.ISLAND
	local k = math.clamp((n - 1) / (I.floor - 1), 0, 1) ^ 3
	local out: any = { n = math.clamp(n, 1, I.floor) }
	for what, one in I.alone do
		out[what] = one + (I[what] - one) * k
	end
	return out
end
-- how much of a blow lands on a lord that was set for `met` Hunters, with n there now (more came: it is as if it had been
-- set for them; fewer: it stays what it was)
function Scaling.islandTake(n: number, met: number?): number
	return Scaling.islandCrew(met or n).hp / Scaling.islandCrew(math.max(n, met or n)).hp
end

-- KETTLEHORN ON A QUIET DAY (server/HunterLive/IslandWild; tests/island_wild_check, tests/bellows_check). wild: what walks
-- there, over an ordinary monster of its place's rank (Health, blows), by rank: the beach is for anybody, the rim
-- isn't. bellows: Old Bellows woken by whoever beat the drum. floor: his Health is set for at least so many typical
-- S-ranks; hp: times that (Scaling.OPEN's time); adds: his sparks
Scaling.KETTLE = { hp = { 1.1, 1.3, 1.6, 2, 2.6, 3.6 }, bite = { 0.9, 1, 1.15, 1.3, 1.5, 1.9 } }
-- each: what every Hunter after the first adds to it (four of them are quicker than one). blow: how much of a blow of
-- his there is for one Hunter on his stones, for two, three, four and more; drive: how much more than elsewhere
-- one part of his breath can cost him (with less Health he was driven off before a melee Hunter had got to him) (the owner: "base them on the amount of players")
Scaling.BELLOWS = { floor = 1, hp = 1.5, each = 0.7, blow = { 0.75, 0.85, 0.93, 1 }, drive = 1.35, adds = { hp = 1.6, bite = 1.3 }, pay = { first = { xp = 0.9, money = 7, glass = 4, stars = 3 }, again = { xp = 0.3, money = 2.2, glass = 1, stars = 2 } } }

function Scaling.bellowsBlow(n: number): number
	local list = Scaling.BELLOWS.blow
	return list[math.clamp(math.floor(n), 1, #list)]
end

-- THE RED GATE'S FOREST (server/HunterLive/RedForest; tests/red_hard_check plays it out). The Gate is
-- already a rank worse inside than it read (HunterLive/Hunts); one that read as what it is, an S-rank,
-- has `above` on top. hp and dmg: a monster of the forest, over a raid's of that rank (you meet them a
-- few at a time, all the time, with no doors between). minutes: how long there is to live through. A
-- boss: x what a boss of the Gate's rank has. angry: the one left, once the other is down.
Scaling.RED_FOREST = {
	above = { hp = 2.6, dmg = 2.77, boss = 2.83 },
	crowd = { hp = 0.7, dmg = 0.08, head = 2.15 }, -- (for each Hunter after the first: Health, blows, and how many more come in a hunt)
	hp = { 1.5, 1.5, 1.37, 1.37, 1.38, 1.38 }, dmg = { 1.43, 1.43, 1.92, 1.7, 2.73, 3.54 },
	minutes = { 12, 12.5, 13, 13.5, 14, 15 },
	boss = { hp = { 0.19, 0.199, 0.257, 0.319, 0.395, 0.58 }, dmg = 1.15, mark = 1.35 }, angry = { dmg = 1.25, speed = 1.18, pace = 0.75 },
	soft = 0.64, -- (how much of a difficulty's own Health and blows counts in here, as a power: the forest is hard enough on Medium)
	pay = 0.45, -- (holding out: this much of what both bosses pay)
	cold = { empty = 150, fill = 8, hurt = 0.012, least = 0.2 }, -- (seconds from warm to frozen; to warm up again; Health a second then, and never under this much)
	-- what a difficulty gives a crew to work with, with one life and no way out (Extreme gives nothing). warn:
	-- seconds between the woods going quiet and a hunt setting out. gap: how much longer between hunts. mend: Health a
	-- second by a burning fire, once nothing has hit you for four. spark: Health back to everyone round a dead
	-- campfire the first time it is lit. head: how many more come in a hunt for two, three and four Hunters. boss: x
	-- the bosses' Health. gap and even can be one number or six, by what the Gate read (E to S): even is x an elf's own
	-- blow, so that no rank stands out, and a harder difficulty never gets the softer blow (tests/red_hard_check).
	ease = {
		easy = {
			warn = 14, mend = 0.02, spark = 0.25, head = { 4.2, 6.9, 9.4 },
			gap = { 1.2, 1.2, 1.35, 1.17, 1.2, 1.18 }, even = { 0.95, 1.2, 1, 1.31, 1.1, 1.07 },
		},
		normal = {
			warn = 12, mend = 0.02, spark = 0.25, boss = 1.15, head = { 4.9, 7.4, 10.1 },
			gap = { 1.32, 1.28, 1.31, 1.16, 1.275, 1.26 }, even = { 1, 1.15, 1, 1.27, 1.1, 1.07 },
		},
		crisis = {
			warn = 9, mend = 0.015, spark = 0.2, boss = 1.1, head = { 4.7, 7.2, 9.7 },
			gap = { 1.11, 1.08, 1.04, 1.09, 1.28, 1.265 }, even = { 1.17, 1.15, 1.11, 1.19, 1.1, 1.13 },
		},
	},
}
-- (how much longer it is between two hunts: a number, or one for each rank read, E to S)
function Scaling.redGap(ease: any, read: number): number
	local g = ease.gap
	return if type(g) == "table" then g[read] or 1 else g or 1
end
-- (how many more come in a hunt for a crew: so many for each Hunter after the first, or a list for two, three, four)
function Scaling.redMore(head: any, crew: number): number
	if crew <= 1 then
		return 0
	elseif type(head) ~= "table" then
		return head * (crew - 1)
	end
	local n = #head
	return if crew - 1 <= n then head[crew - 1] else head[n] + (crew - 1 - n) * (head[n] - (head[n - 1] or 0))
end

-- a boss, a mid-boss and an elite, over a monster of their kind in the same Gate
Scaling.BOSS = {
	hp = { 66, 55, 59, 89, 116, 83 }, -- (a boss's kind is a leader or a brute: already 1.4 to 1.8 of a fighter)
	story = 0.9, -- (a story Gate's boss: this much of it)
	practice = 0.4, -- (the Association's sparring construct: a drill, not a siege)
	practiceDmg = 0.55,
	kind = { 1.5, 1.7 }, -- (whatever body it wears, a boss counts as this much of a fighter of the Gate's own rank)
	party = 0.5, -- (its Health for each real player after the first; a mid-boss's too)
	dmg = { 1.24, 1.28, 1.19, 1.08, 1.01, 1.16 }, -- (on top of its kind's, which hits harder already)
	phases = 1.6, -- (its last phase hits this much harder than its first)
	enrage = { 250, 260, 280, 300, 310, 320 }, -- (seconds: a fair fight ends before it)
	mid = 11, midDmg = 1.35,
	elite = 3.55, eliteDmg = 1.35,
	eliteBy = { 1, 1, 0.9, 1, 1, 1 }, -- (by the Gate's rank: a C-rank Hunter's blow is the one that took too long at it)
}
function Scaling.elite(gateRank: number?): number
	return Scaling.BOSS.elite * Scaling.BOSS.eliteBy[math.clamp(math.floor(gateRank or 1), 1, 6)]
end
-- its Health for so many Hunters, over what one of them faces
function Scaling.bossParty(players: number): number
	return 1 + Scaling.BOSS.party * math.max(0, math.floor(players) - 1)
end
-- THE FIRST GATES: a new Hunter's first seven (on the account's record), E and D only, are gentler,
-- and less so each time: Health and blows of everything inside, by how many were cleared before
Scaling.FIRST = { hp = { 0.34, 0.38, 0.41, 0.52, 0.66, 0.78, 0.9 }, dmg = { 0.47, 0.51, 0.54, 0.64, 0.76, 0.84, 0.92 }, upto = 2 }
function Scaling.first(cleared: number?, gateRank: number): (number, number)
	local F = Scaling.FIRST
	local i = math.floor(tonumber(cleared) or 0) + 1
	if gateRank > F.upto or i > #F.hp then
		return 1, 1
	end
	return F.hp[i], F.dmg[i]
end
-- the most of a Hunter's full Health one monster's blow may take, by the Gate's rank: a mistake
-- hurts more the higher the Gate, and nobody at full Health falls to one blow
Scaling.ONE_BLOW = { 0.28, 0.34, 0.4, 0.46, 0.52, 0.58 }
-- WHAT A BOSS DOES TO YOU, of what its own numbers say (the owner: "the bosses are also a little too strong"):
-- every blow, mark and string of every boss, and the most one of them takes, in the one place they all
-- pass (server/HunterLive: strikePlayer). top: the ones at the end of the game (the Measure's, THE SYSTEM,
-- an invasion's Monarch), which give up less
Scaling.BOSS_BITE = { any = 0.87, top = 0.93 }
function Scaling.bossBite(m: any?): number
	if not m or m.player or m.rival or not (m.boss or m.mid or m.worldBoss or m.raidBoss) then
		return 1
	end
	return (if m.top or m.monarch then Scaling.BOSS_BITE.top else Scaling.BOSS_BITE.any) * (tonumber(m.crewBite) or 1)
end
-- (ease: the Gate's difficulty, below: it may hold one blow to less)
function Scaling.oneBlow(gateRank: number?, ease: any?): number
	return math.min(Scaling.ONE_BLOW[math.clamp(math.floor(gateRank or 1), 1, 6)], ease and ease.bite or 1)
end

-- A GATE'S BOSS ON EASY, MEDIUM AND HARD (the owner, after playing: "the boss overall is very strong").
-- The numbers above are Extreme's own; everybody else's boss is this much of it. Set for a normal
-- player, alone, in middling gear, who lands 60% of what they swing and gets out of half of what is
-- marked: at their own rank 30 to 50 seconds on Easy, 40 to 70 on Medium, 55 to 90 on Hard, and still
-- standing 95, 85 and 70 times in a hundred (tests/scaling_check normal). (It was half as long again, and a
-- Hunter behind in gear stood at one for four minutes: "bosses take SUPER long". See TIRE too)
--   hp, dmg   of Extreme's base, by the Gate's rank; mid: the same for a mid-boss
--   pace      how long it waits between its marks, times this; warn: how long a mark gives you
--   open      seconds it stands still and open after a big one (Extreme's: 2, and it keeps swinging)
--   phases    at most so many, by rank; adds: so much of the pack each new one calls
--   rage      how much harder it hits once it is enraged
--   bite      the most of a full bar one blow takes
-- One thing at a time, too: while a mark is falling its own arm stays down.
Scaling.EASE = {
	easy = {
		hp = { 0.22, 0.33, 0.28, 0.245, 0.245, 0.33 }, dmg = { 1, 1, 1, 1, 1, 1 }, mid = 0.5, pace = 1.2, warn = 1.2, open = 3.5,
		phases = { 2, 2, 2, 2, 2, 3 }, adds = 0.6, rage = 1.2, bite = 0.35,
	},
	normal = {
		hp = { 0.28, 0.37, 0.3, 0.285, 0.29, 0.38 }, dmg = { 1.1, 1.05, 1, 1.1, 1.1, 1.1 }, mid = 0.5, pace = 1, warn = 1.1, open = 3,
		phases = { 2, 3, 3, 3, 3, 4 }, adds = 0.8, rage = 1.3, bite = 0.45,
	},
	crisis = {
		hp = { 0.27, 0.35, 0.29, 0.265, 0.26, 0.34 }, dmg = { 1.15, 0.84, 0.81, 1.02, 0.98, 0.98 }, mid = 0.6, pace = 0.8, warn = 1.05, open = 3,
		phases = { 3, 3, 4, 4, 4, 4 }, adds = 0.8, rage = 1.3, bite = 0.6,
	},
}
-- A CHANGE OF PHASE is a moment, not a number (Easy, Medium and Hard, a Gate's own boss): no blow, however
-- hard, takes it past the next one. While its scene runs, and `after` seconds more, nothing reaches it at
-- all, and it shows (a light round its body, its bar dimmed); then it stands open for `open` seconds: who
-- waited is paid for it.
Scaling.PHASE = { after = 0.6, open = 3 }
-- IT TIRES: a long fight ends. From `from` seconds after its first hurt everything done to a Gate's own boss
-- counts for more, up to `most` times as much `over` seconds later. The clock alone decides, for everybody the same:
-- never how strong who stands there is. A quick kill never sees it; who is behind in gear, or misses a lot, is no
-- longer at it for four minutes. Its bar says so. (Extreme's tires late, and less.) Not a mid-boss's, not a RAID
-- BOSS's, nor one that runs its own fight
Scaling.TIRE = {
	easy = { from = 25, over = 40, most = 2.5 }, normal = { from = 35, over = 45, most = 2.8 },
	crisis = { from = 45, over = 50, most = 2.8 }, extreme = { from = 90, over = 90, most = 2.5 },
}
for id, ease in Scaling.EASE do
	ease.tire = Scaling.TIRE[id]
end
function Scaling.tired(tire: any?, secs: number): number
	return if tire then 1 + (tire.most - 1) * math.clamp((secs - tire.from) / tire.over, 0, 1) else 1
end
-- (a raid boss, an island's lord, a boss out in the world: a crowd's, so only this much of it. As it
-- was where somebody on Extreme is fighting it)
Scaling.EASE_CROWD = 0.75
-- (nobody goes from full Health to nothing in less than this, whatever lands. Not on Extreme)
Scaling.FULL_FOR = 4

-- TOGETHER YOU HIT HARDER: each Hunter in a Gate, for every other real player in it. (What the monsters
-- get for it is PARTY's)
Scaling.TOGETHER = { each = 0.1, most = 0.3 }
function Scaling.together(others: number): number
	return 1 + math.min(Scaling.TOGETHER.most, Scaling.TOGETHER.each * math.max(0, others))
end

-- ── the sense of it (tests/scaling_check; an empty list is sound) ──
function Scaling.problems(): { string }
	local out = {}
	local last = 0
	for r = 1, 6 do
		local u = Scaling.typicalUnit(r)
		if u <= last * 1.5 then
			table.insert(out, "a rank should be worth at least half again the one below: " .. r)
		end
		last = u
	end
	for name, g in Scaling.GROUPS do
		if g.knee <= 0 or (g.room or g.power or 0) <= 0 or (g.power or 0) >= 1 then
			table.insert(out, "group " .. name .. " needs a knee, and room or a power under 1")
		end
	end
	for r = 2, 6 do
		if Scaling.CEILING[r] <= Scaling.CEILING[r - 1] or Scaling.ONE_BLOW[r] < Scaling.ONE_BLOW[r - 1] then
			table.insert(out, "each rank's ceiling is over the last: " .. r)
		end
	end
	if Scaling.landed(1e12, 5, 3, Scaling.WEIGHT.G) >= 100000 or Scaling.landed(1e12, 5, 0, Scaling.weightOf("G", 5)) > 84000 then
		table.insert(out, "an A-rank blow can pass 100,000")
	end
	return out
end

return Scaling
