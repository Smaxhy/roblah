--[[
	STARTS THE FILMS in a place of their own:
		G   six wings, six living lands (18.5 seconds)
		V   a volcano is born out of the sea (15.5 seconds)
		1 2 3   how much detail: little, middle, much (else it is measured on your computer)
		X   stop
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Films = require(ReplicatedStorage:WaitForChild("Films"))

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.ZIndexBehavior = "FilmMenu", false, Enum.ZIndexBehavior.Sibling
local panel = Instance.new("Frame")
panel.AnchorPoint, panel.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -24)
panel.AutomaticSize, panel.BackgroundColor3, panel.BackgroundTransparency = Enum.AutomaticSize.XY, Color3.fromRGB(16, 24, 44), 0.12
panel.Parent = gui
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0, 10)
round.Parent = panel
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 14), UDim.new(0, 14), UDim.new(0, 12), UDim.new(0, 12)
pad.Parent = panel
local list = Instance.new("UIListLayout")
list.Padding, list.HorizontalAlignment, list.SortOrder = UDim.new(0, 8), Enum.HorizontalAlignment.Center, Enum.SortOrder.LayoutOrder
list.Parent = panel
local line = Instance.new("TextLabel")
line.BackgroundTransparency, line.AutomaticSize, line.Font, line.TextSize = 1, Enum.AutomaticSize.XY, Enum.Font.GothamMedium, 16
line.TextColor3, line.LayoutOrder = Color3.fromRGB(226, 234, 250), 1
line.Parent = panel
local row = Instance.new("Frame")
row.BackgroundTransparency, row.AutomaticSize, row.LayoutOrder = 1, Enum.AutomaticSize.XY, 2
row.Parent = panel
local across = Instance.new("UIListLayout")
across.FillDirection, across.Padding, across.SortOrder = Enum.FillDirection.Horizontal, UDim.new(0, 8), Enum.SortOrder.LayoutOrder
across.Parent = row
gui.Parent = player:WaitForChild("PlayerGui")

local LEVEL = { "low", "mid", "high" }
local SAY = { low = "little", mid = "middle", high = "much" }
local tier: string? = nil
local function idle()
	line.Text = "Detail: " .. (if tier then SAY[tier] else "measured on your computer") .. "   (keys 1, 2, 3)"
end
idle()

local function hideAll(): () -> ()
	local was: { [any]: boolean } = {}
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") then
			was[g] = g.Enabled
			g.Enabled = false
		end
	end
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	local controls: any = nil
	pcall(function()
		controls = require(player.PlayerScripts:WaitForChild("PlayerModule", 2)):GetControls()
		controls:Disable()
	end)
	return function()
		for g, on in was do
			g.Enabled = on
		end
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
		end)
		if controls then
			controls:Enable()
		end
	end
end

local function play(name: string)
	if Films.playing then
		return
	end
	local ok = Films.play(name, {
		tier = tier,
		hud = hideAll,
		say = function(k: number)
			line.Text = string.format("Building it: %d %%", math.floor(k * 100))
		end,
	})
	local last = Films.last
	if not ok then
		line.Text = "It stopped. The Output window says why."
	elseif last then
		line.Text = string.format("Detail: %s, %d pictures a second. Again?", SAY[last.tier], math.floor(1 / math.max(last.frame, 0.001) + 0.5))
		if last.report.standIns > 0 then
			line.Text ..= "\nSome shapes were simplified: turn on Game Settings > Security > Allow Mesh / Image APIs."
		end
	end
end

local KEYS = { [Enum.KeyCode.G] = "sixwings", [Enum.KeyCode.V] = "volcano" }
for i, b in { { "sixwings", "G   Six wings" }, { "volcano", "V   Volcano" } } do
	if Films.has(b[1]) then
		local button = Instance.new("TextButton")
		button.AutoButtonColor, button.LayoutOrder = true, i
		button.Size, button.BackgroundColor3 = UDim2.fromOffset(170, 44), Color3.fromRGB(38, 92, 190)
		button.Font, button.TextSize, button.TextColor3, button.Text = Enum.Font.GothamBold, 16, Color3.new(1, 1, 1), b[2]
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = button
		button.Activated:Connect(function()
			play(b[1])
		end)
		button.Parent = row
	end
end
UserInputService.InputBegan:Connect(function(input, typing)
	if typing then
		return
	end
	local key = input.KeyCode
	if KEYS[key] then
		play(KEYS[key])
	elseif key == Enum.KeyCode.X then
		Films.stop()
	else
		local i = ({ [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 } :: any)[key]
		if i and not Films.playing then
			tier = LEVEL[i]
			idle()
		end
	end
end)
