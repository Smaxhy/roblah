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
	Hunter of that rank (Scaling.TYPICAL). PRESSURE makes them answer a party that is stronger
	than typical: they grow by a root of its lead, never by all of it.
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
	training = { knee = 0.6, room = 0.7 },
	rise = { knee = 1.4, room = 0.6 },
	moment = { knee = 0.4, room = 0.4 },
	target = { knee = 0.5, room = 0.7 },
	health = { knee = 0.5, room = 0.7 },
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
-- a stat's worth before its letter: quick to 150, slower to 300, slow after
function Scaling.curve(stat: number?): number
	local s = math.max(0, tonumber(stat) or 0)
	local a = math.min(s, 150) * 0.008
	local b = math.clamp(s - 150, 0, 150) * 0.0045
	local c = math.max(0, s - 300) * 0.002
	return a + b + c
end
Scaling.LETTER = { S = 1.0, A = 0.82, B = 0.62, C = 0.42, D = 0.25, E = 0.12 }
Scaling.LETTERS = { "S", "A", "B", "C", "D", "E" }
-- letters: { strength = "A", agility = "C" }; stats: { [stat] = number }
function Scaling.statGroup(letters: any, stats: any): number
	local n = 0
	for stat, letter in letters or {} do
		n += (Scaling.LETTER[letter] or 0) * Scaling.curve(stats and stats[stat])
	end
	return n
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
	return if s <= 0 then 0 else math.min(0.7, 0.1 + 1.2 * s)
end
-- and how much of a weapon a body of each rank can put to use: an S-rank blade in an E-rank's
-- hands is still held by an E-rank
-- (each a little over what the best weapon of the rank's own grade comes to: with that, everything
-- done to it counts)
Scaling.CHANNEL = { 1.3, 2, 3.4, 5, 7.6, 11.5 }
-- g: { rank, power, level (share), enchant (share), steps (stat steps reached), met (it asks for
-- something, and has it), short, scroll (share), worn (share) }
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
	local own = math.min(Scaling.weaponOwn(g), Scaling.CHANNEL[math.clamp(math.floor(g.rank or 6), 1, 6)])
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
	}
	-- (hands: what their class puts into a blow or into a move, Hunter/ClassWays.HANDS)
	return base * (h.hands or 1) * f.stat * f.gear * f.training * f.rise * f.moment, f
end

