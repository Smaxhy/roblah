-- A game made with the blueprint: Base.build turns its Spec (and the modules beside it) into a pack.
local Base = require(script.Parent.Parent:WaitForChild("Base"))
local pack = Base.build(require(script:WaitForChild("Spec")), script)
-- (v0.20) enchanted weapons ("w_<base>_<stars>+keen3") are gear too, built on demand (Hunter/Forge)
local hunter = script.Parent.Parent:FindFirstChild("Hunter")
local forge = hunter and hunter:FindFirstChild("Forge")
if forge then
	require(forge :: any).installGear(pack)
end
return pack
