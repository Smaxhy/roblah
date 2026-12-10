-- A game made with the blueprint: Base.build turns its Spec (and the modules beside it) into a pack.
local Base = require(script.Parent.Parent:WaitForChild("Base"))
local pack = Base.build(require(script:WaitForChild("Spec")), script)
-- (v0.20) enchanted weapons ("w_<base>_<stars>+keen3") are gear too, built on demand (Hunter/Forge)
local hunter = script.Parent.Parent:FindFirstChild("Hunter")
-- (builds) stat builds and archetypes (Hunter/Builds), and wearables with stats in eleven new
-- gear slots (Hunter/Wearables): pack.builds, pack.wearables
local wearables = hunter and hunter:FindFirstChild("Wearables")
if wearables then
	require(wearables :: any).install(pack)
end
local forge = hunter and hunter:FindFirstChild("Forge")
if forge then
	require(forge :: any).installGear(pack)
end
-- (the Hunter's Journey) the Journal, the legacy across lives and the collection book
pack.journey = require(script:WaitForChild("Journey"))
pack.legacy = require(script:WaitForChild("Legacy"))
-- (a life of its own) each life's own world, beginning and people, and new things for a player
-- who keeps playing (Variety.luau)
require(script:WaitForChild("Variety")).install(pack)
-- (a life's story) the question a life is about, the arc each act deals it, and the epilogue
-- (Story.luau, Events/Arc_Kit.luau)
require(script:WaitForChild("Story")).install(pack)
-- (the life creator) clothes a piece at a time: a top, bottoms and shoes, each in its colour
require(script:WaitForChild("Clothes")).install(pack)
return pack
