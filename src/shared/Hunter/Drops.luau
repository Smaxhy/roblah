--[[
	HOW RARE DROPS ARE (BitLeveling). Every odd for a mana crystal's grade and for a weapon that
	comes by itself (the weapon cache beside a crystal, a chest's or a hoard's weapon), in one place.
	The owner's word (Dec 24): weapon boxes a lot rarer, high-rank crystals too.

		Drops.grade(rank, roll, from?)  a crystal's grade: the monster's own rank, or lower
		Drops.cache(rank, from?)        the chance that a weapon cache lies beside a crystal
		Drops.body(rank)                of the wearables that drop, how many are body gear
		Drops.chest(rank, big, luck?)   the chance that a chest (big: the boss's hoard) holds a weapon

	`from` is who it fell from: "boss", "mid", "elite", or nil (anything else). `roll` is 0 to 1, given
	by the caller, so a life's own dice stay as they were. Red, Enchanted and Hollow hoards aren't in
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
