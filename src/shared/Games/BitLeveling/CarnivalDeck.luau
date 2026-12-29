--[[
	THE NIGHT CARNIVAL, dealt out once: its words (CarnivalData_*, CarnivalEnds, CarnivalPeople) and the cards
	made from them (Carnival.build). Events/Carnival_Cards reads cards; init.luau hands the deck to install.
]]

local CV = require(script.Parent:WaitForChild("Carnival"))
local K = require(script.Parent:WaitForChild("LifeStoryKit"))
local C = require(script.Parent:WaitForChild("Events"):WaitForChild("Chapter_Kit")) :: any
local Gate = require(script.Parent:WaitForChild("CarnivalGate"))
local ends = require(script.Parent:WaitForChild("CarnivalEnds")) :: any

local data: { any } = {}
for _, name in { "CarnivalData_1", "CarnivalData_2", "CarnivalData_3" } do
	for _, c in require(script.Parent:WaitForChild(name)) :: any do
		table.insert(data, c)
	end
end
-- (the end bosses the chapters and the main stories fight, by rank, until the carnival has its own)
local FOES = {
	{ "goblin_chief", "bat_matriarch" }, { "hob_captain", "bone_captain" }, { "orc_warlord", "elf_huntmaster" },
	{ "wraith_lord", "forge_lord" }, { "golem_lord", "hive_matron" }, { "dragonkin_tyrant", "hollow_king" },
}
local cards, meta = CV.build(data, K, C, ends.ENDS, function(rank: number): any
	local own = Gate.boss(rank)
	return if own then { own } else FOES[rank]
end)
for _, card in ends.NEXT do
	table.insert(cards, card)
end
return { data = data, cards = cards, meta = meta, ends = ends, people = require(script.Parent:WaitForChild("CarnivalPeople")) }
