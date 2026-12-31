--!strict
--[[
	WHAT A RANK OPENS (BitLeveling): up to four short lines, for the moment you rank up (UI/Hud) and
	anywhere else that wants to say why the next rank is worth it. Everything here is true of the game
	as it is built; where each thing lives is written beside it.

		RankNews.of(rank) -> { { text = "...", } }     at most four
		RankNews.families(rank) -> { names }           monster families first met at this rank
]]

local RankNews = {}

-- one line a rank: what is new to DO
RankNews.OPENS = {
	-- (HunterLive/Dungeon: elites from D up; Hunter/SkyLand: the second region is a D-rank one)
	[2] = { "Elites hide in the halls, with better loot", "Clinker Rise, in the Shattered Sky, has work for you" },
	-- (DungeonBuilder.MID_C; DungeonGoals: the thing that follows)
	[3] = { "Some Gates have a guardian halfway", "Something may follow you in the halls" },
	-- (Hunter/Ladder: class upgrades from B; DungeonBuilder: a guardian in every B-rank Gate)
	[4] = { "Your first class upgrade can be earned", "A guardian in every raid" },
	-- (Ladder: the second upgrade)
	[5] = { "Your second class upgrade can be earned" },
	-- (Ladder: the third; HunterLive/Forms: a form sleeps in an S-rank, Forms.QUEST wakes it)
	[6] = { "Your last class upgrade can be earned", "A small quest wakes your form" },
} :: { [number]: { string } }

local LETTER = { "E", "D", "C", "B", "A", "S" }

local first: { [number]: { string } }? = nil
local function count(): { [number]: { string } }
	if first then
		return first
	end
	local out: { [number]: { string } } = {}
	local ok = pcall(function()
		local Monsters = require(script.Parent:WaitForChild("Monsters")) :: any
		local Bestiary = require(script.Parent:WaitForChild("Bestiary")) :: any
		local low: { [string]: number } = {}
		for _, d in Monsters.DEFS do
			if type(d.rank) == "number" and Bestiary.FAMILIES[d.family] then
				low[d.family] = math.min(low[d.family] or 99, d.rank)
			end
		end
		for _, id in Monsters.FAMILY_ORDER do
			local r = low[id]
			if r then
				out[r] = out[r] or {}
				table.insert(out[r], Bestiary.FAMILIES[id].name)
			end
		end
	end)
	if ok then
		first = out
	end
	return out
end

function RankNews.families(rank: number): { string }
	return count()[rank] or {}
end

function RankNews.of(rank: number): { { text: string } }
	local out: { { text: string } } = {}
	for _, l in RankNews.OPENS[rank] or {} do
		table.insert(out, { text = l })
	end
	local fams = RankNews.families(rank)
	if #fams >= 2 then
		local n = math.min(3, #fams)
		local names = {}
		for i = 1, n do
			names[i] = fams[1 + ((i - 1) * #fams) // n]
		end
		table.insert(out, { text = "New monsters: " .. table.concat(names, ", ") })
	elseif rank >= 2 then
		table.insert(out, { text = "Stronger kinds of every monster you know" })
	end
	if rank >= 2 and LETTER[rank] then
		table.insert(out, { text = LETTER[rank] .. "-rank weapons and gear drop" })
	end
	return out
end

return RankNews
