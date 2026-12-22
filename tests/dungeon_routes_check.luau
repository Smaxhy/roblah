-- lune run tests/dungeon_routes_check
local R = require("@lune/roblox")
local loader = require("./loader")
local shared = loader.preload(loader.node("src/shared", "LifeSim", nil))
local services = { ReplicatedStorage = { WaitForChild = function() return shared end } }
loader.globals = table.clone(R)
loader.globals.game = { GetService = function(_, name) return services[name] or {} end }
local server = loader.preload(loader.node("src/server", "Server", nil))
local builder = loader.require(server.HunterLive.DungeonBuilder)
local parent = R.Instance.new("Folder")
local function build(theme, shape, seed)
	local layout = builder.build({
		theme = theme, rank = 5, seed = seed, parent = parent, origin = R.Vector3.new(133, -900, 92),
		stages = { { kind = "halls", shape = shape } },
	})
	return layout.rooms[1]
end

local function terrace(theme)
	for seed = 1, 24 do
		local room = build(theme, "hall", seed)
		local ledge = room.ledge
		if ledge then
			local slab = assert(room.holder:FindFirstChild("Ledge", true))
			assert(math.abs(slab.CFrame.Position.X - (ledge.x0 + ledge.x1) / 2) < .01)
			assert(math.abs(slab.Size.X - (ledge.x1 - ledge.x0)) < .01)
			assert(#ledge.ramps == 2 and #room.highSpawns > 0)
			for _, p in room.highSpawns do
				assert(p.X > ledge.x0 and p.X < ledge.x1 and p.Z > ledge.z0 and p.Z < ledge.z1)
			end
			local flank = (if ledge.side == 1 then ledge.x1 else ledge.x0) + ledge.side * 11
			for _, o in room.obstacles do
				assert(math.abs(o.x - flank) > o.r, "steering blocks the rear passage")
			end
			parent:ClearAllChildren()
			return
		end
		parent:ClearAllChildren()
	end
	error("No raised hall generated for " .. theme)
end
terrace("bastion")
terrace("lavatube")
local room = build("skyisle", "islands", 5)
local bridges = 0
for _, p in room.holder:GetDescendants() do
	if not p:GetAttribute("Bridge") then continue end
	assert(p.CanCollide and p:GetAttribute("Floor") and p:GetAttribute("Island"))
	local found, ends = false, 0
	for _, a in room.islands do
		local x, z, half = p.CFrame.Position.X, p.CFrame.Position.Z, p.Size.X / 2
		if a.z0 < z and z < a.z1 then
			if math.abs(a.x0 - x + half) < .01 and math.abs(a.x1 - x - half) < .01 then found = true end
			if math.abs(a.x1 - x + half) < .01 or math.abs(a.x0 - x - half) < .01 then ends += 1 end
		end
	end
	assert(found and ends == 2, "bridge must register for navigation and meet both islands")
	bridges += 1
end
assert(bridges >= 2)
parent:Destroy()
print("Dungeon terraces, flanking routes and void crossings passed")
