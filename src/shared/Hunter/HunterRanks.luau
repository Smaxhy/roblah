--[[
	THE HUNTER RANKINGS (rules only; server/HunterLive/HunterRanks keeps the boards).

	Each country's strongest Hunters, and the world's: the players (across servers, by their
	current life) and the world's own NPC Hunters, side by side, by POWER.

	  power(e)    one number from the Hunter Level, the rank, the class upgrade (S+, SS+, SSS+:
	              Ladder.POWER.attack), a subclass and a re-awakening:
	                (100 + 12 x level + RANK_POINTS[rank]) x upgrade x (1.05 with a subclass)
	              so an upgrade is a big jump, as it is in a fight
	  npcs()      the NPC Hunters on the boards: the same every server (a seeded roll per
	              country), original names from Games/BitLeveling/Countries; a few A- and S-ranks
	              and, very rarely, an NPC Monarch (an original title from Hunter/Subclasses).
	              Korea's S-ranks are canon's to count (Games/BitLeveling/Roster), so Korea's
	              NPC Hunters stop at A-rank
	  merge(...)  players and NPCs, one list, best first, with places

	An entry: { name, country (id), level, rank (0..6), tier (0..3), sub? (subclass id), class?,
	  title? (the class title: Ladder.classTitle), power, npc?, userId? }
]]

local HunterRanks = {}

HunterRanks.RANK_POINTS = { [0] = 0, 300, 800, 1600, 3000, 5200, 8800 }
HunterRanks.RANK_LETTERS = { "E", "D", "C", "B", "A", "S" }
-- what a class upgrade is worth on the boards (a standing, not damage: Hunter/Ladder.POWER is that)
HunterRanks.UP = { 1.5, 2.3, 3.6 }
HunterRanks.TOP = 50
HunterRanks.PER_COUNTRY = 14 -- NPC Hunters on each country's board
HunterRanks.MONARCHS = 3 -- NPC Monarchs in the whole world (never in Korea)
HunterRanks.CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }

local Ladder: any = nil
local Sub: any = nil
local function mods()
	if Ladder == nil then
		pcall(function()
			Ladder = require(script.Parent:WaitForChild("Ladder"))
			Sub = require(script.Parent:WaitForChild("Subclasses"))
		end)
	end
	return Ladder, Sub
end

-- one Hunter's power
function HunterRanks.power(e: any): number
	local level = math.clamp(math.floor(tonumber(e.level) or 1), 1, 5000)
	local rank = math.clamp(math.floor(tonumber(e.rank) or 0), 0, 6)
	local tier = math.clamp(math.floor(tonumber(e.tier) or 0), 0, 3)
	local base = 100 + 12 * level + (HunterRanks.RANK_POINTS[rank] or 0)
	local up = if tier > 0 then HunterRanks.UP[tier] else 1
	local sub = if e.sub then 1.05 else 1
	local re = if e.reawakened then 1.04 else 1
	return math.floor(base * up * sub * re + 0.5)
end

function HunterRanks.letter(rank: number?): string
	local r = math.floor(tonumber(rank) or 0)
	return if r >= 1 and r <= 6 then HunterRanks.RANK_LETTERS[r] else "-"
end

