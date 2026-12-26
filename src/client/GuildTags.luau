--[[
	THE GUILD OVER A HUNTER'S HEAD (BitLeveling, client): the logo and the name of their guild,
	small. A player's sits above the name Roblox writes, from the player's attributes (GuildName,
	GuildLogo: server/HunterLive/Residences sets them, the name already through Roblox's filter).
	A guild's own people (server/HunterLive/GuildFolk) have their name as well: the body carries the
	tag "GuildFolk" and GuildPerson, GuildLine ("Skyforge · B") and GuildLogo.

		GuildTags.start()
		GuildTags.dress(player) -> BillboardGui?      (tests)
		GuildTags.person(model) -> BillboardGui?      (tests)
]]

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local GuildLogo = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme")) :: any

local GuildTags = {}
local NAME = "GuildTag"
local FOLK = "GuildFolk"

local function low(): boolean
	return Players.LocalPlayer ~= nil and Players.LocalPlayer:GetAttribute("Graphics") == "low"
end

-- the sign itself: a name if there is one, and under it the logo and the guild's words, side by side
local function sign(head: Instance, logo: any, words: string, name: string?, nameColor: Color3?, far: number, up: number): BillboardGui
	local old = head:FindFirstChild(NAME)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = NAME
	gui.Size = UDim2.fromOffset(180, if name then 40 else 22)
	gui.StudsOffset = Vector3.new(0, up, 0)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.MaxDistance = far
	gui.LightInfluence = 0
	local function text(what: string, value: string, size: number, color: Color3, parent: Instance): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = what
		t.BackgroundTransparency = 1
		t.Text = value
		t.FontFace = Theme.fonts.uiBold
		t.TextSize = size
		t.TextColor3 = color
		t.TextStrokeTransparency = 0.45
		t.Parent = parent
		return t
	end
	if name then
		text("Person", name, 14, nameColor or Theme.colors.text, gui).Size = UDim2.new(1, 0, 0, 18)
	end
	-- (the two side by side in the middle: the words as wide as they are)
	local line = Instance.new("Frame")
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromOffset(0, if name then 18 else 0)
	line.Size = UDim2.new(1, 0, 0, 22)
	line.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 5)
	list.Parent = line
	if logo ~= nil then
		GuildLogo.draw(line, logo, { size = if name then 20 else 22, order = 1 })
	end
	local w = text("Name", words, 13, Theme.colors.text, line)
	w.AutomaticSize = Enum.AutomaticSize.X
	w.Size = UDim2.fromOffset(0, 22)
	w.LayoutOrder = 2
	gui.Parent = head
	return gui
end

function GuildTags.dress(player: Player): BillboardGui?
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head then
		return nil
	end
	local name, logo = player:GetAttribute("GuildName"), player:GetAttribute("GuildLogo")
	if type(name) ~= "string" or name == "" then
		local old = head:FindFirstChild(NAME)
		if old then
			old:Destroy()
		end
		return nil
	end
	return sign(head, logo, name, nil, nil, if low() then 30 else 50, 2.7)
end

-- (one who is against you in a war has their name in red, like their side of the score)
function GuildTags.person(model: Instance): BillboardGui?
	local head = model:FindFirstChild("Head")
	local line = model:GetAttribute("GuildLine")
	if not head or type(line) ~= "string" then
		return nil
	end
	local name = model:GetAttribute("GuildPerson")
	return sign(head, model:GetAttribute("GuildLogo"), line, if type(name) == "string" then name else nil, if model:GetAttribute("Hostile") then Theme.tint.red else nil, if low() then 40 else 70, 2.5)
end

local started = false
function GuildTags.start()
	if started then
		return
	end
	started = true
	local me = Players.LocalPlayer
	local function meet(model: Instance)
		-- (a head can come a moment after its body)
		if model:WaitForChild("Head", 10) then
			GuildTags.person(model)
		end
	end
	CollectionService:GetInstanceAddedSignal(FOLK):Connect(function(model)
		task.spawn(meet, model)
	end)
	for _, model in CollectionService:GetTagged(FOLK) do
		task.spawn(meet, model)
	end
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
