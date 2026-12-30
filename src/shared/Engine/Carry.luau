--[[
	BEING CARRIED (BitLeveling): a Hunter below a Gate's rank going in with a party that holds it.
	The one set of fair rules, read by everything that pays out a Gate:
	  - the live Gate you walk into (server/HunterLive/Dungeon: who is carried, their protection,
	    their share of the loot; server/HunterLive/Progress: their share of Hunter XP, the daily
	    cap, no level up; the carrier's bonus);
	  - the invite that would take you in (server/Battles: "You'll be carried: reduced rewards");
	  - a raid card in the menus where a party member of the Gate's rank carries you
	    (Engine/Party.support says so on the card, and afterClash keeps only your share);
	  - the life's raid when it's paid out (Engine/Battle.finish: a carried fighter's win, scaled).

	Ranks are 1 (E) to 6 (S). Nobody is carried in a Gate at or under their own rank, and nobody is
	carried alone: someone else in the party must hold the Gate's rank.

		Carry.gap(own, gate) -> number                   how many ranks over you the Gate is (0: none)
		Carry.share(own, gate) -> number                 your share of XP and of the life's take
		Carry.lootRank(own, gate) -> number              the rank your loot is worth (your own)
		Carry.dmg(own, gate) -> number                   what your own blows are worth in there
		Carry.dayCap(own) -> number                      Hunter XP a day from being carried
		Carry.rankOfDef(def) -> number                   a Gate's rank from its boss (Engine/Battle.def)
		Carry.party(ranks, gate) -> { [key]: share }?    who in a party is carried (nil: nobody can carry)
		Carry.words(own, gate, by?) -> string            the line an invite or a card shows
]]

local Carry = {}

local LETTERS = { "E", "D", "C", "B", "A", "S" }

-- your share of what the Gate pays (Hunter XP; the life's money from the raid), by how many ranks
-- over you it is. Of Hunter XP always less than the same thing at your own rank would pay you
-- (Hunter/Progression.carried; tests/group_dungeon_check holds that, rank by rank).
Carry.SHARE = { 0.5, 0.35, 0.25, 0.2, 0.15 }
-- your loot (chests, crystals, weapon caches) is worth what it would be at your own rank, times this
Carry.LOOT = 0.75
-- your own blows, by the gap: an E-rank's sword doesn't bite on what lives in a B-rank Gate
Carry.DMG = { 0.85, 0.7, 0.6, 0.5, 0.4 }
-- protection: no single blow takes more than this share of your Health
Carry.CAP = 0.3
-- monsters look past you: a carried Hunter counts as this much further away when they pick
Carry.AGGRO = 1.6
-- Hunter XP a carried Hunter can earn a day (UTC), by their own rank; past it, nothing more today
Carry.DAY_XP = { 500, 700, 1000, 1400, 2000, 2000 }
-- the carrier's bonus, for each Hunter carried through a Gate that was cleared: a token (million
-- won, by the Gate's rank), Hunter XP (a share of the Gate's), and a line on the Hunter Record
Carry.TOKEN = { 1, 2, 4, 8, 16, 40 }
Carry.BONUS_XP = 0.1
Carry.MAX_BONUS = 3 -- (carried Hunters counted for the bonus, at most)

local function r(n: any): number
	return math.clamp(math.floor(tonumber(n) or 0), 0, 6)
end

function Carry.gap(own: any, gate: any): number
	local o, g = r(own), r(gate)
	if o <= 0 or g <= 0 then
		return 0
	end
	return math.max(0, g - o)
end

function Carry.share(own: any, gate: any): number
	local g = Carry.gap(own, gate)
	return if g <= 0 then 1 else Carry.SHARE[math.min(g, #Carry.SHARE)]
end

function Carry.lootRank(own: any, gate: any): number
	return if Carry.gap(own, gate) > 0 then math.max(1, r(own)) else math.max(1, r(gate))
end

function Carry.dmg(own: any, gate: any): number
	local g = Carry.gap(own, gate)
	return if g <= 0 then 1 else Carry.DMG[math.min(g, #Carry.DMG)]
end

function Carry.dayCap(own: any): number
	return Carry.DAY_XP[math.clamp(r(own), 1, 6)]
end

-- a Gate's rank from its boss (Engine/Battle.def): a boss of a monster family names its rank; a
-- Gate's own boss is its Gate's monster (gate_E .. gate_S)
function Carry.rankOfDef(def: any): number
	if type(def) == "table" and type(def.rank) == "number" then
		return math.clamp(math.floor(def.rank), 1, 6)
	end
	local letter = type(def) == "table" and type(def.enemy) == "string" and string.match(def.enemy, "^gate_(%a)$")
	for i, l in LETTERS do
		if letter and string.upper(letter) == l then
			return i
		end
	end
	return 1
end

-- who in a party is carried: { [key] = share } for every member under the Gate's rank, when
-- someone else in it holds the rank (ranks: { [key] = rank }); nil when nobody can carry
function Carry.party(ranks: { [any]: number }, gate: number): { [any]: number }?
	local top = 0
	for _, rk in ranks do
		top = math.max(top, rk)
	end
	if top < gate then
		return nil
	end
	local out = {}
	for key, rk in ranks do
		if Carry.gap(rk, gate) > 0 then
			out[key] = Carry.share(rk, gate)
		end
	end
	return out
end

-- the line an invite or a raid card shows
function Carry.words(own: any, gate: any, by: string?): string
	local o, g = math.clamp(r(own), 1, 6), math.clamp(r(gate), 1, 6)
	return string.format(
		"You'll be carried%s: reduced rewards. A %s-rank Gate is over your %s-rank; you keep %d%% of what it pays, less Hunter XP than at your own rank, loot at your own rank's worth, and no Hunter Level up from it.",
		if by then " by " .. by else "",
		LETTERS[g],
		LETTERS[o],
		math.floor(Carry.share(own, gate) * 100 + 0.5)
	)
end

return Carry
