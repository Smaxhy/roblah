--[[
	THE SHATTERED SKY'S STORY, dealt out once: its words (SkyStoryData_*, SkyStoryEnds, SkyStoryPeople) and the
	cards made from them (SkyStory.build). Events/SkyStory_Cards reads cards; init.luau hands the deck to install.
]]

local SY = require(script.Parent:WaitForChild("SkyStory"))
local K = require(script.Parent:WaitForChild("LifeStoryKit"))
local ends = require(script.Parent:WaitForChild("SkyStoryEnds")) :: any

local data: { any } = {}
for _, name in { "SkyStoryData_1", "SkyStoryData_2" } do
	for _, c in require(script.Parent:WaitForChild(name)) :: any do
		table.insert(data, c)
	end
end
local cards, meta = SY.build(data, K, ends.ENDS)
for _, card in ends.NEXT do
	table.insert(cards, card)
end
return { data = data, cards = cards, meta = meta, ends = ends, people = require(script.Parent:WaitForChild("SkyStoryPeople")) }
