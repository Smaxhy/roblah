--[[
	HOW TO PLAY: six pictures, each with one line (docs/GUI.md). One at a time: the place it happens
	in with you standing in it, what you press there drawn as it looks in the game, and the line.
	NEXT and BACK, or the bars under the picture (they go to any of the six). The long pages are the
	Guide's (UI/Guide).
		HowTo.open(ctx, layer)
	Opened by the title's Guide, the life's More and Settings.
]]
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Sheets = require(script.Parent:WaitForChild("Sheets"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local Motion = require(script.Parent:WaitForChild("Motion"))

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

-- ── what you press, as it looks in the game: small, in a row over the picture's foot ──
-- (the player's own keys; none on a touch screen)
local function keyOf(action: string): string?
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return nil
	end
	local ok, k = pcall(function()
		return (require(script.Parent.Parent:WaitForChild("Binds")) :: any).label(action)
	end)
	return if ok and type(k) == "string" and k ~= "?" and k ~= "" then k else nil
end
local function plate(row: any, order: number, text: string, o: any?): any
	local p = o or {}
	return new("TextLabel", {
		Name = "Plate", BackgroundColor3 = p.color or C.panel, BackgroundTransparency = if p.color then 0 else 0.08, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(p.width or 0, p.height or 36),
		Text = text, FontFace = F.display, TextSize = p.size or 14, TextColor3 = p.ink or C.text, LayoutOrder = order, ZIndex = 8, Parent = row,
	}, { Kit.corner(8), Kit.padding(0, 12, 0, 12), Kit.stroke(p.edge or C.strokeHi, 1, if p.edge then 0.2 else 0.6) })
end
-- (a button of the city's, with its key)
local function pressed(row: any, order: number, text: string, action: string)
	local k = keyOf(action)
	plate(row, order, if k then text .. "  [" .. k .. "]" else text)
end

-- a monster in the picture, right in front of you
local function foeIn(art: Instance, kind: string)
	local vf = art:FindFirstChild("SceneArt", true)
	local world = vf and vf:FindFirstChildOfClass("WorldModel")
	if not world then
		return
	end
	local Monsters = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Monsters")) :: any
	local m = Monsters.build(kind)
	local box, size = m:GetBoundingBox()
	local floor = tonumber(vf:GetAttribute("FloorY")) or 0
	local up = m:GetPivot().Position.Y - (box.Position.Y - size.Y / 2)
	m:PivotTo(CFrame.lookAt(Vector3.new(3.1, floor + up, 1.2), Vector3.new(-2.4, floor + up, 3.4)))
	m.Name = "Foe"
	m.Parent = world
end

local HowTo = {}
HowTo.CARDS = {
	{ icon = "tab.you", scene = "home", title = "Live your life", text = "+1 YEAR moves you on a year. Things happen, and you choose what to do about them.", show = function(row)
		plate(row, 1, "AGE 11")
		plate(row, 2, "+1 YEAR", { color = C.accentHi, ink = C.panel, size = 17, height = 42 })
		plate(row, 3, "AGE 12")
	end },
	{ icon = "tab.ranks", scene = "hunter_plaza", title = "Get your license", text = "At 12 you get your Hunter license: a rank from E to S, and a class.", show = function(row)
		for i, letter in Theme.rankLetters do
			if i <= 6 then
				local tone = Theme.rankColor(letter)
				plate(row, i, letter, { width = 38, height = 38, size = 17, ink = tone, edge = tone })
			end
		end
	end },
	{ icon = "act.map", scene = "street", title = "Walk the city", text = "ENTER CITY to walk it. MAP shows the way. MY LIFE takes you home, any time.", show = function(row)
		pressed(row, 1, "MAP", "map")
		pressed(row, 2, "MY LIFE", "life")
	end },
	{ icon = "misc.fight", scene = "gate_street", title = "Clear Gates", text = "A Gate has rooms and a boss. Pick your rank or lower. Bring friends for the hard ones.", show = function(row)
		for i, r in { 1, 2, 3 } do
			local b = HunterUi.gateBadge(r, nil, 46)
			b.LayoutOrder = i
			b.ZIndex = 8
			b.Parent = row
			Kit.raise(b, 7)
		end
	end },
	{ icon = "act.shield", scene = "gate_cave", foe = "goblin", title = "Fight in strings", text = "Mix light and heavy hits. Skills cost MP. Dash out of the red marks on the floor.", show = function(row)
		local touch = keyOf("dash") == nil
		plate(row, 1, if touch then "ATTACK" else "LEFT CLICK")
		plate(row, 2, if touch then "HEAVY" else "RIGHT CLICK", { ink = C.accentHi })
		pressed(row, 3, "DASH", "dash") -- (the name its button has in the fight)
	end },
	{ icon = "act.gym", scene = "hunter_training", title = "Get stronger", text = "Gates give levels, points and gear. Spend points in Class and skills. The Forge makes weapons better.", show = function(row)
		plate(row, 1, "+1 LEVEL")
		plate(row, 2, "+1 POINT", { ink = C.accentHi })
		plate(row, 3, "GEAR", { ink = Theme.rankColor("A") })
	end },
}

function HowTo.open(ctx: any, layer: Instance): any
	local sheet = Sheets.open(layer, "How to play", nil, { center = true })
	local content = sheet.content
	local tall = 236
	pcall(function()
		local all = (layer:FindFirstAncestorOfClass("ScreenGui") :: any).AbsoluteSize
		tall = if all.X >= 700 then 252 else math.clamp(math.floor(all.Y * 0.75) - 388, 130, 236)
	end)
	local at = 0
	local go: (number) -> ()
	local picture = new("Frame", { Name = "Picture", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, ClipsDescendants = true, Size = UDim2.new(1, 0, 0, tall), LayoutOrder = 1, ZIndex = 2, Parent = content }, { Kit.corner(10) })
	local bars = new("Frame", { Name = "Bars", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 2, ZIndex = 2, Parent = content }, {
		new("UIGridLayout", { CellSize = UDim2.new(1 / 6, -7, 1, 0), CellPadding = UDim2.fromOffset(6, 0), FillDirectionMaxCells = 6, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local marks = {}
	for i in HowTo.CARDS do
		local b = new("TextButton", { Name = "Card" .. i, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 3, Parent = bars })
		marks[i] = new("Frame", { Name = "Mark", BackgroundColor3 = C.strokeHi, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 4), ZIndex = 3, Parent = b }, { Kit.corner(3) })
		b.Activated:Connect(function()
			go(i)
		end)
	end
	local words = new("Frame", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 92), LayoutOrder = 3, ZIndex = 2, Parent = content })
	local title = new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 28), Text = "", FontFace = F.title, TextSize = 22, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = words })
	local count = new("TextLabel", { Name = "Count", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(60, 28), Text = "", FontFace = F.displayMed, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = words })
	local line = new("TextLabel", { Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 58), Text = "", FontFace = F.uiMedium, TextSize = 14, LineHeight = 1.15, TextColor3 = C.sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Parent = words })
	local foot = new("Frame", { Name = "Steps", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = 4, ZIndex = 2, Parent = content })
	local back = Kit.button({ name = "HowToBack", text = "Back", style = "secondary", size = UDim2.new(0.36, -5, 1, 0), zIndex = 3, parent = foot, onClick = function()
		go(at - 1)
	end })
	local next_
	next_ = Kit.button({ name = "HowToNext", text = "Next", style = "primary", size = UDim2.new(0.64, -5, 1, 0), position = UDim2.new(0.36, 5, 0, 0), zIndex = 3, parent = foot, onClick = function()
		if at >= #HowTo.CARDS then
			sheet.close()
		else
			go(at + 1)
		end
	end })
	function go(n: number)
		n = math.clamp(n, 1, #HowTo.CARDS)
		if n == at then
			return
		end
		at = n
		local card = HowTo.CARDS[n]
		for i, m in marks do
			m.BackgroundColor3 = if i <= n then C.accentHi else C.strokeHi
			m.BackgroundTransparency = if i <= n then 0 else 0.4
		end
		title.Text, line.Text = card.title, card.text
		count.Text = string.format("%d of %d", n, #HowTo.CARDS)
		back.Visible = n > 1
		next_.Size = if n > 1 then UDim2.new(0.64, -5, 1, 0) else UDim2.fromScale(1, 1)
		next_.Position = if n > 1 then UDim2.new(0.36, 5, 0, 0) else UDim2.new()
		next_.Text = string.upper(if n == #HowTo.CARDS then "Got it" else "Next")
		-- (one place at a time is built, and the last one goes)
		for _, c in picture:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local art = new("Frame", { Name = "Art", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = picture })
		-- (on a phone as well: one still picture, as an event's card has. There it was a sign on a blue plate)
		local drawn = pcall(function()
			require(script.Parent.Parent:WaitForChild("SceneArt") :: any).draw(art, card.scene, 7, {})
		end)
		if drawn and card.foe then
			pcall(foeIn, art, card.foe)
		end
		if not drawn then
			local icon = Emblem.make(card.icon, 72, C.accentHi)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.4)
			icon.Parent = art
			Kit.raise(icon, 3)
		end
		new("Frame", { Name = "Foot", BackgroundColor3 = C.panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0.5, 0), ZIndex = 6, Parent = picture }, {
			Kit.corner(10),
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) }) }),
		})
		local row = new("Frame", { Name = "Presses", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -14), Size = UDim2.new(1, 0, 0, 48), ZIndex = 7, Parent = picture }, {
			Kit.list(8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
		})
		pcall(card.show, row)
		pcall(Motion.enter, row, 0.94)
	end
	go(1)
	-- (every key on one page: UI/AllKeys)
	Kit.button({ name = "HowToKeys", text = if keyOf("dash") then "All keys" else "All buttons", icon = "act.gamepad", style = "secondary", size = UDim2.new(1, 0, 0, 44), order = 5, zIndex = 2, parent = content, onClick = function()
		local g = layer:FindFirstAncestorOfClass("ScreenGui")
		sheet.close()
		task.delay(0.25, function()
			(require(script.Parent:WaitForChild("AllKeys")) :: any).open(g :: any, { change = if ctx and ctx.actions then function()
				(require(script.Parent:WaitForChild("Settings")) :: any).openControls(ctx, layer)
			end else nil })
		end)
	end })
	if ctx and ctx.actions and ctx.actions.openGuide then
		Kit.button({ name = "FullGuide", text = "The full guide", style = "ghost", size = UDim2.new(1, 0, 0, 40), order = 6, zIndex = 2, parent = content, onClick = function()
			sheet.close()
			task.delay(0.25, ctx.actions.openGuide)
		end })
	end
	return sheet
end

return HowTo
