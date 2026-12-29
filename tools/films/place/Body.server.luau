-- The film is made for the blocky body (R6). Your own avatar is put into one; if that can't be done here, you keep the body you have.
local Players = game:GetService("Players")
local function blocky(player: Player, character: Model)
	local hum = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum or hum.RigType == Enum.HumanoidRigType.R6 or character:GetAttribute("Blocky") then
		return
	end
	local ok, model = pcall(function()
		return (Players :: any):CreateHumanoidModelFromDescriptionAsync(hum:GetAppliedDescription(), Enum.HumanoidRigType.R6)
	end)
	if not ok or not model or player.Character ~= character then
		return
	end
	model.Name = player.Name
	model:SetAttribute("Blocky", true)
	model:PivotTo(character:GetPivot())
	-- (the walk that belongs to it comes from Roblox, with the body)
	player.Character = model
	model.Parent = workspace
	character:Destroy()
end
local function join(player: Player)
	player.CharacterAppearanceLoaded:Connect(function(character)
		blocky(player, character)
	end)
	if player.Character and player:HasAppearanceLoaded() then
		blocky(player, player.Character)
	end
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end
