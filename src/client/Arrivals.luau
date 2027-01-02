--[[
	WHAT COMES INTO THE WORLD, HEARD ONCE. Nine modules each listened to everything put in the Workspace, and a
	fight puts in hundreds of pieces a second: each of them was nine calls and some twenty questions of what it
	is. Here it is asked once, by its class, and only those who want that class are called.

		Arrivals.on({ "BasePart", "PointLight" }, fn)     fn(d) for each that comes from now on ("BasePart": every kind of part)

	What is there already the caller looks at itself. fn must not wait.
]]
local Workspace = game:GetService("Workspace")

local Arrivals = {}
local GROUPS: { [string]: { string } } = {
	BasePart = { "Part", "MeshPart", "WedgePart", "CornerWedgePart", "TrussPart", "UnionOperation", "NegateOperation", "IntersectOperation", "PartOperation", "SpawnLocation", "Seat", "VehicleSeat", "SkateboardPlatform", "FlagStand", "Platform" },
}
local wants: { [string]: { (any) -> () } } = {}
local listening = false
local told: { [string]: boolean } = {}

local function came(d: Instance)
	local list = wants[d.ClassName]
	if list then
		for _, fn in list do
			-- (one that breaks doesn't keep it from the others)
			local ok, why = pcall(fn, d)
			if not ok and not told[tostring(why)] then
				told[tostring(why)] = true
				warn("[BitLeveling] arrivals: " .. tostring(why))
			end
		end
	end
end

function Arrivals.on(classes: { string }, fn: (any) -> ())
	for _, name in classes do
		for _, class in GROUPS[name] or { name } do
			local list = wants[class] or {}
			wants[class] = list
			table.insert(list, fn)
		end
	end
	if not listening then
		listening = true
		Workspace.DescendantAdded:Connect(came)
	end
end

return Arrivals
