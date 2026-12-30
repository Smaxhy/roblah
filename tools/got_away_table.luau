--[[
	HOW HARD IT IS (server/HunterLive/GotAway): one of its meetings, with a Hunter who gets out of a mark in time that
	often (hand), typical for the rank: how it ended, how long, how much of their Health it took.

		lune run tools/got_away_table e all easy,normal,crisis,extreme fighter 0.65
		lune run tools/got_away_table e all normal fighter 0.65 7      (somebody of level 7 at their third Gate)
		lune run tools/got_away_table e latchkey normal fighter,mage,assassin,tanker,ranger,healer 0.35,0.65
]]
local process = require("@lune/process")
local R = require("../tests/got_away_rig").new({ players = 2 })
local a = process.args
local stage = a[1] or "e"
local function list(s: string?, all: { string }): { string }
	return if not s or s == "all" then all else string.split(s, ",")
end
local ids = {}
for _, w in R.GA.LIST do
	table.insert(ids, w.id)
end
print("  who          class     difficulty hand | ended    seconds  hits  taken(bars) worst  falls  blow of  bar   its Health")
for _, id in list(a[2], ids) do
	for _, class in list(a[4] or "fighter", { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }) do
		for _, diff in list(a[3], { "easy", "normal", "crisis", "extreme" }) do
			for _, hand in list(a[5] or "0.65", {}) do
				local o = R.play(stage, { id = id, class = class, difficulty = diff, hand = tonumber(hand), level = tonumber(a[6]) })
				print(string.format("  %-12s %-9s %-9s %.2f | %-8s %5.1f   %3d   %5.2f      %4.2f   %d     %5.1f %5d  %6d", id, class, diff, tonumber(hand) :: number, tostring(o.why), o.secs, o.hits, o.taken, o.most, o.falls, o.blow or 0, o.bar or 0, o.maxHp or 0))
			end
		end
	end
end
