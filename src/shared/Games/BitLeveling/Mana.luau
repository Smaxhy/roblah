--!strict
--[[
	MP. A Hunter here has HEALTH and MANA, and nothing else to keep an eye on: there is no
	Composure (Sanity) meter and no Willpower. The stat that used to be Willpower is MANA (id
	still "willpower", so every card that trains it still does): it is how deep the pool is that
	every skill and spell draws from. The pool itself (max MP) comes from rank, Intelligence and
	Mana, plus what a Hunter's skills, talents, house and gear add.

	Every perk that used to give Composure now gives MP instead, by one rule, in one place:

		sanity = n           -> mana = n * PER_POINT        (max MP, for good)
		yearly.sanity = n    -> manaRegen = n * REGEN_PER   (MP comes back that much faster)

	`convert` rewrites an effect table in place (and is safe to run twice). `words` says a
	perk's MP numbers in words, for the lists that describe perks.
]]

local Mana = {}

Mana.PER_POINT = 4
Mana.REGEN_PER = 0.06
Mana.STAT = "willpower" -- the stat's id (kept, so saves and cards keep working)
Mana.NAME = "Mana"
Mana.SHORT = "MP"

function Mana.convert(e: any): any
	if type(e) ~= "table" then
		return e
	end
	if type(e.sanity) == "number" then
		e.mana = (e.mana or 0) + e.sanity * Mana.PER_POINT
		e.sanity = nil
	end
	if type(e.yearly) == "table" and e.yearly.sanity ~= nil then
		local n = e.yearly.sanity
		if type(n) == "table" then
			n = ((tonumber(n[1]) or 0) + (tonumber(n[2]) or tonumber(n[1]) or 0)) / 2
		end
		e.manaRegen = (e.manaRegen or 0) + (tonumber(n) or 0) * Mana.REGEN_PER
		e.yearly.sanity = nil
		if next(e.yearly) == nil then
			e.yearly = nil
		end
	end
	return e
end

local function signed(n: number): string
	return if n >= 0 then "+" .. tostring(n) else tostring(n)
end

-- appends this perk's MP numbers to a list of phrases
function Mana.words(e: any, parts: { string })
	if type(e) ~= "table" then
		return
	end
	if type(e.mana) == "number" and e.mana ~= 0 then
		table.insert(parts, signed(e.mana) .. " max MP")
	end
	if type(e.manaRegen) == "number" and e.manaRegen ~= 0 then
		table.insert(parts, "MP comes back " .. tostring(math.floor(math.abs(e.manaRegen) * 100 + 0.5)) .. "% " .. (if e.manaRegen > 0 then "faster" else "slower"))
	end
end

-- what a perk's MP is worth on the houses' common scale (Houses.worth)
function Mana.worth(e: any): number
	return (e.mana or 0) / Mana.PER_POINT * 0.5 + (e.manaRegen or 0) / Mana.REGEN_PER * 4
end

return Mana
