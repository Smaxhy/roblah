--[[
	HOW TO PLAY: six short cards (docs/GUI.md). The long pages are the Guide's (UI/Guide).
		HowTo.open(ctx, layer)
	Opened by the title's Guide, the life's More and Settings.
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Sheets = require(script.Parent:WaitForChild("Sheets"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local HowTo = {}
HowTo.CARDS = {
	{ icon = "tab.you", title = "Live your life", text = "+1 YEAR moves you on a year. Things happen, and you choose what to do about them." },
	{ icon = "tab.ranks", title = "Get your licence", text = "At 12 you take the Hunter exam. It gives you a rank from E to S and a class." },
	{ icon = "act.map", title = "Walk the city", text = "ENTER CITY to walk it. MAP shows the way. MY LIFE takes you home, any time." },
	{ icon = "misc.fight", title = "Clear Gates", text = "A Gate has rooms and a boss. Pick your rank or lower. Bring friends for the hard ones." },
	{ icon = "act.shield", title = "Fight in strings", text = "Mix light and heavy hits. Skills cost MP. Roll out of the red marks on the floor." },
	{ icon = "act.gym", title = "Get stronger", text = "Gates give levels, points and gear. Spend points in Class and skills. Make weapons better at the Forge." },
}

function HowTo.open(ctx: any, layer: Instance): any
	local sheet = Sheets.open(layer, "How to play", nil, { center = true })
	local content = sheet.content
	local wide = false
	pcall(function()
		wide = (layer:FindFirstAncestorOfClass("ScreenGui") :: any).AbsoluteSize.X >= 700
	end)
	local grid = new("Frame", { Name = "HowTo", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = 2, Parent = content }, {
		new("UIGridLayout", { CellSize = if wide then UDim2.new(0.5, -6, 0, 128) else UDim2.new(1, 0, 0, 92), CellPadding = UDim2.fromOffset(12, if wide then 12 else 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, c in HowTo.CARDS do
		local card = new("Frame", { Name = "Card" .. i, BackgroundColor3 = C.panelHi, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 2, Parent = grid }, { Kit.corner(10) })
		local icon = Emblem.make(c.icon, 28, C.accentHi)
		icon.Position = UDim2.fromOffset(16, 16)
		icon.Parent = card
		Kit.raise(icon, 3)
		new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(60, 14), Size = UDim2.new(1, -72, 0, 20), Text = i .. ". " .. c.title, FontFace = F.title, TextSize = 17, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = card })
		new("TextLabel", { Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(60, 38), Size = UDim2.new(1, -72, 1, -46), Text = c.text, FontFace = F.uiMedium, TextSize = if wide then 14 else 13, TextColor3 = C.sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Parent = card })
	end
	if ctx and ctx.actions and ctx.actions.openGuide then
		Kit.button({ name = "FullGuide", text = "The full guide", style = "secondary", size = UDim2.new(1, 0, 0, 44), order = 2, zIndex = 2, parent = content, onClick = function()
			sheet.close()
			task.delay(0.25, ctx.actions.openGuide)
		end })
	end
	return sheet
end

return HowTo
