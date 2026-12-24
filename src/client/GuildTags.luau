--[[
	THE GUILD OVER A HUNTER'S HEAD (BitLeveling, client): the logo and the name of their guild,
	small, above the name Roblox writes. Read from the player's attributes (GuildName, GuildLogo:
	server/HunterLive/Residences sets them, the name already through Roblox's filter).

		GuildTags.start()
		GuildTags.dress(player) -> BillboardGui?      (tests)
]]

local Players = game:GetService("Players")
local GuildLogo = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme")) :: any

local GuildTags = {}
local NAME = "GuildTag"

function GuildTags.dress(player: Player): BillboardGui?
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head then
		return nil
	end
	local old = head:FindFirstChild(NAME)
	if old then
		old:Destroy()
	end
	local name, logo = player:GetAttribute("GuildName"), player:GetAttribute("GuildLogo")
	if type(name) ~= "string" or name == "" then
		return nil
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = NAME
	gui.Size = UDim2.fromOffset(180, 22)
	gui.StudsOffset = Vector3.new(0, 2.7, 0)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.MaxDistance = if Players.LocalPlayer and Players.LocalPlayer:GetAttribute("Graphics") == "low" then 30 else 50
	gui.LightInfluence = 0
	-- (the two side by side in the middle: the words as wide as they are)
	local line = Instance.new("Frame")
	line.BackgroundTransparency = 1
	line.Size = UDim2.fromScale(1, 1)
	line.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 5)
	list.Parent = line
	GuildLogo.draw(line, logo, { size = 22, order = 1 })
	local words = Instance.new("TextLabel")
	words.Name = "Name"
	words.BackgroundTransparency = 1
	words.AutomaticSize = Enum.AutomaticSize.X
	words.Size = UDim2.fromOffset(0, 22)
	words.LayoutOrder = 2
	words.Text = name
	words.FontFace = Theme.fonts.uiBold
	words.TextSize = 13
	words.TextColor3 = Theme.colors.text
	words.TextStrokeTransparency = 0.45
	words.Parent = line
	gui.Parent = head
	return gui
end

local started = false
function GuildTags.start()
	if started then
		return
	end
	started = true
	local me = Players.LocalPlayer
	local function watch(player: Player)
		if player == me then
			return
		end
		local function again()
			task.defer(GuildTags.dress, player)
		end
		for _, key in { "GuildName", "GuildLogo" } do
			player:GetAttributeChangedSignal(key):Connect(again)
		end
		player.CharacterAdded:Connect(function(character)
			-- (a head can come a moment after its body)
			character:WaitForChild("Head", 10)
			GuildTags.dress(player)
		end)
		again()
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
end

return GuildTags
