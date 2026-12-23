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
		GEAR       the weapon: grade and stars, shine, its level, Keen, an Infusion, a scroll,
		           damage worn. Short of its requirement, part of this is lost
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
	gear = { knee = 1.0, room = 1.3 },
	training = { knee = 0.6, room = 0.7 },
	rise = { knee = 1.4, room = 0.6 },
	moment = { knee = 0.4, room = 0.4 },
	target = { knee = 0.5, room = 0.7 },
	health = { knee = 0.5, room = 0.7 },
}
local function group(name: string, x: number): number
	local g = Scaling.GROUPS[name]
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
Scaling.POWER_UNIT = 12
-- how much of the weapon's own part is lost for being short of what it asks (0: meets it;
-- 0.25: a quarter short). Never all of it: an old save's weapon still works.
function Scaling.lost(short: number?): number
	local s = math.clamp(tonumber(short) or 0, 0, 1)
	return if s <= 0 then 0 else math.min(0.7, 0.1 + 1.2 * s)
end
-- and how much of a weapon a body of each rank can put to use: an S-rank blade in an E-rank's
-- hands is still held by an E-rank
Scaling.CHANNEL = { 0.8, 1.2, 1.8, 2.6, 3.6, 6 }
-- g: { rank, power, level (share), enchant (share), scroll (share), worn (share), short }
function Scaling.gearGroup(g: any): number
	g = g or {}
	local own = ((g.power or 0) / Scaling.POWER_UNIT + (g.level or 0) + (g.enchant or 0)) * (1 - Scaling.lost(g.short))
	own = math.min(own, Scaling.CHANNEL[math.clamp(math.floor(g.rank or 6), 1, 6)])
	return group("gear", own + (g.scroll or 0) + (g.worn or 0))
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
	return base * f.stat * f.gear * f.training * f.rise * f.moment, f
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
-- it can never reach twice the knee. (A-rank: 46,000 at the very most, 58,000 with SS+.)
Scaling.CEILING = { 900, 2000, 4600, 10500, 23000, 56000 }
Scaling.CEILING_UP = { [0] = 1, 1.15, 1.27, 1.45 }
function Scaling.ceiling(rank: number, up: number?): number
	return Scaling.CEILING[math.clamp(math.floor(rank or 1), 1, 6)] * (Scaling.CEILING_UP[math.clamp(math.floor(up or 0), 0, 3)] or 1)
end
-- (an ultimate has all of it; a move and a plain blow less, so an ultimate stays the biggest)
Scaling.WEIGHT = { Q = 0.5, E = 0.5, R = 0.65, T = 0.65, G = 1, blow = 0.4 }
Scaling.WEIGHT_TICK = 0.16 -- (x that, for one hit of a field or a construct)
function Scaling.landed(amount: number, rank: number, up: number?, weight: number?): number
	local knee = Scaling.ceiling(rank, up) * (weight or Scaling.WEIGHT.blow)
	return soft(amount, knee, knee)
end

