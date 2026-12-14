local o = { "[BitLeveling] studio check" }
local function add(k, v) table.insert(o, "  " .. k .. ": " .. tostring(v)) end
add("studio version", version())
add("place published", if game.PlaceId ~= 0 then "yes (place " .. game.PlaceId .. ")" else "NO - File > Publish to Roblox first")
local okMesh, errMesh = pcall(function() game:GetService("AssetService"):CreateEditableMesh():Destroy() end)
add("mesh API", if okMesh then "works" else "BLOCKED - " .. tostring(errMesh))
local RS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage")
local function n(x) return if x then #x:GetChildren() else "none" end
add("ServerStorage.MeshIds", n(SS:FindFirstChild("MeshIds")))
add("ReplicatedStorage.BitLevelingMeshKit", n(RS:FindFirstChild("BitLevelingMeshKit")))
add("ReplicatedStorage.BitLevelingWorldKit", n(RS:FindFirstChild("BitLevelingWorldKit")))
local kit = game:GetService("ServerScriptService"):FindFirstChild("LifeSimKit")
local mod = kit and kit:FindFirstChild("Shared") and kit.Shared:FindFirstChild("Hunter") and kit.Shared.Hunter:FindFirstChild("MeshIds")
if mod then
	local okIds, ids = pcall(require, mod:Clone())
	local a, b = 0, 0
	if okIds and type(ids) == "table" then
		for _ in ids.kit or {} do a += 1 end
		for _ in ids.world or {} do b += 1 end
	end
	add("mesh ids in game code", if okIds then a .. " kit, " .. b .. " world" else "error " .. tostring(ids))
else
	add("mesh ids in game code", "module not found (is this the BitLeveling place?)")
end
add("HttpService on", game:GetService("HttpService").HttpEnabled)
print(table.concat(o, "\n"))
