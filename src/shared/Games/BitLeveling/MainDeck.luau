--[[
	THE TWELVE MAIN STORIES, dealt out once: the words (MainData_*) and the cards made from them.
	Events/Main_Cards reads cards; init.luau hands data and meta to MainStories.install.
]]

local MS = require(script.Parent:WaitForChild("MainStories"))
local K = require(script.Parent:WaitForChild("LifeStoryKit"))
local C = require(script.Parent:WaitForChild("Events"):WaitForChild("Chapter_Kit")) :: any

local data: { any } = {}
for _, name in { "MainData_1", "MainData_2", "MainData_3" } do
	for _, s in require(script.Parent:WaitForChild(name)) :: any do
		table.insert(data, s)
	end
end
-- (the same two hands of a rank's end bosses the chapters fight: Events/Life_Chapters)
local FOES = {
	{ "goblin_chief", "bat_matriarch" }, { "hob_captain", "bone_captain" }, { "orc_warlord", "elf_huntmaster" },
	{ "wraith_lord", "forge_lord" }, { "golem_lord", "hive_matron" }, { "dragonkin_tyrant", "hollow_king" },
}
local cards, meta = MS.build(data, K, C, FOES, require(script.Parent:WaitForChild("MainTurns")) :: any)
return { data = data, cards = cards, meta = meta }
