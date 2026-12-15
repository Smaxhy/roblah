--[[
	AN NPC HUNTER'S MOVESET (for whoever runs NPC Hunters: allies, rivals, guild wars, the boards).

	Picks one move per slot (Q E R T G) the way a player of that class, subclass, rank and class
	upgrade would have them: the class's own moves up to the rank, then the subclass's, the
	upgrades' (S+ / SS+ forms, Hunter/Abilities_Subclass) and, at the top (tier 3), the
	subclass's Monarch moves (Hunter/Abilities_Monarchs). Weapon arts are left out (an NPC has
	no weapon family here); pass `family` to let one family's arts in.

		NpcMoveset.pick(class, sub?, rank, tier?, family?) -> { Q = ab, E = ab, R = ab, T = ab, G = ab }
		NpcMoveset.roll(class, rank, rnd?) -> tier, sub?   a seeded or random upgrade for an NPC
		NpcMoveset.transform(ab, tier, sub?) -> ab         the move as cast at that tier (bigger,
		                                                    renamed: Hunter/Ladder.transform)
		NpcMoveset.ODDS                                     the upgrade odds by rank

	Results are cached (the same table for the same arguments: don't change it).
]]

local NpcMoveset = {}

-- the chance an NPC Hunter carries each upgrade: A-rank only S+; S-rank up to a Monarch, rarely
NpcMoveset.ODDS = { [4] = { 0.04 }, [5] = { 0.12, 0.03 }, [6] = { 0.22, 0.09, 0.03 } }

local Abilities: any, Ladder: any, Sub: any = nil, nil, nil
local function mods()
	if Abilities == nil then
		Abilities = require(script.Parent:WaitForChild("Abilities"))
		Ladder = require(script.Parent:WaitForChild("Ladder"))
		Sub = require(script.Parent:WaitForChild("Subclasses"))
	end
	return Abilities, Ladder, Sub
end

local cache: { [string]: any } = {}

local function better(cur: any, ab: any, sub: string?): boolean
	if not cur then
		return true
	end
	-- (the subclass's own over the plain class's; a later upgrade over an earlier; a Monarch's
	-- over all; then the higher tier; then one that needs no training)
	local function score(x: any): number
		local s = x.tier or 0
		if sub and x.subclass == sub then
			s += 10 + 10 * (x.upTier or 0)
		end
		if x.ascendant then
			s += 50
		end
		if x.unlock == nil then
			s += 0.5
		end
		return s
	end
	return score(ab) > score(cur)
end

function NpcMoveset.pick(class: string, sub: string?, rank: number, tier: number?, family: string?): any
	local A, L, S = mods()
	local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
	local cap = L.allowed(r, nil)
	local t = math.clamp(math.floor(tonumber(tier) or 0), 0, cap)
	local s = if sub and S.byId[sub] and S.byId[sub].class == class then sub else nil
	if not s then
		t = 0
	end
	local key = table.concat({ class, s or "-", r, t, family or "-" }, ":")
	if cache[key] then
		return cache[key]
	end
	local best: any = {}
	for _, ab in A.list do
		if ab.class ~= class then
			continue
		end
		if ab.family ~= nil and ab.family ~= family then
			continue
		end
		local need = if ab.upTier then math.min(ab.tier, 4) elseif ab.unlock and ab.slot ~= "G" then math.max(1, ab.tier - 1) else ab.tier
		if need > r then
			continue
		end
		if ab.subclass ~= nil and ab.subclass ~= s then
			continue
		end
		if ab.upTier and ab.upTier > t then
			continue
		end
		if better(best[ab.slot], ab, s) then
			best[ab.slot] = ab
		end
	end
	cache[key] = best
	return best
end

-- an NPC's upgrade, rolled: rnd() in [0, 1) (math.random if none)
function NpcMoveset.roll(class: string, rank: number, rnd: (() -> number)?): (number, string?)
	local _, _, S = mods()
	local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
	local odds = NpcMoveset.ODDS[r]
	if not odds then
		return 0, nil
	end
	local f = rnd or math.random
	local x = f()
	local t = 0
	for k = #odds, 1, -1 do
		if x < odds[k] then
			t = k
			break
		end
	end
	if t == 0 then
		return 0, nil
	end
	local list = S.byClass[class] or {}
	if #list == 0 then
		return 0, nil
	end
	local pickOne = list[math.clamp(math.floor(f() * #list) + 1, 1, #list)]
	return t, pickOne.id
end

-- the move as it's cast at that tier (no mastery for an NPC)
function NpcMoveset.transform(ab: any, tier: number?, sub: string?): any
	local _, L, S = mods()
	local t = math.clamp(math.floor(tonumber(tier) or 0), 0, L.MAX)
	if t <= 0 then
		return ab
	end
	local s = S.byId[sub or ""]
	local word = if s and t >= L.MAX then s.monarch.short .. "'s" else nil
	return L.transform(ab, t, 0, word)
end

return NpcMoveset
