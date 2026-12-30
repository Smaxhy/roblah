--[[
	HOW WELL A GATE WAS CLEARED (BitLeveling), and what that is worth. Plain numbers, no Roblox: the
	server grades and pays (server/HunterLive/ClearHaul), the results plate shows it (client/UI/HaulCard).

		ClearGrade.of({ rank, rooms, seconds, taken, health, falls }) -> letter, { time, hits, falls, bars }, par
			the three parts are each 0 to 1: how fast, how clean, and still standing
		ClearGrade.BONUS[letter]          share of the clear's crystals on top (S half again)
		ClearGrade.streak(n)              share for clearing n in a row without a fall
		ClearGrade.FIRST                  the first Gate of a rank in a life: its crystals times this, again
		ClearGrade.TOGETHER               so many Gates in one evening with a friend beside you: the last of them
		                                  pays this share on top, once an evening (server/HunterLive/WithFriends)
]]
local ClearGrade = {}

ClearGrade.LETTERS = { "S", "A", "B", "C", "D" }
ClearGrade.NEED = { S = 0.86, A = 0.68, B = 0.5, C = 0.3, D = 0 }
ClearGrade.BONUS = { S = 0.5, A = 0.3, B = 0.15, C = 0.05, D = 0 }
ClearGrade.FIRST = 2
ClearGrade.STREAK = { each = 0.05, most = 0.5 }
ClearGrade.TOGETHER = { gates = 3, share = 1, gap = 3 * 3600, again = 16 * 3600 }
-- a fair time: a hall's fight and walk, and the boss's (tests/scaling_check: 2 to 4 minutes)
ClearGrade.HALL, ClearGrade.BOSS = 70, 190

function ClearGrade.par(rooms: number): number
	return ClearGrade.HALL * math.max(0, rooms - 1) + ClearGrade.BOSS
end
function ClearGrade.of(run: any): (string, any, number)
	-- (a Red Gate brings its own: a fair time and what a long night does to anyone; holding out to the
	-- end of the clock can't be fast or slow, so it counts as a fair time's worth: run.held)
	local par = tonumber(run.par) or ClearGrade.par(math.max(1, tonumber(run.rooms) or 1))
	local time = tonumber(run.held) or math.clamp(2 - (tonumber(run.seconds) or par) / par, 0, 1)
	-- (a full bar of Health lost in a whole Gate is a clean run; five bars is not)
	local bars = (tonumber(run.taken) or 0) / math.max(1, tonumber(run.health) or 1)
	local hits = math.clamp(1 - (bars / (tonumber(run.long) or 1) - 1) / 4, 0, 1)
	local falls = if (tonumber(run.falls) or 0) > 0 then 0 else 1
	local score = time * 0.4 + hits * 0.4 + falls * 0.2
	-- (bars: how much was really lost, for the words. Half your Health gone was called FLAWLESS, "hardly hit")
	local parts = { time = time, hits = hits, falls = falls, bars = bars }
	for _, l in ClearGrade.LETTERS do
		if score >= ClearGrade.NEED[l] then
			return l, parts, par
		end
	end
	return "D", parts, par
end
function ClearGrade.streak(n: number?): number
	local s = ClearGrade.STREAK
	return math.min(s.most, s.each * math.max(0, (tonumber(n) or 0) - 1))
end

return ClearGrade
