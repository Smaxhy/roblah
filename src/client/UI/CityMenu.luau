--[[
	ONE MENU FOR THE WALKED CITY AND THE FIGHT (BitLeveling), and the three small buttons that are
	all the walk keeps on the screen. It took the place of a column of fifteen buttons down the side.

	  the corner      MENU, BAG, MAP (and PARTY while you are in one): icons in the top right corner,
	                  level with Roblox's own buttons, each with its key on a computer
	  the city menu   everything else, on one page in four groups, so nothing is more than two presses
	                  away: HUNTER, CITY, FRIENDS, SYSTEM. Who you are and what you carry is along its
	                  top. It opens and closes at once and remembers where you were in it.
	  the fight menu  the same key and the same look, small and to one side, while you are in a Gate
	                  or in a fight: what to do now, who is with you and how they stand, a potion,
	                  your gear, your moves, the settings and the way out. The fight goes on behind it:
	                  it holds nothing and pauses nothing. A blow of your own or a hard hit closes it.

		local menu = CityMenu.new(gui, {
			isFighting = () -> boolean,
			who = () -> { name?, class?, rank?, level?, money?, crystals? },
			fight = () -> { title?, objective?, left?, cleared?, inGate?, potions?, party? = { { name, class, hp, maxHp, down } } },
			keyOf = (action) -> "M"?,                the key for a hint (nil: none)
			toast = (text) -> (),
		})
		menu.add({ id, group = "hunter" | "city" | "friends" | "system", title, sub?, icon, key?, onClick,
		           corner? = 1.., show? = () -> boolean, label? = () -> string, danger?, fight? = 1.. })
		   (corner: its place in the corner; fight: its place in the fight menu)
		menu.open()  menu.openFight()  menu.close()  menu.toggle()  menu.isOpen() -> false | "city" | "fight"
		menu.press(id)            what its button does
		menu.hit(share)           a blow landed on you (0..1 of your Health): a hard one closes the fight menu
		menu.acted()              you struck, cast or dashed: so does that
		menu.setCorner(visible, inGate?)          the corner's buttons, and which of them
		menu.refresh(force?)      the fight menu's numbers, a few times a second
]]

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local CityMenu = {}

CityMenu.GROUPS = { { id = "hunter", name = "Hunter" }, { id = "city", name = "City" }, { id = "friends", name = "Friends" }, { id = "system", name = "System" } }
CityMenu.CORNER_SIZE = 40
CityMenu.HARD_HIT = 0.12 -- (this much of your Health in one blow closes the fight menu)

