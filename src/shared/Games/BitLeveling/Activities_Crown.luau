--[[
	WHAT ONLY A MONARCH CAN DO IN THEIR LIFE (BitLeveling): once a year, one thing for the city that
	their own crown makes possible (CrownCity.byId[id].act). The flag crown_<id> comes from
	server/HunterLive/AfterCrown; it goes when the crown changes.
]]
local City = require(script.Parent:WaitForChild("CrownCity")) :: any
local list = {}
local ids = {}
for id in City.byId do
	table.insert(ids, id)
end
table.sort(ids)
for _, id in ids do
	local act = City.byId[id].act
	local result = table.clone(act.result)
	result.log = act.log
	table.insert(list, { id = "bl_crown_" .. id, category = "city", icon = act.icon, name = act.name, desc = act.desc, minAge = 15, cooldown = 1, when = { flags = { "crown_" .. id } }, result = result })
end
return list
