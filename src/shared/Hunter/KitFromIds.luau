--[[
	THE KITS, BACK FROM THEIR IDS (BitLeveling, server). When the Blender kits' meshes have been
	published from Studio (the plugin's MeshImport), Hunter/MeshIds lists every mesh's asset id.
	At start the server makes a MeshPart for each (AssetService:CreateMeshPartAsync) and puts them
	in ReplicatedStorage where Hunter/MeshLibrary and Hunter/WorldKit look:
		kit    ->  BitLevelingMeshKit      world  ->  BitLevelingWorldKit
	A kit already in the place (saved there by the plugin) is left as it is. Nothing listed:
	nothing happens, and the game is built from parts.

		KitFromIds.ensure(kitName, opts?) -> made, failed    (yields; opts.ids, opts.assets, opts.storage for tests)
]]

local MeshTry: any = require(script.Parent:WaitForChild("MeshTry"))

local KitFromIds = {}

KitFromIds.KITS = {
	kit = "BitLevelingMeshKit",
	world = "BitLevelingWorldKit",
}

local AT_ONCE = 8

local function meshPart(AssetService: any, id: number): any
	local uri = "rbxassetid://" .. id
	local opts = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	local ok, part = pcall(function()
		return AssetService:CreateMeshPartAsync(Content.fromUri(uri), opts)
	end)
	if not ok or not part then
		ok, part = pcall(function()
			return AssetService:CreateMeshPartAsync(uri, opts)
		end)
	end
	return if ok then MeshTry.both(part) else nil
end

function KitFromIds.ensure(kitName: string, opts: any?): (number, number)
	opts = opts or {}
	local containerName = KitFromIds.KITS[kitName]
	if not containerName then
		return 0, 0
	end
	local ids = opts.ids
	if not ids then
		local ok, all = pcall(function()
			return require(script.Parent:WaitForChild("MeshIds", 2) :: ModuleScript)
		end)
		ids = ok and type(all) == "table" and all[kitName] or nil
	end
	if type(ids) ~= "table" or next(ids) == nil then
		return 0, 0
	end
	local rs = opts.storage or game:GetService("ReplicatedStorage")
	if rs:FindFirstChild(containerName) then
		return 0, 0
	end
	local AssetService = opts.assets or game:GetService("AssetService")
	local kit = Instance.new("Model")
	kit.Name = containerName
	local names = {}
	for name, id in ids do
		if type(id) == "number" and id > 0 then
			table.insert(names, name)
		end
	end
	table.sort(names)
	local made, failed, running = 0, 0, 0
	local function one(name: string)
		local part = meshPart(AssetService, ids[name])
		if part then
			part.Name = name
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part:SetAttribute("MeshAsset", ids[name])
			part.Parent = kit
			made += 1
		else
			failed += 1
		end
		running -= 1
	end
	-- a few at a time (each is a request to Roblox)
	for _, name in names do
		while running >= AT_ONCE do
			task.wait()
		end
		running += 1
		task.spawn(one, name)
	end
	while running > 0 do
		task.wait()
	end
	if made > 0 and not rs:FindFirstChild(containerName) then
		kit.Parent = rs
	else
		kit:Destroy()
	end
	if failed > 0 then
		warn(string.format("[BitLeveling] %s kit: %d of %d meshes couldn't be made from their ids", kitName, failed, #names))
	end
	return made, failed
end

return KitFromIds