-- WHAT IS IN IT: each entry's page, name, a few words, its icon, the action whose key it shows, and
-- its place in the corner and in the fight menu. client/HunterLive gives each its doing.
CityMenu.PLACES = {
	bag = { group = "hunter", title = "Bag and gear", sub = "What you carry and wear", icon = "act.shield", key = "bag", corner = 8, fight = 2, short = "Gear" },
	moves = { group = "hunter", title = "Moves", sub = "What each skill key does", icon = "misc.fight", key = "loadout", fight = 3 },
	strings = { group = "hunter", title = "Weapon strings", sub = "What left and right clicks do", icon = "act.shield", key = "strings", fight = 3.5, short = "Strings" },
	tree = { group = "hunter", title = "Skill tree", sub = "Spend your points", icon = "misc.star", key = "progress" },
	class = { group = "hunter", title = "Class", sub = "Yours, and what comes next", icon = "tab.ranks", key = "upgrade" },
	ride = { group = "hunter", title = "Ride", sub = "On or off your best one", icon = "act.bike", key = "mount" },
	map = { group = "city", title = "Map", sub = "Mark a place, follow it", icon = "act.map", key = "map", corner = 7 },
	taxi = { group = "city", title = "Taxi and ferry", sub = "Go across town", icon = "act.flag" },
	home = { group = "city", title = "Home and guild", sub = "Your place, your people", icon = "act.house" },
	work = { group = "city", title = "Hunter work", sub = "Jobs and the Big Hunt", icon = "tab.work" },
	news = { group = "city", title = "News", sub = "What you missed", icon = "misc.bell" },
	stories = { group = "city", title = "City stories", sub = "Someone to meet", icon = "tab.story" },
	battles = { group = "city", title = "City battles", sub = "Start a war or a siege", icon = "misc.skull" },
	help = { group = "city", title = "Help someone", sub = "Or find a Gate", icon = "act.heal", key = "help" },
	party = { group = "friends", title = "Party", sub = "Who goes in with you", icon = "tab.crew" },
	together = { group = "friends", title = "Trade, team up", sub = "With players here", icon = "tab.friends" },
	invite = { group = "friends", title = "Invite friends", sub = "Or go to them", icon = "tab.people" },
	settings = { group = "system", title = "Settings", sub = "Sound, screen, effects", icon = "act.tv", fight = 5 },
	controls = { group = "system", title = "Keys and camera", sub = "Change any key", icon = "act.gamepad", fight = 4, short = "Keys" },
	leave = { group = "system", title = "Leave the city", sub = "Back to your life", icon = "misc.cross" },
	title = { group = "system", title = "Main menu", sub = "Back to the title", icon = "tab.menu" },
	-- (in the fight menu alone)
	potion = { group = "none", title = "Potion", icon = "act.heal", key = "potion", fight = 1, stay = true },
	more = { group = "none", title = "City menu", icon = "tab.menu", fight = 8 },
	pullout = { group = "none", title = "Pull out of the Gate", icon = "misc.cross", danger = true, fight = 9, fightWide = true, stay = true },
}

CityMenu.ORDER = { "menu", "bag", "moves", "tree", "class", "ride", "map", "taxi", "home", "work", "news", "stories", "battles", "help", "party", "together", "invite", "settings", "controls", "leave", "title", "potion", "more", "pullout" }

local function touchOnly(): boolean
	local ok, v = pcall(function()
		return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end)
	return ok and v == true
end