-- a seeded roll (the same on every server)
local function rng(seed: number)
	local s = seed % 2147483646 + 1
	return function(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
local function pick(r: () -> number, list: { any }): any
	return list[math.clamp(math.floor(r() * #list) + 1, 1, #list)]
end

local cachedNpcs: { any }? = nil
-- the NPC Hunters (Countries: Games/BitLeveling/Countries; passed in, or found)
function HunterRanks.npcs(Countries: any?): { any }
	if cachedNpcs then
		return cachedNpcs
	end
	local C = Countries
	if not C then
		pcall(function()
			C = require(script.Parent.Parent:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Countries"))
		end)
	end
	local out = {}
	if not C or not C.order then
		return out
	end
	local L, S = mods()
	local monarchsLeft = HunterRanks.MONARCHS
	for ci, id in C.order do
		local c = C.byId[id]
		local r = rng(7919 * ci + 104729)
		local korea = id == "korea"
		local used = {}
		for i = 1, HunterRanks.PER_COUNTRY do
			-- (the top of a board is strong; it thins out fast)
			local rank: number
			if i <= 2 then
				rank = if korea then 5 else 6
			elseif i <= 5 then
				rank = 5
			elseif i <= 9 then
				rank = 4
			else
				rank = 3
			end
			local class = pick(r, HunterRanks.CLASSES)
			local male = r() < 0.5
			local first = pick(r, if male then c.first.m else c.first.f)
			local last = pick(r, c.last)
			local name = if id == "korea" or id == "japan" or id == "china" then last .. " " .. first else first .. " " .. last
			if used[name] then
				name ..= " " .. HunterRanks.RANK_LETTERS[math.clamp(i % 6 + 1, 1, 6)]
			end
			used[name] = true
			local level = math.floor((({ 30, 70, 120, 190, 290, 420 })[rank] or 30) * (0.75 + r() * 0.5))
			local tier = 0
			if rank == 6 then
				tier = if r() < 0.5 then 2 else 1
			elseif rank == 5 and r() < 0.35 then
				tier = 1
			end
			-- (the rare NPC Monarch: the first S-rank of a country, while there are some left)
			local monarch = rank == 6 and i == 1 and monarchsLeft > 0 and not korea and r() < 0.45
			if monarch then
				monarchsLeft -= 1
				tier = 3
				level = 700 + math.floor(r() * 250)
			end
			local sub = nil
			if tier > 0 and S then
				local list = S.byClass[class] or {}
				local s = pick(r, list)
				sub = s and s.id or nil
			end
			local e: any = { name = name, country = id, level = level, rank = rank, tier = if sub then tier else 0, sub = sub, class = class, npc = true }
			e.title = if L and S then L.classTitle(S, class, sub, e.tier) else nil
			e.power = HunterRanks.power(e)
			table.insert(out, e)
		end
	end
	-- (no country's roll gave one: the strongest non-Korean S-rank becomes the world's one Monarch)
	if monarchsLeft == HunterRanks.MONARCHS then
		local best = nil
		for _, e in out do
			if e.rank == 6 and e.country ~= "korea" and (not best or e.power > best.power) then
				best = e
			end
		end
		if best and S then
			best.tier = 3
			best.level = math.max(best.level, 760)
			if not best.sub then
				local s = (S.byClass[best.class] or {})[1]
				best.sub = s and s.id or nil
			end
			best.title = if L then L.classTitle(S, best.class, best.sub, 3) else nil
			best.power = HunterRanks.power(best)
		end
	end
	cachedNpcs = out
	return out
end

-- players and NPCs, one board: country (nil: the world), best first, at most `top`
function HunterRanks.merge(players: { any }, npcs: { any }, country: string?, top: number?): { any }
	local list = {}
	for _, e in players do
		if country == nil or e.country == country then
			table.insert(list, e)
		end
	end
	for _, e in npcs do
		if country == nil or e.country == country then
			table.insert(list, e)
		end
	end
	table.sort(list, function(a, b)
		if a.power ~= b.power then
			return a.power > b.power
		end
		return tostring(a.name) < tostring(b.name)
	end)
	local out = {}
	for i = 1, math.min(#list, top or HunterRanks.TOP) do
		local e = table.clone(list[i])
		e.place = i
		table.insert(out, e)
	end
	return out
end

-- (tests/ladder_check) the rules' own sense
function HunterRanks.problems(Countries: any?): { string }
	local out = {}
	local a = HunterRanks.power({ level = 100, rank = 6, tier = 0 })
	local b = HunterRanks.power({ level = 100, rank = 6, tier = 1 })
	local c = HunterRanks.power({ level = 100, rank = 5, tier = 0 })
	if not (b > a * 1.3) then
		table.insert(out, "an upgrade must be a big jump in power")
	end
	if not (a > c) then
		table.insert(out, "a higher rank must have more power")
	end
	local list = HunterRanks.npcs(Countries)
	local monarchs = 0
	for _, e in list do
		if e.tier == 3 then
			monarchs += 1
			if e.country == "korea" then
				table.insert(out, "no NPC Monarch in Korea: " .. e.name)
			end
		end
		if e.country == "korea" and e.rank >= 6 then
			table.insert(out, "Korea's S-ranks are canon's: " .. e.name)
		end
		if type(e.power) ~= "number" or e.power <= 0 then
			table.insert(out, "no power: " .. tostring(e.name))
		end
	end
	if monarchs < 1 or monarchs > HunterRanks.MONARCHS then
		table.insert(out, string.format("NPC Monarchs must be rare (1..%d), not %d", HunterRanks.MONARCHS, monarchs))
	end
	return out
end

return HunterRanks
