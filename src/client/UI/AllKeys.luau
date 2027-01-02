--[[
	ALL THE KEYS, ON ONE PAGE (BitLeveling, client). What to press for what, in the order you need it: fight, move, your
	pages. The player's own keys (client/Binds), so a changed key shows as it is. Three tabs: keyboard, controller, touch;
	it opens on the one in your hands. The owner: "explain it more that yo ugotta press K and L and stuff".

		AllKeys.open(gui, { kind?, change? })   kind: "keys" | "pad" | "touch" (nil: what is used now)
		                                        change: fn, the sheet where keys are changed (UI/Settings)
		AllKeys.close()   AllKeys.toggle(gui, o)
		AllKeys.label(action, kind?) -> string?  the short word for one action's button: "K", "LT+X"; nil where it
		                                        has none (a touch screen's buttons have their names on them)

	Opened by F1, the city menu, the fight menu, How to play and Settings.
]]
local UserInputService = game:GetService("UserInputService")
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local PressSign = require(script.Parent:WaitForChild("PressSign"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local AllKeys = {}

-- a controller's buttons (client/CombatInput reads them)
AllKeys.PAD = {
	attack = "RB", heavy = "RT", dash = "B", dodge = "LT+A", block = "LB", lock = "R3", potion = "D-UP", sprint = "L3", jump = "A",
	skillQ = "LT+X", skillE = "LT+Y", skillR = "LT+B", skillT = "LT+RB", skillG = "LT+RT",
	form = "LT+UP", mount = "LT+LEFT", strings = "LT+DOWN", life = "LT+RIGHT", raise = "LT+L3", heir = "LT+R3",
	menu = "D-RIGHT", progress = "SELECT", interact = "X",
}

-- { action, name, what it is for, the touch button's own name }
-- ("do": not an action of client/Binds, but a fixed one: the mouse, walking)
AllKeys.GROUPS = {
	{ id = "fight", title = "Fight", rows = {
		{ "attack", "Hit", "Press again for the next blow.", "ATTACK" },
		{ "heavy", "Heavy hit", "Slower, and much harder.", "HEAVY" },
		{ "dash", "Dash", "Out of the red marks.", "DASH" },
		{ "dodge", "Roll", "Nothing hits you mid-roll.", nil },
		{ "block", "Block", "Hold it. Let go to hit.", "BLOCK" },
		{ "potion", "Potion", "Some Health back, at once.", "POTION" },
		{ "lock", "Lock on", "The camera stays on one foe.", "LOCK" },
		{ "skills", "Your skills", "They cost MP.", "ROUND ONES" },
		{ "skillG", "Ultimate", "Your biggest move.", "THE BIG ONE" },
		{ "form", "Awakened form", "From S rank, with a full bar.", "FORM" },
		{ "raise", "Raise the fallen", "Gravecallers only.", "RAISE" },
	} },
	{ id = "pages", title = "Your pages", rows = {
		{ "bag", "Bag and gear", "Put on a weapon or armor.", "GEAR" },
		{ "loadout", "Moves", "Pick which skill is on which button.", "SKILLS" },
		{ "progress", "Level and skill tree", "Spend your skill points.", "MENU" },
		{ "upgrade", "Class and rank up", "Your class, and its next trial.", "MENU" },
		{ "map", "Map", "Gates, shops, taxi, home.", "MAP" },
		{ "menu", "Menu", "Everything in one place.", "MENU" },
		{ "life", "My life", "Out of the city, back to your years.", "FACE" },
		{ "help", "This page", "All the keys.", "MENU" },
	} },
	{ id = "move", title = "Get around", rows = {
		{ "walk", "Walk", nil, "LEFT THUMB" },
		{ "jump", "Jump", nil, "JUMP" },
		{ "sprint", "Run", "Hold it.", "RUN" },
		{ "interact", "Talk, open, pick up", "When it shows over something.", "TAP IT" },
		{ "mount", "Your ride", "On your best one, or off it.", "RIDE" },
		{ "fly", "Fly, or your beast", "A Mage flies. Others call a beast.", "FLY" },
		{ "shiftlock", "Shift lock", "You face where you look.", nil },
	} },
}
local MENU = { bag = true, loadout = true, upgrade = true, map = true, help = true }
local FIXED = { attack = "LEFT CLICK", heavy = "RIGHT CLICK", walk = "W A S D", jump = "SPACE" }

local function binds(): any
	local ok, B = pcall(function()
		return require(script.Parent.Parent:WaitForChild("Binds")) :: any
	end)
	return if ok then B else nil
end
-- what is in the player's hands now
function AllKeys.kind(): string
	local ok, k = pcall(function()
		return (require(script.Parent.Parent:WaitForChild("CombatInput")) :: any).kind()
	end)
	if ok and (k == "pad" or k == "touch") then
		return k
	end
	return if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"
end
function AllKeys.label(action: string, kind: string?): string?
	local k = kind or AllKeys.kind()
	if k == "touch" then
		return nil
	elseif k == "pad" then
		return AllKeys.PAD[action]
	elseif FIXED[action] then
		return FIXED[action]
	end
	local B = binds()
	local ok, word = pcall(function()
		return B.label(action)
	end)
	return if ok and type(word) == "string" and word ~= "" and word ~= "?" then word else nil
end

local open: any = nil
function AllKeys.close()
	if open then
		local f = open
		open = nil
		pcall(function()
			local s = f.Parent and f.Parent:FindFirstChild("AllKeysScrim")
			if s then
				s:Destroy()
			end
			f:Destroy()
		end)
	end
end
function AllKeys.isOpen(): boolean
	return open ~= nil and open.Parent ~= nil
end

local function caps(row: any, e: any, kind: string, z: number): boolean
	local at = new("Frame", { Name = "Caps", BackgroundTransparency = 1, Size = UDim2.new(0, 112, 1, 0), ZIndex = z, Parent = row }, {
		Kit.list(4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
	})
	local function cap(text: string, order: number)
		new("TextLabel", { Name = "Key", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 28), LayoutOrder = order, Text = text, FontFace = F.display, TextSize = if #text > 8 then Theme.type.small else Theme.type.label, TextColor3 = C.text, ZIndex = z + 1, Parent = at }, { Kit.corner(Theme.radius.tag), Kit.padding(0, 9, 0, 9), Kit.stroke(C.accentHi, 1, 0.45) })
	end
	local id = e[1]
	if kind == "touch" then
		if not e[4] then
			return false
		end
		cap(e[4], 1)
	elseif (id == "attack" or id == "heavy") and kind == "keys" then
		PressSign.make(if id == "attack" then "L" else "H", "keys", { height = 30, order = 1, z = z + 1, parent = at })
	elseif id == "skills" then
		if kind == "pad" then
			cap("LT + X Y B", 1)
		else
			for i, a in { "skillQ", "skillE", "skillR", "skillT" } do
				local w = AllKeys.label(a, kind)
				if w then
					cap(w, i)
				end
			end
			for _, k in at:GetChildren() do
				local p = k:FindFirstChildOfClass("UIPadding")
				if p then
					p.PaddingLeft, p.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
				end
			end
		end
	elseif id == "walk" and kind == "pad" then
		cap("LEFT STICK", 1)
	elseif id == "interact" and kind == "pad" then
		cap("AS SHOWN", 1)
	else
		local w = AllKeys.label(id, kind)
		if not w and kind == "pad" and MENU[id] then
			w = "MENU" -- (no button of its own on a controller: it is in the menu)
		end
		if not w then
			return false
		end
		cap(w, 1)
	end
	return true
end

function AllKeys.open(gui: Instance, o: any?)
	AllKeys.close()
	local opts = o or {}
	local m = HunterUi.modal(gui, { name = "AllKeys", title = "All keys", maxSize = Vector2.new(900, 720), zIndex = opts.zIndex or 96, onClose = AllKeys.close })
	open = m.frame
	local body = m.body
	local kind = opts.kind or AllKeys.kind()
	local function draw()
		for _, c in body:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		m.sub.Text = if kind == "touch" then "Every button has its name on it. This is what they do." elseif kind == "pad" then "LT+X means: hold LT, then press X." else "Not sure what to press? It is all here."
		local width = Kit.sizeOf(body).X
		local cols = if width >= 620 then 2 else 1
		local order = 0
		for _, g in AllKeys.GROUPS do
			order += 1
			Kit.section(body, g.title, order)
			order += 1
			local z = body.ZIndex + 1
			local grid = new("Frame", { Name = "Keys_" .. g.id, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = order, ZIndex = z, Parent = body }, {
				new("UIGridLayout", { CellSize = UDim2.new(1 / cols, if cols > 1 then -4 else 0, 0, 48), CellPadding = UDim2.fromOffset(8, 6), FillDirectionMaxCells = cols, SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			for i, e in g.rows do
				local row = new("Frame", { Name = "Row_" .. e[1], BackgroundColor3 = C.panelHi, BorderSizePixel = 0, LayoutOrder = i, ZIndex = z, Parent = grid }, { Kit.corner(8) })
				if not caps(row, e, kind, z + 1) then
					row:Destroy()
					continue
				end
				new("TextLabel", { Name = "What", BackgroundTransparency = 1, Position = UDim2.new(0, 116, 0, if e[3] then 6 else 0), Size = UDim2.new(1, -124, if e[3] then 0 else 1, if e[3] then 20 else 0), Text = e[2], FontFace = F.displayMed, TextSize = Theme.type.body, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 1, Parent = row })
				if e[3] then
					new("TextLabel", { Name = "Why", BackgroundTransparency = 1, Position = UDim2.fromOffset(116, 25), Size = UDim2.new(1, -124, 0, 18), Text = e[3], FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = row })
				end
			end
		end
		if opts.change and kind == "keys" then
			Kit.button({ name = "ChangeKeys", text = "Change my keys", style = "secondary", size = UDim2.new(1, 0, 0, 44), order = order + 1, parent = body, onClick = function()
				AllKeys.close()
				task.delay(0.1, opts.change)
			end })
		end
	end
	for _, t in { { "keys", "KEYBOARD" }, { "pad", "CONTROLLER" }, { "touch", "TOUCH" } } do
		m.tab(t[1], t[2], function()
			kind = t[1]
			draw()
		end)
	end
	m.setTab(kind)
	draw()
	return m
end
function AllKeys.toggle(gui: Instance, o: any?)
	if AllKeys.isOpen() then
		AllKeys.close()
	else
		AllKeys.open(gui, o)
	end
end

return AllKeys
