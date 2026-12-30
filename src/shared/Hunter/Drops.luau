--[[
	HOW RARE DROPS ARE (BitLeveling). Every odd for a mana crystal's grade and for a weapon that
	comes by itself (the weapon cache beside a crystal, a chest's or a hoard's weapon), in one place.
	The owner's word (Dec 24): weapon boxes a lot rarer, high-rank crystals too.

		Drops.grade(rank, roll, from?)  a crystal's grade: the monster's own rank, or lower
		Drops.cache(rank, from?)        the chance that a weapon cache lies beside a crystal
		Drops.body(rank)                of the wearables that drop, how many are body gear
		Drops.chest(rank, big, luck?)   the chance that a chest (big: the boss's hoard) holds a weapon

	`from` is who it fell from: "boss", "mid", "elite", or nil (anything else). `roll` is 0 to 1, given
	by the caller, so a life's own dice stay as they were. Drops.ISLAND is what an island's arc gives. Red, Enchanted and Hollow hoards aren't in
	here: they are rare themselves, and always hold their weapon.
]]
local Drops = {}

-- a crystal is of the monster's own rank this often (E..S); else it is one lower, asked again there
Drops.KEEP = { 1, 0.9, 0.65, 0.4, 0.18, 0.07 }
-- and this many times as often from something bigger
Drops.KEEP_FROM = { boss = 3, mid = 1.75, elite = 1.4 }

-- a weapon cache beside a crystal, E..S (it was 13.5%, and 31% from anything big, at every rank)
Drops.CACHE = { 0.02, 0.018, 0.014, 0.01, 0.006, 0.003 }
Drops.CACHE_FROM = { boss = 3, mid = 2, elite = 1.5 }

-- a weapon in a hall's chest and in the boss's hoard, E..S (they were 12% and 55% at every rank)
Drops.CHEST = { 0.04, 0.035, 0.03, 0.02, 0.012, 0.006 }
Drops.HOARD = { 0.3, 0.26, 0.22, 0.16, 0.1, 0.05 }
Drops.LUCK = 0.5 -- 100 Luck makes a chest's weapon half as likely again

-- of the wearables that drop, how many are body gear (shoulders, arms, chest, legs, aura:
-- Hunter/BodyGear), E..S; and its grade is rolled as a crystal's is (Drops.grade): a rank's own is rare
Drops.BODY = { 0.25, 0.22, 0.2, 0.17, 0.13, 0.1 }
function Drops.body(rank: any): number
	return Drops.BODY[math.clamp(math.floor(tonumber(rank) or 1), 1, 6)]
end

-- AN ISLAND'S ARC (server/HunterLive/IslandOps, IslandDuty). There is one every six hours or so, and a
-- crew can be on every one, so the full spoils are for each island ONCE A DAY (UTC) for each player:
-- one won, one lost, one shift at the harbour. After that, `again`: that much of the XP, money and
-- shards, one piece of the material for a win, no weapon and no first pick.
-- What a week comes to (45% won by a prepared crew of twelve, 11% by an ordinary one: tests/
-- island_hard_check), for one Hunter on ten arcs in it, about nine hours of play:
--   an island weapon found   0.5 (prepared), 0.1 (ordinary)
--   the islands' materials   about 9 of each: a weapon or mantle made from each island every ten days
--   a first pick             1.1 S-rank weapons of three stars or more; the same hours in S-rank
--                            Gates bring as many or more out of Red and Enchanted hoards
Drops.ISLAND = {
	-- the island's own material, by place (4th and after: the last), for a won arc
	material = { 4, 3, 3, 2 },
	lost = { 1, 2 }, -- lost, but you did your part: by how far it was taken (server/IslandBest)
	best = 1, -- and if no crew got further before
	chest = 1, -- in the first hidden chest of the day there; every chest has Forge crystals
	chestCrystals = { 6, 8, 11, 14, 18, 24 },
	weapon = { 0.25, 0.15, 0.15, 0.08 }, -- one of the island's own, by place
	stars = { 4, 4, 3, 3 },
	minPoints = 4,
	-- the first three of a won arc: first pick of the ordinary weapons (WorkKit.topLoot)
	top = {
		{ minStars = 3, shinyBoost = 8, rankUp = 1, money = 4 },
		{ minStars = 3, shinyBoost = 4, rankUp = 0, money = 2.5 },
		{ minStars = 2, shinyBoost = 2, rankUp = 0, money = 2 },
	},
	again = 0.35,
}
-- the UTC day an arc belongs to, and whether its full spoils are still to be had: `book` is the
-- player's own record (data.islandDay), `key` the island and what was done there
function Drops.islandFull(book: any, key: string, t0: number): boolean
	return (tonumber(type(book) == "table" and book[key]) or -1) < math.floor(t0 / 86400)
end

local function at(t: { number }, rank: any): number
	return t[math.clamp(math.floor(tonumber(rank) or 1), 1, 6)]
end

function Drops.grade(rank: number, roll: number, from: string?): number
	local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
	local more = from and Drops.KEEP_FROM[from] or 1
	local x = math.clamp(roll, 0, 0.999999)
	while r > 1 do
		local keep = math.min(0.95, Drops.KEEP[r] * more)
		if x < keep then
			return r
		end
		-- (what is left of the roll decides the rank below)
		x = (x - keep) / (1 - keep)
		r -= 1
	end
	return 1
end

function Drops.cache(rank: number, from: string?): number
	return at(Drops.CACHE, rank) * (from and Drops.CACHE_FROM[from] or 1)
end

function Drops.chest(rank: number, big: boolean?, luck: number?): number
	return at(if big then Drops.HOARD else Drops.CHEST, rank) * (1 + Drops.LUCK * math.clamp(tonumber(luck) or 0, 0, 100) / 100)
end

return Drops
