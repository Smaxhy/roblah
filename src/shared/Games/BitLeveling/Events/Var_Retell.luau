--[[
	A LIFE OF ITS OWN (ORIGINAL GAME CONTENT): other tellings of the activity scenes most lives
	meet. Each keeps its scene's own choices and results (read from the scene's file when the
	pack loads); only the title and the opening are new. Variety.retell picks which one a life
	is shown. The words are in VarietyData.luau (RETELL).
]]

local D = require(script.Parent.Parent:WaitForChild("VarietyData"))
local lists = {}
for _, name in { "Act_Clubs", "Act_Family", "Act_Hunter", "Act_Life", "Act_School", "Act_Work", "Canon", "Technique_Awakening", "Technique_Years" } do
	local m = script.Parent:FindFirstChild(name)
	if m then
		lists[name] = require(m :: any)
	end
end
return D.retellCards(lists)