-- ── CRITS ──
Scaling.CRIT = { chanceKnee = 0.35, chanceRoom = 0.3, base = 0.6, knee = 0.4, room = 0.7 }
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
-- (an ultimate has all of it; a move and a plain blow less, so an ultimate stays the biggest)
Scaling.WEIGHT = { Q = 0.5, E = 0.5, R = 0.65, T = 0.65, G = 1.7, blow = 0.4 } -- (G: with Abilities.ULT)
Scaling.WEIGHT_ULT_A = 1.1 -- (an A-rank's ultimate bends sooner: a typical one is nowhere near it, only the best gear there is)
Scaling.RANKED_MOST = 99000
function Scaling.weightOf(slot: string, rank: number?): number
	return if slot == "G" and rank == 5 then Scaling.WEIGHT_ULT_A else Scaling.WEIGHT[slot] or Scaling.WEIGHT.blow
end
Scaling.WEIGHT_TICK = 0.16 -- (x that, for one hit of a field or a construct)
function Scaling.landed(amount: number, rank: number, up: number?, weight: number?): number
	local knee = Scaling.ceiling(rank, up) * (weight or Scaling.WEIGHT.blow)
	local most = soft(amount, knee, knee)
	return if rank <= 5 then math.min(most, Scaling.RANKED_MOST) else most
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
Scaling.VIT_HEALTH = 0.25 -- (x the stat's curve: Vitality 150 is +30%, 500 is +57%)
-- more: the sum of the shares that add to it (stars, Vigor, worn, the class upgrade)
function Scaling.health(rank: number, vitality: number?, more: number?): number
	local base = Scaling.RANK_HP[math.clamp(math.floor(rank or 0), 0, 6)] or 100
	return math.max(1, math.floor(base * math.max(0.4, 1 + Scaling.VIT_HEALTH * Scaling.curve(vitality) + group("health", more or 0)) + 0.5))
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
Scaling.RAID_HP = { 1.45, 1.4, 1.5, 1.6, 1.75, 1.75 }
Scaling.RAID_DMG = { 1.1, 1.1, 1.1, 1.25, 1.35, 1.5 }

-- GATES ABOVE S (Games/BitLeveling/DungeonTypes.PLUS; S+, SS+, SSS+): an S-rank raid's numbers times
-- these. They open only for a Hunter who holds that class upgrade (Hunter/Ladder), whose own hits
-- are that much heavier; the haul grows a little faster than the fight does.
Scaling.PLUS = { { hp = 1.45, dmg = 1.16, haul = 1.5 }, { hp = 1.9, dmg = 1.3, haul = 2.2 }, { hp = 2.5, dmg = 1.45, haul = 3.2 } }
-- WHAT A GATE'S GOAL PAYS at its end (server/HunterLive/DungeonGoals): crystals and a chest by how much it
-- asks on top of the fighting. Half the crystals and the small chest when some of it went wrong.
Scaling.GOAL = {
	crystals = 3, big = 1.3, -- (an effort of `big` and more leaves the big chest, from C-rank up)
	effort = {
		clear = 0.7, lamps = 1, thief = 1.1, pup = 1.2, stones = 1.1, hoard = 1.35, source = 1.2, captives = 1.2, carry = 1.4, sleepers = 1.4,
		seal = 1.3, hunt = 1.2, feud = 1, escort = 1.6, fall = 1.2, follower = 1.4, siege = 1.6, stalker = 1.5,
	},
}

-- ── PRESSURE: monsters answer a strong party ──
-- lead: the party's unit over a typical one's (the median Hunter's). A fifth stronger than
-- typical is normal and changes nothing; past that their Health follows a root of the lead, and
-- their blows a smaller one. A pack answers least, so a great weapon is seen in how it falls; an
-- elite more; a boss nearly all of it, so the big fights stay long. A weaker party gets no help, and
-- a lead past MOST counts no further (a Hunter far over a Gate's rank walks through it, as they
-- should).
Scaling.PRESSURE = { from = 1.2, hp = 0.7, elite = 0.77, boss = 0.86, dmg = 0.28, most = 14 }
-- kind: nil (a pack) | "elite" (a mid-boss too) | "boss"
function Scaling.pressure(lead: number, kind: string?): (number, number)
	local P = Scaling.PRESSURE
	local x = math.clamp((tonumber(lead) or 1) / P.from, 1, P.most)
	return x ^ (if kind == "boss" then P.boss elseif kind == "elite" then P.elite else P.hp), x ^ P.dmg
end
-- one of the pack raised to an elite or a boss (it came in answering as the pack does): how much more
function Scaling.promote(lead: number?, kind: string): number
	if not lead then
		return 1
	end
	return (Scaling.pressure(lead, kind)) / (Scaling.pressure(lead))
end

-- ── going in alone, or together ──
-- alone from C up a Gate is a little harder; each rank it stands over you, more; every extra
-- Hunter inside adds Health. (Dungeon.raidScale)
Scaling.PARTY = { soloFrom = 3, soloHp = 1.1, soloDmg = 1.05, gapHp = 0.05, gapDmg = 0.04, peer = 0.4, peerDmg = 0.12, most = 5 }
function Scaling.party(rank: number, gap: number, peers: number, solo: boolean?): (number, number)
	local P = Scaling.PARTY
	local g = math.clamp(gap, 0, 3)
	local n = math.clamp(peers, 0, P.most)
	local alone = solo and rank >= P.soloFrom
	return (if alone then P.soloHp else 1) * (1 + P.gapHp * g) * (1 + P.peer * n), (if alone then P.soloDmg else 1) * (1 + P.gapDmg * g) * (1 + P.peerDmg * n)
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
Scaling.OPEN = { rate = { 3.35, 3.5, 4.75, 5, 6.6, 6.8 }, dmg = 1.4, few = 390, many = 240, from = 5, to = 10, floor = 4 }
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
-- lose it. On top of OPEN: hp and dmg times the lord's; floor: its Health is never set for fewer;
-- take: how much of a blow lands on it with n Hunters near (fewer than `floor` barely scratch it);
-- pack and elite: Health of what holds the island over an ordinary one of the rank, bite: its blows;
-- warden: what gets through to a pack while its warden stands; dance: a mark's share of full Health,
-- and once it is wild; gather: a blow split between everyone standing in it; frenzy: what a failed
-- split leaves the lord in for a while, never any Health back (time; its blows and marks; how soon the
-- next dance comes); toll: what each task lost adds to it (Health, blows); returns: falls
-- a Hunter comes back from. tests/island_hard_check plays it out.
Scaling.ISLAND = {
	rank = 6, floor = 8, hp = 1.09, dmg = 1.2,
	pack = 6, elite = 1.2, bite = 3.5, warden = 0.4,
	dance = { 0.42, 0.52 }, gather = 2, split = 0.6, frenzy = { time = 14, dmg = 1.3, pace = 0.7 }, toll = { 0.06, 0.05 }, returns = 1,
}
function Scaling.islandTake(n: number): number
	local I = Scaling.ISLAND
	return math.min(1, 0.2 + 0.8 * (math.max(0, n) / I.floor) ^ 1.5)
end

-- THE RED GATE'S FOREST (server/HunterLive/RedForest; tests/red_hard_check plays it out). The Gate is
-- already a rank worse inside than it read (HunterLive/Hunts); one that read as what it is, an S-rank,
-- has `above` on top. hp and dmg: a monster of the forest, over a raid's of that rank (you meet them a
-- few at a time, all the time, with no doors between). minutes: how long there is to live through. A
-- boss: x what a boss of the Gate's rank has. angry: the one left, once the other is down.
Scaling.RED_FOREST = {
	above = { hp = 2.6, dmg = 2.77, boss = 2.83 },
	crowd = { hp = 0.7, dmg = 0.08, head = 2 }, -- (for each Hunter after the first: Health, blows, and how many more come in a hunt)
	hp = { 1.5, 1.5, 1.5, 1.5, 1.5, 1.5 }, dmg = { 1.43, 1.43, 2.01, 1.77, 2.83, 3.66 },
	minutes = { 12, 12.5, 13, 13.5, 14, 15 },
	boss = { hp = { 0.19, 0.199, 0.257, 0.319, 0.395, 0.58 }, dmg = 1.15, mark = 1.35 }, angry = { dmg = 1.25, speed = 1.18, pace = 0.75 },
	soft = 0.64, -- (how much of a difficulty's own Health and blows counts in here, as a power: the forest is hard enough on Medium)
	pay = 0.45, -- (holding out: this much of what both bosses pay)
	cold = { empty = 150, fill = 8, hurt = 0.012, least = 0.2 }, -- (seconds from warm to frozen; to warm up again; Health a second then, and never under this much)
}

-- UNDERDOGS: a Gate one rank over everyone in it, gone into together. Alone it is a struggle to be
-- learned; two or three who watch each other's backs win more often than not. Health and blows of everything
-- inside, by the Gate's rank (D to S): for a Hunter with only NPC allies, for two, for three. More
-- than three get half of three's. Two ranks over is nobody's fair fight: no help.
Scaling.UNDERDOG = {
	allies = { hp = { 1, 0.83, 0.6, 0.61, 0.56, 0.55 }, dmg = { 1, 0.79, 0.8, 0.78, 0.74, 0.69 } },
	two = { hp = { 1, 1.08, 0.86, 0.76, 0.86, 0.82 }, dmg = { 1, 0.8, 0.77, 0.74, 0.69, 0.69 } },
	three = { hp = { 1, 1, 0.86, 0.82, 0.78, 0.75 }, dmg = { 1, 0.95, 0.96, 0.82, 0.92, 0.94 } },
}
function Scaling.underdog(rank: number, gap: number, hunters: number, npcs: number): (number, number)
	if gap ~= 1 or hunters + npcs < 2 then
		return 1, 1
	end
	local U = Scaling.UNDERDOG
	local row = if hunters <= 1 then U.allies elseif hunters == 2 then U.two else U.three
	local hp, dmg = row.hp[rank] or 1, row.dmg[rank] or 1
	if hunters > 3 then
		return (1 + hp) / 2, (1 + dmg) / 2
	end
	return hp, dmg
end

-- a boss, a mid-boss and an elite, over a monster of their kind in the same Gate
Scaling.BOSS = {
	hp = { 66, 55, 65, 97, 112, 90 }, -- (a boss's kind is a leader or a brute: already 1.4 to 1.8 of a fighter)
	story = 0.9, -- (a story Gate's boss: this much of it)
	practice = 0.4, -- (the Association's sparring construct: a drill, not a siege)
	practiceDmg = 0.55,
	kind = { 1.5, 1.7 }, -- (whatever body it wears, a boss counts as this much of a fighter of the Gate's own rank)
	party = { 1, 1.55, 2.05, 2.5, 2.95, 3.4 }, -- (its Health for one Hunter, two, three...)
	dmg = { 1.24, 1.28, 1.24, 1.12, 1.05, 1.2 }, -- (on top of its kind's, which hits harder already)
	phases = 1.6, -- (its last phase hits this much harder than its first)
	enrage = { 250, 260, 280, 300, 310, 320 }, -- (seconds: a fair fight ends before it)
	mid = 11, midDmg = 1.35,
	elite = 3.5, eliteDmg = 1.35,
}
-- its Health for so many Hunters, over what one of them faces
function Scaling.bossParty(players: number): number
	local list = Scaling.BOSS.party
	local n = math.max(1, math.floor(players))
	return list[n] or list[#list] + 0.4 * (n - #list)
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
-- (ease: the Gate's difficulty, below: it may hold one blow to less)
function Scaling.oneBlow(gateRank: number?, ease: any?): number
	return math.min(Scaling.ONE_BLOW[math.clamp(math.floor(gateRank or 1), 1, 6)], ease and ease.bite or 1)
end

-- A GATE'S BOSS ON EASY, MEDIUM AND HARD (the owner, after playing: "the boss overall is very strong").
-- The numbers above are Extreme's own; everybody else's boss is this much of it. Set for a normal
-- player, alone, in middling gear, who lands 60% of what they swing and gets out of half of what is
-- marked: at their own rank 45 to 75 seconds on Easy, 60 to 100 on Medium, 80 to 130 on Hard, and still
-- standing 95, 85 and 70 times in a hundred (tests/scaling_check normal).
--   hp, dmg   of Extreme's base, by the Gate's rank; mid: the same for a mid-boss
--   pace      how long it waits between its marks, times this; warn: how long a mark gives you
--   open      seconds it stands still and open after a big one (Extreme's: 2, and it keeps swinging)
--   phases    at most so many, by rank; adds: so much of the pack each new one calls
--   rage      how much harder it hits once it is enraged
--   bite      the most of a full bar one blow takes
-- One thing at a time, too: while a mark is falling its own arm stays down.
Scaling.EASE = {
	easy = {
		hp = { 0.4, 0.4, 0.4, 0.35, 0.35, 0.35 }, dmg = { 0.8, 0.8, 0.8, 0.8, 0.8, 0.8 }, mid = 0.6, pace = 1.4, warn = 1.25, open = 4,
		phases = { 2, 2, 2, 2, 3, 3 }, adds = 0.4, rage = 1.1, bite = 0.35,
	},
	normal = {
		hp = { 0.4, 0.4, 0.4, 0.35, 0.35, 0.35 }, dmg = { 0.8, 0.8, 0.8, 0.8, 0.8, 0.8 }, mid = 0.6, pace = 1.25, warn = 1.15, open = 3.5,
		phases = { 2, 2, 3, 3, 3, 4 }, adds = 0.6, rage = 1.2, bite = 0.45,
	},
	crisis = {
		hp = { 0.4, 0.4, 0.4, 0.35, 0.35, 0.35 }, dmg = { 0.8, 0.8, 0.8, 0.8, 0.8, 0.8 }, mid = 0.7, pace = 1.1, warn = 1.05, open = 3,
		phases = { 3, 3, 3, 3, 4, 4 }, adds = 0.8, rage = 1.3, bite = 0.6,
	},
}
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