-- ── MOVES THAT KEEP WORKING (fields, storms, constructs, whole hosts) ──
-- one hit of such a move (ab: as this Hunter casts it; base: Hunter/Abilities' own). What all of
-- its hits come to is what the move was written for; the upgrades that make it last longer, or
-- call up more of them, add a fifth at the very most (they used to multiply)
Scaling.OVER_TIME = { host = 1.1, most = 1.15, share = 0.6, swing = 0.9 } -- (a construct swings every 0.9 s)
function Scaling.perHit(ab: any, base: any?): number
	local raw = ab.raw or ab.mult or 0
	if raw <= 0 or (ab.kind ~= "zone" and ab.kind ~= "construct") or not ab.tick or not ab.duration then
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
	level = { 0.02, 0.03, 0.04, 0.05, 0.06, 0.07 },
	training = { 0.12, 0.22, 0.38, 0.52, 0.66, 0.8 },
	rise = { 0, 0, 0, 0, 0, 0.05 },
}
local AVERAGE_BLOW = 1.3 -- (a chain's four blows, on average)
function Scaling.typicalUnit(rank: number): number
	local T, r = Scaling.TYPICAL, math.clamp(math.floor(rank or 1), 1, 6)
	local unit = Scaling.unit({
		rank = r,
		stat = Scaling.LETTER.A * Scaling.curve(T.main[r]) + Scaling.LETTER.C * Scaling.curve(T.second[r]),
		gear = Scaling.gearGroup({ power = T.power[r], level = T.level[r] }),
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

-- ── PRESSURE: monsters answer a strong party ──
-- lead: the party's unit over a typical one's (the median Hunter's). A fifth stronger than
-- typical is normal and changes nothing; past that their Health follows a root of the lead, and
-- their blows a smaller one. A weaker party gets no help, and a lead past MOST counts no further
-- (a Hunter far over a Gate's rank walks through it, as they should).
Scaling.PRESSURE = { from = 1.2, hp = 0.8, dmg = 0.3, most = 6 }
function Scaling.pressure(lead: number): (number, number)
	local P = Scaling.PRESSURE
	local x = math.clamp((tonumber(lead) or 1) / P.from, 1, P.most)
	return x ^ P.hp, x ^ P.dmg
end

-- ── going in alone, or together ──
-- alone from C up a Gate is a little harder; each rank it stands over you, more; every extra
-- Hunter inside adds Health. (Dungeon.raidScale)
Scaling.PARTY = { soloFrom = 3, soloHp = 1.1, soloDmg = 1.05, gapHp = 0.05, gapDmg = 0.04, peer = 0.34, peerDmg = 0.07, most = 5 }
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

Scaling.HEALER_BLOW = 1.08

-- BOSSES OUT IN THE WORLD (a world boss, an island's lord, the swarm's queen, an invasion's
-- generals and the voice behind them, the Hunt's quarry): a crowd's fight, never one Hunter's.
-- Health is a time: `few` seconds for five typical Hunters of its rank, `many` for ten or more, by
-- who is really fighting it (server/HunterLive/WorkKit.fit counts again as they come and go). It is
-- never set for fewer than `floor`, so alone it outlasts anyone. rate: how many units (Scaling.unit)
-- a typical Hunter puts into a boss a second over a whole fight, dodging and all; dmg: its blows, over
-- what its event gives it.
Scaling.OPEN = { rate = { 2.3, 2.4, 3.4, 3.5, 4.6, 4.3 }, dmg = 1.4, few = 390, many = 240, from = 5, to = 10, floor = 4 }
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

-- AN ISLAND'S ARC, once in two weeks: for a full crew of S-ranks with real builds, and most crews
-- lose it. On top of OPEN: hp and dmg times the lord's; floor: its Health is never set for fewer;
-- take: how much of a blow lands on it with n Hunters near (fewer than `floor` barely scratch it);
-- pack and elite: Health of what holds the island over an ordinary one of the rank, bite: its blows;
-- warden: what gets through to a pack while its warden stands; dance: a mark's share of full Health,
-- and once it is wild; gather: a blow split between everyone standing in it; heal: what the lord
-- drinks when a split is failed; toll: what each task lost adds to it (Health, blows); returns: falls
-- a Hunter comes back from. tests/island_hard_check plays it out.
Scaling.ISLAND = {
	rank = 6, floor = 8, hp = 1.25, dmg = 1.2,
	pack = 1.35, elite = 1.5, bite = 1.25, warden = 0.4,
	dance = { 0.36, 0.46 }, gather = 2, split = 0.6, heal = 0.1, toll = { 0.06, 0.05 }, returns = 1,
}
function Scaling.islandTake(n: number): number
	local I = Scaling.ISLAND
	return math.min(1, 0.2 + 0.8 * (math.max(0, n) / I.floor) ^ 1.5)
end

-- UNDERDOGS: a Gate one rank over everyone in it, gone into together. Alone it is a struggle to be
-- learned; two or three who watch each other's backs win about half. Health and blows of everything
-- inside, by the Gate's rank (D to S): for a Hunter with only NPC allies, for two, for three. More
-- than three get half of three's. Two ranks over is nobody's fair fight: no help.
Scaling.UNDERDOG = {
	allies = { hp = { 1, 0.7, 0.5, 0.5, 0.45, 0.45 }, dmg = { 1, 0.7, 0.72, 0.68, 0.64, 0.6 } },
	two = { hp = { 1, 0.8, 0.65, 0.65, 0.6, 0.6 }, dmg = { 1, 0.73, 0.7, 0.67, 0.63, 0.63 } },
	three = { hp = { 1, 0.87, 0.75, 0.75, 0.68, 0.65 }, dmg = { 1, 0.86, 0.75, 0.75, 0.75, 0.75 } },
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
	hp = { 52, 56, 65, 64, 82, 80 }, -- (a boss's kind is a leader or a brute: already 1.4 to 1.8 of a fighter)
	story = 0.9, -- (a story Gate's boss: this much of it)
	practice = 0.4, -- (the Association's sparring construct: a drill, not a siege)
	practiceDmg = 0.55,
	kind = { 1.4, 1.75 }, -- (whatever body it wears, a boss counts as this much of a fighter of the Gate's own rank)
	party = { 1, 1.45, 1.85, 2.25, 2.65, 3.05 }, -- (its Health for one Hunter, two, three...)
	dmg = { 1.25, 1.08, 0.98, 1.05, 0.96, 1.02 }, -- (on top of its kind's, which hits harder already)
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
Scaling.FIRST = { hp = { 0.4, 0.44, 0.48, 0.58, 0.7, 0.8, 0.9 }, dmg = { 0.5, 0.54, 0.57, 0.66, 0.76, 0.84, 0.92 }, upto = 2 }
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
function Scaling.oneBlow(gateRank: number?): number
	return Scaling.ONE_BLOW[math.clamp(math.floor(gateRank or 1), 1, 6)]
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
		if g.knee <= 0 or g.room <= 0 then
			table.insert(out, "group " .. name .. " needs a knee and room")
		end
	end
	for r = 2, 6 do
		if Scaling.CEILING[r] <= Scaling.CEILING[r - 1] or Scaling.ONE_BLOW[r] < Scaling.ONE_BLOW[r - 1] then
			table.insert(out, "each rank's ceiling is over the last: " .. r)
		end
	end
	if Scaling.landed(1e12, 5, 2, 1) >= 60000 then
		table.insert(out, "an A-rank blow can pass 60,000")
	end
	return out
end

return Scaling