function CityMenu.new(gui: Instance, o: any): any
	local menu: any = { items = {}, order = {}, corner = {} }
	local scrollAt = Vector2.new(0, 0)
	local lastId: string? = nil
	local panel: any = nil

	local function screen(): Vector2
		local size = Vector2.new(1280, 720)
		pcall(function()
			local a = (gui :: any).AbsoluteSize
			if a.X > 1 then
				size = a
			end
		end)
		return size
	end

	-- ── the corner ──
	local bar = new("Frame", {
		Name = "CityCorner",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 9),
		Size = UDim2.fromOffset(300, CityMenu.CORNER_SIZE),
		Visible = false,
		ZIndex = 6,
		Parent = gui,
	}, { Kit.list(8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right) })
	menu.bar = bar
	-- (level with Roblox's own buttons, clear of a notch)
	local function fit()
		pcall(function()
			local inset = GuiService.TopbarInset
			if typeof(inset) == "Rect" and inset.Height > 20 and inset.Max.X > 200 then
				bar.Position = UDim2.fromOffset(math.floor(inset.Max.X - 12), math.floor(inset.Min.Y + (inset.Height - CityMenu.CORNER_SIZE) / 2))
			end
		end)
	end
	pcall(function()
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	end)
	fit()

	local function hint(item: any): string?
		if not item.key or touchOnly() or not o.keyOf then
			return nil
		end
		local ok, k = pcall(o.keyOf, item.key)
		return if ok and type(k) == "string" and k ~= "" and k ~= "?" then k else nil
	end

	local function cornerButton(item: any, order: number)
		local b = new("TextButton", {
			Name = "Corner_" .. item.id,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = C.panel,
			BackgroundTransparency = 0.14,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(CityMenu.CORNER_SIZE, CityMenu.CORNER_SIZE),
			LayoutOrder = order,
			ZIndex = 6,
			Parent = bar,
		}, { new("UICorner", { CornerRadius = UDim.new(0, 10) }), Kit.stroke(C.strokeHi, 1, Kit.KEYLINE) })
		local icon = Emblem.make(item.icon, 22)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = b
		Kit.raise(icon, 7)
		item.hintLabel = new("TextLabel", { Name = "Key", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(40, 13), BackgroundTransparency = 1, Text = "", FontFace = F.display, TextSize = 11, TextColor3 = C.text, TextStrokeTransparency = 0.5, ZIndex = 7, Parent = b })
		Motion.attach(b, { scale = new("UIScale", { Name = "Press", Parent = b }), hover = 1.06, press = 0.92 })
		b.Activated:Connect(function()
			if item.id == "menu" then
				menu.toggle()
			else
				menu.press(item.id)
			end
		end)
		menu.corner[item.id] = b
		return b
	end
	-- a quiet dot: something new behind this one
	local function dot(b: Instance, on: boolean, z: number, at: UDim2)
		local d = b:FindFirstChild("New") :: Frame?
		if on and not d then
			d = new("Frame", { Name = "New", AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(8, 8), BackgroundColor3 = C.accentHi, BorderSizePixel = 0, ZIndex = z, Parent = b }, { Kit.round() })
		end
		if d then
			d.Visible = on
		end
	end
	local function news(): boolean
		for _, item in menu.items do
			if item.dot then
				local ok, v = pcall(item.dot)
				if ok and v == true then
					return true
				end
			end
		end
		return false
	end
	local function paintCorner()
		if menu.corner.menu then
			dot(menu.corner.menu, not menu.inGate and news(), 8, UDim2.new(1, -4, 0, 4))
		end
		for id, b in menu.corner do
			local item = menu.items[id]
			if item and item.hintLabel then
				item.hintLabel.Text = hint(item) or ""
			end
			local on = true
			if item and item.show then
				local ok, v = pcall(item.show)
				on = ok and v == true
			end
			-- (in a Gate: the menu and the bag; the map is the city's)
			if menu.inGate and id ~= "menu" and id ~= "bag" then
				on = false
			end
			b.Visible = on
		end
	end
	function menu.setCorner(visible: boolean, inGate: boolean?)
		if menu.inGate ~= (inGate == true) and panel then
			menu.close()
		end
		menu.inGate = inGate == true
		bar.Visible = visible
		if visible then
			paintCorner()
		else
			menu.close()
		end
	end
	menu.repaint = paintCorner

	function menu.add(item: any): any
		menu.items[item.id] = item
		table.insert(menu.order, item)
		-- (in the menu's own order, whichever part of the game added it first)
		item.at = table.find(CityMenu.ORDER, item.id) or 99
		table.sort(menu.order, function(a, b)
			return a.at < b.at
		end)
		if item.corner then
			cornerButton(item, item.corner)
			paintCorner()
		end
		return item
	end

	function menu.press(id: string): boolean
		local item = menu.items[id]
		if not item or not item.onClick or item.busy then
			return false
		end
		lastId = id
		if not item.stay then
			menu.close()
		end
		item.busy = true
		task.spawn(function()
			local ok, err = pcall(item.onClick)
			item.busy = false
			if not ok then
				warn("[City menu] " .. item.title .. ": " .. tostring(err))
				if o.toast then
					o.toast("Couldn't open " .. item.title .. ". Try again.")
				end
			end
		end)
		return true
	end

	local function titleOf(item: any): string
		if item.label then
			local ok, t = pcall(item.label)
			if ok and type(t) == "string" then
				return t
			end
		end
		return item.title
	end
	local function shortOf(item: any): string
		return item.short or titleOf(item)
	end
	local function shown(item: any): boolean
		if item.id == "menu" then
			return false
		end
		if item.showInMenu then
			local ok, v = pcall(item.showInMenu)
			return ok and v == true
		end
		return true
	end

	-- one entry: a row (icon, words, key) on a wide screen and in the fight menu; on a phone's city
	-- menu a tile (the icon over its word)
	local function entry(parent: Instance, item: any, order: number, tile: boolean, z: number, size: UDim2?): TextButton
		local b = new("TextButton", {
			Name = "Menu_" .. item.id,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = C.panelHi,
			BackgroundTransparency = if tile or size then 0 else 1,
			BorderSizePixel = 0,
			Size = size or (if tile then UDim2.new(1 / 3, -6, 0, 72) else UDim2.new(1, 0, 0, 50)),
			LayoutOrder = order,
			ZIndex = z,
			Parent = parent,
		}, { new("UICorner", { CornerRadius = UDim.new(0, 8) }) })
		b:SetAttribute("Item", item.id)
		local rest = b.BackgroundTransparency
		local tone = if item.danger then C.crimsonHi else C.text
		local icon = Emblem.make(item.icon, if size then 18 else 22, if item.danger then C.crimsonHi else C.accentHi)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = if tile then UDim2.new(0.5, 0, 0, 27) else UDim2.new(0, if size then 19 else 22, 0.5, 0)
		icon.Parent = b
		Kit.raise(icon, z + 1)
		local h = hint(item)
		if tile then
			new("TextLabel", { Name = "Title", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -8, 0, 18), Text = titleOf(item), FontFace = F.uiMedium, TextSize = 12, TextColor3 = tone, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = b })
		else
			local x = if size then 36 else 44
			local sub = if size then nil else item.sub
			local keyW = if h then 14 + #h * 8 else 0
			item.titleLabel = new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, if sub then 7 else 0), Size = UDim2.new(1, -x - 8 - keyW, if sub then 0 else 1, if sub then 19 else 0), Text = if size then shortOf(item) else titleOf(item), FontFace = F.uiBold, TextSize = if size then 13 else 14, TextColor3 = tone, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = b })
			if sub then
				new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 26), Size = UDim2.new(1, -x - 8, 0, 16), Text = sub, FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = b })
			end
			if h then
				new("TextLabel", { Name = "Key", AnchorPoint = Vector2.new(1, 0.5), Position = if sub then UDim2.new(1, -8, 0, 17) else UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(0, 17), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.panelLo, Text = h, FontFace = F.display, TextSize = 11, TextColor3 = C.sub, ZIndex = z + 1, Parent = b }, { Kit.corner(4), Kit.padding(0, 6, 0, 6) })
			end
		end
		if item.dot then
			local ok, v = pcall(item.dot)
			dot(b, ok and v == true, z + 2, UDim2.new(1, -14, 0.5, 0))
		end
		Motion.attach(b, { scale = new("UIScale", { Name = "Press", Parent = b }), hover = 1.02, press = 0.96 })
		local function lit(on: boolean)
			b.BackgroundTransparency = if on then 0 else rest
			b.BackgroundColor3 = if on then C.panelHi:Lerp(Color3.new(1, 1, 1), 0.07) else C.panelHi
		end
		b.MouseEnter:Connect(function()
			lit(true)
		end)
		b.MouseLeave:Connect(function()
			lit(false)
		end)
		b.SelectionGained:Connect(function()
			lastId = item.id
			lit(true)
		end)
		b.SelectionLost:Connect(function()
			lit(false)
		end)
		b.Activated:Connect(function()
			menu.press(item.id)
		end)
		return b
	end
	-- a controller starts on the row it was last on
	local function focus(frame: Instance, first: any)
		pcall(function()
			if string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad" then
				local back = lastId and frame:FindFirstChild("Menu_" .. lastId, true)
				GuiService.SelectedObject = back or first
			end
		end)
	end

	function menu.isOpen(): any
		return if panel then panel.kind else false
	end
	function menu.close()
		local p = panel
		panel = nil
		if not p then
			return
		end
		pcall(function()
			if p.kind == "city" then
				scrollAt = p.body.CanvasPosition
			end
		end)
		pcall(function()
			if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(p.frame) then
				GuiService.SelectedObject = nil
			end
		end)
		if p.scrim then
			p.scrim:Destroy()
		end
		p.frame:Destroy()
	end

	-- ── the city menu ──
	-- (what you carry has a line of its own on a phone)
	local function headLine(parent: Instance, z: number, wide: boolean)
		local who: any = {}
		pcall(function()
			who = (o.who and o.who()) or {}
		end)
		local class = who.class and string.lower(tostring(who.class)) or nil
		local def = class and Theme.classes[class]
		local mark = if def then HunterUi.classBadge(class, 38) else Emblem.make("tab.you", 30)
		mark.Position = UDim2.fromOffset(18, 16)
		mark.Parent = parent
		Kit.raise(mark, z)
		new("TextLabel", { Name = "Who", BackgroundTransparency = 1, Position = UDim2.fromOffset(68, 12), Size = UDim2.new(1, -128, 0, 26), Text = tostring(who.name or "Menu"), FontFace = F.title, TextSize = 21, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = parent })
		local bits, purse = {}, {}
		local rank = Theme.rankIndex(who.rank)
		if rank then
			table.insert(bits, Theme.rankLetters[rank] .. "-rank " .. (if def then def.name else "Hunter"))
		elseif def then
			table.insert(bits, def.name)
		end
		if who.level then
			table.insert(bits, "Level " .. tostring(who.level))
		end
		if who.money then
			table.insert(if wide then bits else purse, tostring(who.money))
		end
		if who.crystals then
			table.insert(if wide then bits else purse, tostring(who.crystals) .. " crystals")
		end
		new("TextLabel", { Name = "What", BackgroundTransparency = 1, Position = UDim2.fromOffset(68, 37), Size = UDim2.new(1, -128, 0, 18), Text = table.concat(bits, "    "), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = parent })
		if #purse > 0 then
			new("TextLabel", { Name = "Purse", BackgroundTransparency = 1, Position = UDim2.fromOffset(68, 55), Size = UDim2.new(1, -84, 0, 18), Text = table.concat(purse, "    "), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = parent })
		end
	end

	function menu.open()
		if panel then
			menu.close()
		end
		local size = screen()
		local wide = size.X >= 860
		local Z = 110
		local scrim = new("TextButton", { Name = "CityMenuScrim", Text = "", AutoButtonColor = false, Active = true, BackgroundColor3 = C.shade, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z - 1, Parent = gui })
		-- (the mouse comes free of the shift lock while it is open)
		pcall(function()
			scrim.Modal = true
		end)
		scrim.Activated:Connect(menu.close)
		local frame = new("Frame", {
			Name = "CityMenu",
			AnchorPoint = if wide then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 1),
			Position = if wide then UDim2.fromScale(0.5, 0.52) else UDim2.new(0.5, 0, 1, -8),
			Size = if wide then UDim2.fromOffset(math.min(size.X - 80, 980), math.min(size.Y - 110, 506)) else UDim2.new(1, -16, 1, -72),
			BackgroundColor3 = C.panel,
			BorderSizePixel = 0,
			Active = true,
			ZIndex = Z,
			Parent = gui,
		}, { new("UICorner", { CornerRadius = UDim.new(0, 12) }), Kit.stroke(C.strokeHi, 1, 0.72) })
		if not wide then
			new("UISizeConstraint", { MaxSize = Vector2.new(560, 640), Parent = frame })
		end
		headLine(frame, Z + 1, wide)
		local headH = if wide then 68 else 82
		Kit.closeButton(frame, menu.close, Z + 3).Position = UDim2.new(1, -10, 0, 14)
		new("Frame", { Name = "Rule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.86, BorderSizePixel = 0, Position = UDim2.fromOffset(0, headH), Size = UDim2.new(1, 0, 0, 1), ZIndex = Z + 1, Parent = frame })
		local body = new("ScrollingFrame", {
			Name = "Body",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, headH + 1),
			Size = UDim2.new(1, 0, 1, -headH - 2),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = C.strokeHi,
			ZIndex = Z + 1,
			Parent = frame,
		}, { Kit.padding(12, 14, 16, 14), if wide then Kit.list(12, Enum.FillDirection.Horizontal) else Kit.list(6) })
		local first = nil
		for gi, g in CityMenu.GROUPS do
			local list = {}
			for _, item in menu.order do
				if item.group == g.id and shown(item) then
					table.insert(list, item)
				end
			end
			if #list == 0 then
				continue
			end
			local holder: Instance
			if wide then
				holder = new("Frame", { Name = "Group_" .. g.id, BackgroundTransparency = 1, Size = UDim2.new(1 / #CityMenu.GROUPS, -9, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = gi, ZIndex = Z + 1, Parent = body }, { Kit.list(2) })
				local h = Kit.section(holder, g.name, 0)
				h.Size = UDim2.new(1, 0, 0, 24)
				local l = h:FindFirstChild("Label")
				if l and l:IsA("TextLabel") then
					l.Position = UDim2.new(0, 11, 1, -4)
				end
			else
				Kit.section(body, g.name, gi * 10)
				holder = new("Frame", { Name = "Group_" .. g.id, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = gi * 10 + 1, ZIndex = Z + 1, Parent = body }, {
					new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
				})
			end
			for i, item in list do
				local b = entry(holder, item, i, not wide, Z + 2)
				first = first or b
			end
		end
		panel = { kind = "city", frame = frame, body = body, scrim = scrim }
		pcall(function()
			body.CanvasPosition = scrollAt
		end)
		focus(frame, first)
		Motion.enter(frame, 0.985)
	end

	-- ── the fight menu ──
	-- A hunter with their Health and how they stand: "DOWN" says what to do about it.
	local function person(parent: Instance, m: any, order: number, z: number)
		local down = m.down == true or (tonumber(m.hp) or 1) <= 0
		local row = new("Frame", { Name = "Member", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = order, ZIndex = z, Parent = parent })
		local icon = HunterUi.classIcon(m.class, 15, if down then C.faint else nil)
		icon.Position = UDim2.fromOffset(2, 2)
		icon.Parent = row
		Kit.raise(icon, z)
		new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -110, 0, 18), Text = tostring(m.name or "?"), FontFace = F.uiMedium, TextSize = 13, TextColor3 = if down then C.faint else C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = row })
		new("TextLabel", { Name = "State", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(100, 18), Text = if down then "Down. Help them" else string.format("%d%%", math.floor(100 * math.clamp((tonumber(m.hp) or 0) / math.max(1, tonumber(m.maxHp) or 1), 0, 1) + 0.5)), FontFace = F.displayMed, TextSize = 12, TextColor3 = if down then C.crimsonHi else C.sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z, Parent = row })
		Kit.bar({ parent = row, position = UDim2.fromOffset(26, 21), size = UDim2.new(1, -26, 0, 3), height = 3, value = if down then 0 else (tonumber(m.hp) or 0) / math.max(1, tonumber(m.maxHp) or 1), color = C.good, zIndex = z })
	end
	local function readFight(): any
		local ok, v = pcall(function()
			return o.fight and o.fight()
		end)
		return if ok and type(v) == "table" then v else {}
	end
	local function keyFor(v: any): string
		local bits = { tostring(v.title), tostring(v.objective), tostring(v.left), tostring(v.cleared), tostring(v.potions) }
		for _, m in v.party or {} do
			table.insert(bits, string.format("%s%s%d", tostring(m.name), tostring(m.down), math.floor(20 * (tonumber(m.hp) or 0) / math.max(1, tonumber(m.maxHp) or 1))))
		end
		return table.concat(bits, "|")
	end
	local function fillFight(p: any, v: any)
		p.key = keyFor(v)
		for _, c in p.body:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local z = p.z + 1
		if v.objective or v.title then
			local head = Kit.section(p.body, v.title or "Now", 1, v.left)
			head.Size = UDim2.new(1, -34, head.Size.Y.Scale, head.Size.Y.Offset) -- (clear of the X)
			Kit.text({ Name = "Objective", Text = v.objective or "Fight on.", FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, LayoutOrder = 2, ZIndex = z, Parent = p.body })
		end
		if #(v.party or {}) > 0 then
			Kit.section(p.body, "With you", 3)
			for i, m in v.party do
				if i <= 5 then
					person(p.body, m, 3 + i, z)
				end
			end
		end
		local grid = new("Frame", { Name = "Do", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 20, ZIndex = z, Parent = p.body }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			Kit.padding(8, 0, 0, 0),
		})
		local list = {}
		for _, item in menu.order do
			if item.fight and shown(item) then
				local on = true
				if item.fightShow then
					local ok, x = pcall(item.fightShow, v)
					on = ok and x == true
				end
				if on then
					table.insert(list, item)
				end
			end
		end
		table.sort(list, function(a, b)
			return a.fight < b.fight
		end)
		local first = nil
		for i, item in list do
			local b = entry(grid, item, i, false, z + 1, if item.fightWide then UDim2.new(1, 0, 0, 44) else UDim2.new(0.5, -4, 0, 44))
			if item.fightTone then
				local ok, tone = pcall(item.fightTone, v)
				if ok and tone == "main" then
					b.BackgroundColor3 = C.accent
					item.titleLabel.TextColor3 = C.onAccent
				end
			end
			first = first or b
		end
		p.first = first
	end
	function menu.openFight()
		if panel then
			menu.close()
		end
		local size = screen()
		local wide = size.X >= 700
		local Z = 110
		-- (a light shade that takes no input: the fight stays in sight and in hand)
		local shade = new("Frame", { Name = "FightMenuShade", Active = false, BackgroundColor3 = C.shade, BackgroundTransparency = 0.72, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z - 1, Parent = gui })
		local frame = new("Frame", {
			Name = "FightMenu",
			AnchorPoint = if wide then Vector2.new(1, 0) else Vector2.new(0.5, 0),
			Position = if wide then UDim2.new(1, -12, 0, 76) else UDim2.new(0.5, 0, 0, 64),
			Size = if wide then UDim2.fromOffset(330, 0) else UDim2.new(1, -16, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = C.panel,
			BorderSizePixel = 0,
			Active = true,
			ZIndex = Z,
			Parent = gui,
		}, { new("UICorner", { CornerRadius = UDim.new(0, 12) }), Kit.stroke(C.strokeHi, 1, 0.72), new("UISizeConstraint", { MaxSize = Vector2.new(420, 900) }) })
		local x = Kit.closeButton(frame, menu.close, Z + 4)
		x.Position = UDim2.new(1, -4, 0, 4)
		-- (a mouse held by the shift lock comes free to press these)
		pcall(function()
			x.Modal = true
		end)
		local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = Z + 1, Parent = frame }, { Kit.list(4), Kit.padding(10, 14, 14, 14) })
		panel = { kind = "fight", frame = frame, body = body, scrim = shade, z = Z }
		fillFight(panel, readFight())
		focus(frame, panel.first)
		Motion.enter(frame, 0.985)
	end
	function menu.refresh(force: boolean?)
		if panel and panel.kind == "fight" then
			local v = readFight()
			if force or keyFor(v) ~= panel.key then
				fillFight(panel, v)
			end
		end
	end
	function menu.hit(share: number?)
		if panel and panel.kind == "fight" and (share or 0) >= CityMenu.HARD_HIT then
			menu.close()
		end
	end
	function menu.acted()
		if panel and panel.kind == "fight" then
			menu.close()
		end
	end

	-- M, the MENU button, a pad's right on the D-pad: the city's menu, or in a fight the small one
	function menu.toggle()
		if panel then
			menu.close()
			return
		end
		local fighting = menu.inGate
		if not fighting and o.isFighting then
			local ok, v = pcall(o.isFighting)
			fighting = ok and v == true
		end
		if fighting then
			menu.openFight()
		else
			menu.open()
		end
	end
	pcall(function()
		UserInputService.InputBegan:Connect(function(input: InputObject)
			if panel and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Backspace) then
				menu.close()
			end
		end)
		UserInputService.LastInputTypeChanged:Connect(paintCorner)
	end)

	menu.add({ id = "menu", group = "none", title = "Menu", icon = "tab.menu", key = "menu", corner = 9 })
	return menu
end

return CityMenu
