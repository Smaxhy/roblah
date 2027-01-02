--[[
	ONE MENU FOR THE WALKED CITY AND THE FIGHT (BitLeveling), and the three small buttons that are
	all the walk keeps on the screen. It took the place of a column of fifteen buttons down the side.

	  the corner      MY LIFE (your own face and age: one press out of the city), then MAP, BAG and
	                  MENU: in the top right corner, level with Roblox's own buttons, each with its
	                  key on a computer
	  the city menu   what you use most, on one page of ten, the most used on top. What belongs together
	                  is one entry whose page has tabs (client/UI/PageTabs). Who you are and what you
	                  carry is along its top. It opens and closes at once.
	  the fight menu  the same key and the same look, small and to one side, while you are in a Gate
	                  or in a fight: what to do now, who is with you and how they stand, a potion,
	                  your gear, your moves, the settings and the way out. The fight goes on behind it:
	                  it holds nothing and pauses nothing. A blow of your own or a hard hit closes it.

		local menu = CityMenu.new(gui, {
			isFighting = () -> boolean,
			who = () -> { name?, class?, rank?, level?, money?, crystals? },
			fight = () -> { title?, objective?, left?, cleared?, inGate?, potions?, party? = { { name, class, hp, maxHp, down } } },
			keyOf = (action) -> "M"?,                the key for a hint (nil: none)
			life = () -> { age, key, face = (parent) -> () }?,   whose life: the corner's first button
			toast = (text) -> (),
		})
		menu.add({ id, group = "city" | "none", title, sub?, icon, key?, onClick,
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
local Layers = require(script.Parent:WaitForChild("Layers")) :: any -- (one window at a time)
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview")) :: any

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local CityMenu = {}

CityMenu.CORNER_SIZE = 40 -- (44 for a thumb: the four stand closer, and take the same room)
CityMenu.HARD_HIT = 0.12 -- (this much of your Health in one blow closes the fight menu)
CityMenu.FIGHT_HEAD = 74 -- (the fight menu's head: the Gate, and what to do now)

-- WHAT IS IN IT: each entry's page, name, a few words, its icon, the action whose key it shows, and
-- its place in the corner and in the fight menu. client/HunterLive gives each its doing.
CityMenu.PLACES = {
	life = { group = "none", title = "My life", icon = "tab.you", key = "life", corner = 1, stay = true },
	bag = { group = "city", title = "Bag and gear", sub = "What you carry and wear", icon = "act.shield", key = "bag", corner = 8, fight = 2, short = "Gear" },
	skills = { group = "city", title = "Class and skills", sub = "Your class, skill tree and moves", icon = "tab.ranks", key = "progress" },
	map = { group = "city", title = "Map", sub = "Places, taxi, home", icon = "act.map", key = "map", corner = 7 },
	friends = { group = "city", title = "Friends", sub = "Party, trade, invites", icon = "tab.friends" },
	guild = { group = "city", title = "Guild", sub = "Join or make one", icon = "act.flag" },
	work = { group = "city", title = "Hunter work", sub = "Jobs and the Big Hunt", icon = "tab.work" },
	whatson = { group = "city", title = "Stories, battles", sub = "People to meet, wars", icon = "tab.story" },
	ride = { group = "city", title = "Mounts", sub = "Buy one, ride one", icon = "act.bike", key = "mount" },
	barrow = { group = "city", title = "Your monsters", sub = "Keep them, pick who comes", icon = "act.lantern", key = "barrow", fight = 3.2 },
	news = { group = "city", title = "News", sub = "What you missed", icon = "misc.bell" },
	settings = { group = "city", title = "Settings", sub = "Sound, screen, keys", icon = "act.cog", fight = 5 },
	keys = { group = "city", title = "All keys", sub = "What to press for what", icon = "act.gamepad", key = "help", fight = 4, short = "Keys" },
	title = { group = "city", title = "Main menu", sub = "Back to the title", icon = "tab.menu" },
	-- (in the fight menu alone)
	moves = { group = "none", title = "Moves", icon = "misc.fight", key = "loadout", fight = 3 },
	strings = { group = "none", title = "Weapon strings", icon = "act.shield", key = "strings", fight = 3.5, short = "Strings" },
	potion = { group = "none", title = "Potion", icon = "act.heal", key = "potion", fight = 1, stay = true },
	more = { group = "none", title = "City menu", icon = "tab.menu", fight = 8 },
	pullout = { group = "none", title = "Pull out of the Gate", icon = "misc.cross", danger = true, fight = 9, fightWide = true, stay = true },
}

CityMenu.ORDER = { "life", "menu", "bag", "skills", "map", "friends", "guild", "work", "whatson", "ride", "barrow", "news", "settings", "keys", "title", "moves", "strings", "potion", "more", "pullout" }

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
	local SIZE = if touchOnly() then 44 else CityMenu.CORNER_SIZE
	-- (a layer of its own: the Association, the Auction House and the Gear page are drawn over the
	-- city's own screen, and their shade lay over the way back to your life)
	local home: any = gui
	if gui:IsA("ScreenGui") and gui.Parent then
		home = new("ScreenGui", { Name = "HunterCornerGui", ResetOnSpawn = false, IgnoreGuiInset = (gui :: any).IgnoreGuiInset, DisplayOrder = (gui :: any).DisplayOrder, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = (gui :: any).Enabled, Parent = gui.Parent })
		gui:GetPropertyChangedSignal("Enabled"):Connect(function()
			home.Enabled = (gui :: any).Enabled
		end)
		gui.Destroying:Connect(function()
			home:Destroy()
		end)
	end
	local bar = new("Frame", {
		Name = "CityCorner",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, if SIZE > 40 then 7 else 9),
		Size = UDim2.fromOffset(420, SIZE),
		Visible = false,
		ZIndex = 6,
		Parent = home,
	}, { Kit.list(if SIZE > 40 then 4 else 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right) })
	menu.bar = bar
	-- (level with Roblox's own buttons, clear of a notch)
	local function fit()
		pcall(function()
			local inset = GuiService.TopbarInset
			if typeof(inset) == "Rect" and inset.Height > 20 and inset.Max.X > 200 then
				bar.Position = UDim2.fromOffset(math.floor(inset.Max.X - 12), math.floor(inset.Min.Y + (inset.Height - SIZE) / 2))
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
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(SIZE, SIZE),
			LayoutOrder = order,
			ZIndex = 6,
			Parent = bar,
		})
		-- (the menu's plate, small: every button of the bar is one)
		Kit.cut(b, { cut = 8, lineAlpha = 0.6, zIndex = 6 })
		local icon = Emblem.make(item.icon, 22)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = b
		Kit.raise(icon, 7)
		item.hintLabel = new("TextLabel", { Name = "Key", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(40, 13), BackgroundTransparency = 1, Text = "", FontFace = F.display, TextSize = 12, TextColor3 = C.text, TextStrokeTransparency = 0.5, ZIndex = 7, Parent = b })
		Motion.attach(b, { scale = new("UIScale", { Name = "Press", Parent = b }), press = 0.92 })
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
	-- BACK TO MY LIFE: the one filled button of the walked city, so it is found in one look: the
	-- character's own face, what the press does, and their age
	local function lifeButton(item: any, order: number)
		local b = new("TextButton", {
			Name = "Corner_life",
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(100, SIZE),
			LayoutOrder = order,
			ZIndex = 6,
			Parent = bar,
		})
		Kit.cut(b, { color = C.accentHi, cut = 8, line = C.panelLo, lineAlpha = 0.35, zIndex = 6 })
		item.face = new("Frame", { Name = "Face", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, ClipsDescendants = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(32, 32), ZIndex = 7, Parent = b }, { Kit.corner(8) })
		item.word = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Text = "", FontFace = F.display, TextSize = 14, TextColor3 = C.panelLo, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Parent = b })
		item.age = new("TextLabel", { Name = "Age", BackgroundTransparency = 1, Text = "", FontFace = F.uiBold, TextSize = 13, TextColor3 = C.panelLo, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Parent = b })
		item.hintLabel = new("TextLabel", { Name = "Key", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(40, 13), BackgroundTransparency = 1, Text = "", FontFace = F.display, TextSize = 12, TextColor3 = C.text, TextStrokeTransparency = 0.5, ZIndex = 7, Parent = b })
		Motion.attach(b, { scale = new("UIScale", { Name = "Press", Parent = b }), press = 0.95 })
		b.Activated:Connect(function()
			menu.press("life")
		end)
		menu.corner.life = b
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
	local function paintLife()
		local b, item = menu.corner.life, menu.items.life
		if not b or not item then
			return
		end
		-- (a phone's top bar is short: the two words sit one over the other)
		local tight = screen().X < 700
		if item.tight ~= tight then
			item.tight = tight
			b.Size = UDim2.fromOffset(if tight then 108 else 176, SIZE)
			item.word.Text = if tight then "BACK TO" else "BACK TO MY LIFE"
			item.word.Position = UDim2.fromOffset(43, 4 + (SIZE - 40) / 2)
			item.word.Size = UDim2.new(1, -46, 0, 17)
			item.age.Position = UDim2.fromOffset(43, 20 + (SIZE - 40) / 2)
			item.age.Size = UDim2.new(1, -46, 0, 16)
			-- (a narrow phone: the second line is the rest of the words)
			item.age.FontFace = if tight then F.display else F.uiBold
			item.age.TextSize = if tight then 14 else 13
		end
		local ok, v = pcall(function()
			return o.life and o.life()
		end)
		local who = if ok and type(v) == "table" then v else {}
		item.age.Text = if tight then "MY LIFE" elseif who.age then "You are " .. tostring(who.age) else ""
		-- (a card of your life came up while you were out: it waits there)
		dot(b, (tonumber(who.waiting) or 0) > 0, 9, UDim2.new(1, -4, 0, 4))
		local key = tostring(who.key)
		if item.faceKey ~= key then
			item.faceKey = key
			item.face:ClearAllChildren()
			Kit.corner(8).Parent = item.face
			local drawn = who.face ~= nil and pcall(who.face, item.face)
			if not drawn then
				local icon = Emblem.make("tab.you", 20)
				icon.AnchorPoint = Vector2.new(0.5, 0.5)
				icon.Position = UDim2.fromScale(0.5, 0.5)
				icon.Parent = item.face
				Kit.raise(icon, 8)
			end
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
		paintLife()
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
			-- (in a Gate: your life, the menu and the bag; the map is the city's)
			if menu.inGate and id ~= "menu" and id ~= "bag" and id ~= "life" then
				on = false
			end
			-- (a window is open: your life stays in reach over it, the others are under it)
			if (menu.under and id ~= "life") or menu.behind then
				on = false
			end
			if menu.under and item and item.hintLabel then
				item.hintLabel.Text = ""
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
	Layers.onChange(function()
		local top = Layers.top()
		local kind = top and top.kind
		menu.under = kind ~= nil and kind ~= "menu" and kind ~= "results"
		-- (a page that leaves the top strip free, the forge, has the way home over it; under any other
		-- full page the button is gone, not half behind it)
		local under = (kind == "full" and not top.bar) or kind == "scene" or kind == "mod"
		menu.behind = under and kind ~= "mod"
		bar.ZIndex = if under then 1 elseif kind and kind ~= "results" then 200 else 6
		if home ~= gui then
			-- (over every window but a full page, a scene and the mod menu; the alerts are at 46)
			home.DisplayOrder = (gui :: any).DisplayOrder + (if under then -2 elseif kind and kind ~= "results" then 7 else 0)
		end
		paintCorner()
	end)

	function menu.add(item: any): any
		menu.items[item.id] = item
		table.insert(menu.order, item)
		-- (in the menu's own order, whichever part of the game added it first)
		item.at = table.find(CityMenu.ORDER, item.id) or 99
		table.sort(menu.order, function(a, b)
			return a.at < b.at
		end)
		if item.corner then
			if item.id == "life" then
				lifeButton(item, item.corner)
			else
				cornerButton(item, item.corner)
			end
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
			-- (what it opens takes the place of what was open)
			local ok, err = true, nil
			Kit.opener(item.onClick) -- (a page that didn't load can open itself again)
			Layers.press(function()
				ok, err = pcall(item.onClick)
			end)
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

	-- one entry: icon, words, key; with a `size` of its own (a phone, the fight menu) the name alone
	local function entry(parent: Instance, item: any, order: number, z: number, size: UDim2?): TextButton
		local b = new("TextButton", {
			Name = "Menu_" .. item.id,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = C.panelHi,
			BackgroundTransparency = if size then 0 else 1,
			BorderSizePixel = 0,
			Size = size or UDim2.new(1, 0, 0, 50),
			LayoutOrder = order,
			ZIndex = z,
			Parent = parent,
		}, { Kit.corner(8) })
		b:SetAttribute("Item", item.id)
		local rest = b.BackgroundTransparency
		local tone = if item.danger then C.crimsonHi else C.text
		local icon = Emblem.make(item.icon, if size then 18 else 22, if item.danger then C.crimsonHi else C.accentHi)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.new(0, if size then 19 else 22, 0.5, 0)
		icon.Parent = b
		Kit.raise(icon, z + 1)
		local h = hint(item)
		do
			local x = if size then 36 else 44
			local sub = if size then nil else item.sub
			local keyW = if h then 14 + #h * 8 else 0
			item.titleLabel = new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, if sub then 7 else 0), Size = UDim2.new(1, -x - 8 - keyW, if sub then 0 else 1, if sub then 19 else 0), Text = if size then shortOf(item) else titleOf(item), FontFace = F.uiBold, TextSize = if size then 13 else 14, TextColor3 = tone, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = b })
			if sub then
				new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 26), Size = UDim2.new(1, -x - 8, 0, 16), Text = sub, FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = b })
			end
			if h then
				new("TextLabel", { Name = "Key", AnchorPoint = Vector2.new(1, 0.5), Position = if sub then UDim2.new(1, -8, 0, 17) else UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(0, 17), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.panelLo, Text = h, FontFace = F.display, TextSize = 12, TextColor3 = C.sub, ZIndex = z + 1, Parent = b }, { Kit.corner(5), Kit.padding(0, 6, 0, 6) })
			end
		end
		if item.dot then
			local ok, v = pcall(item.dot)
			dot(b, ok and v == true, z + 2, UDim2.new(1, -14, 0.5, 0))
		end
		Motion.attach(b, { scale = new("UIScale", { Name = "Press", Parent = b }), press = 0.96 })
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
	-- Its head: the street at night, you standing in front of it, who you are and what you have.
	local function headOf(parent: Instance, z: number, wide: boolean, high: number)
		local who: any, life: any = {}, {}
		pcall(function()
			who = (o.who and o.who()) or {}
		end)
		pcall(function()
			life = (o.life and o.life()) or {}
		end)
		local class = who.class and string.lower(tostring(who.class)) or nil
		local def = class and Theme.classes[class]
		local tint = if def then Theme.classColor(class) else C.accent
		Kit.hero({ parent = parent, scene = "night", seed = 11, color = tint, height = high, zIndex = z, clear = 0.6 })
		-- you (your own figure, in what you wear)
		local faceW = if wide then 132 else 84
		local face = new("Frame", { Name = "Face", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(if wide then 12 else 6, 6), Size = UDim2.fromOffset(faceW, high - 7), ZIndex = z + 3, Parent = parent })
		if not (life.face and pcall(life.face, face)) then
			local mark = if def then HunterUi.classBadge(class, 48) else Emblem.make("tab.you", 40)
			mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			mark.Parent = face
			Kit.raise(mark, z + 3)
		end
		local x = faceW + (if wide then 26 else 12)
		local top = if wide then 22 else 14
		new("TextLabel", { Name = "Who", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, top), Size = UDim2.new(1, -x - 56, 0, 30), Text = tostring(who.name or life.name or "Menu"), FontFace = F.title, TextSize = if wide then 28 else 22, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 3, Parent = parent })
		-- (the rank's badge, the class in its own colour)
		local rank = Theme.rankIndex(who.rank)
		local cx = x
		if rank then
			local badge = HunterUi.rankBadge(rank, 22)
			badge.Position = UDim2.fromOffset(x, top + 32)
			badge.Parent = parent
			Kit.raise(badge, z + 3)
			cx += 29
		end
		new("TextLabel", { Name = "What", BackgroundTransparency = 1, Position = UDim2.fromOffset(cx, top + 32), Size = UDim2.new(1, -cx - 16, 0, 22), RichText = true, Text = (if rank then Theme.rankLetters[rank] .. "-rank " else "") .. (if def then string.format('<font color="#%s">%s</font>', tint:Lerp(C.text, 0.15):ToHex(), def.name) else "Hunter") .. (if who.level and not wide then "   Level " .. tostring(who.level) else ""), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 3, Parent = parent })
		-- (how far to the next level; on a wide screen what you have stands across from it)
		-- (on a phone the level is said in the line above, and the bar is the head's own foot)
		local barY = if wide then high - 30 else high - 9
		if who.level then
			if wide then
				new("TextLabel", { Name = "Level", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, barY - 8), Size = UDim2.fromOffset(74, 18), Text = "Level " .. tostring(who.level), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 3, Parent = parent })
			end
			if (tonumber(who.need) or 0) > 0 then
				Kit.bar({ parent = parent, position = UDim2.fromOffset(x + (if wide then 72 else 0), barY), size = if wide then UDim2.fromOffset(190, 4) else UDim2.new(1, -x - 16, 0, 3), height = if wide then 4 else 3, value = math.clamp((tonumber(who.into) or 0) / who.need, 0, 1), color = tint, zIndex = z + 3 })
			end
		end
		local purse = {}
		if who.money or life.money then
			table.insert(purse, tostring(who.money or life.money))
		end
		if who.crystals then
			table.insert(purse, tostring(who.crystals) .. " crystals")
		end
		if #purse > 0 then
			new("TextLabel", { Name = "Purse", BackgroundTransparency = 1, AnchorPoint = Vector2.new(if wide then 1 else 0, 0.5), Position = if wide then UDim2.new(1, -18, 0, barY + 1) else UDim2.fromOffset(x, 75), Size = UDim2.new(1, -x - (if wide then 300 else 16), 0, 18), Text = table.concat(purse, if wide then "      " else "   "), FontFace = F.uiBold, TextSize = 13, TextColor3 = Theme.tint.gold, TextXAlignment = if wide then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 3, Parent = parent })
		end
		return tint, class, life
	end

	-- One place in the menu, as a card: its mark on a plate, its name, what is there, its key. The two
	-- you open most are bigger and have their own picture (the weapon you hold, your class's crest).
	local function card(parent: Instance, item: any, order: number, z: number, size: UDim2, how: any): TextButton
		local tint = how.tint
		local big, small = how.picture ~= nil, how.small == true
		local b = new("TextButton", { Name = "Menu_" .. item.id, Text = "", AutoButtonColor = false, ClipsDescendants = true, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = size, LayoutOrder = order, ZIndex = z, Parent = parent }, {
			Kit.corner(8),
			Kit.stroke(if big then tint else C.strokeHi, 1, if big then 0.62 else 0.86),
			new("UIGradient", { Rotation = if big then 0 else 90, Color = if big then ColorSequence.new(C.panelHi, C.panelHi:Lerp(tint, 0.34)) else ColorSequence.new(C.panelHi:Lerp(Color3.new(1, 1, 1), 0.035), C.panelHi:Lerp(C.panel, 0.35)) }),
		})
		b:SetAttribute("Item", item.id)
		if big then
			local slot = new("Frame", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, if small then 0 else 0.5), Position = if small then UDim2.new(1, -4, 0, 2) else UDim2.new(1, -4, 0.5, 0), Size = if small then UDim2.new(0.5, 0, 0, 46) else UDim2.new(0.44, 0, 1, -6), ZIndex = z + 1, Parent = b })
			pcall(how.picture, slot, z + 1)
		end
		-- (the mark: on a plate of its own, over the name; a phone's is beside it)
		local beside = small and not big
		local plate = new("Frame", { Name = "Plate", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, if beside then 0.5 else 0), Position = if beside then UDim2.new(0, 8, 0.5, 0) else UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(28, 28), ZIndex = z + 2, Parent = b }, { Kit.corner(8) })
		local icon = Emblem.make(item.icon, 17, tint:Lerp(C.text, if big then 0.35 else 0.55))
		icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		icon.Parent = plate
		Kit.raise(icon, z + 3)
		local sub = if how.sub then how.sub elseif small then nil else item.sub
		local tx, ty = if beside then 44 else 11, if beside then 0 elseif small then 43 else 44
		item.titleLabel = new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(tx, ty), Size = if beside then UDim2.new(1, -tx - 6, 1, 0) else UDim2.new(if big and not small then 0.72 else 1, -tx - 6, 0, 18), Text = titleOf(item), FontFace = F.uiBold, TextSize = if big and not small then 17 elseif beside then 13 else 14, TextColor3 = if item.danger then C.crimsonHi else C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 3, Parent = b })
		if sub and not beside then
			new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Position = UDim2.fromOffset(tx, ty + 19), Size = UDim2.new(if big and not small then 0.66 else 1, -tx - 6, 0, 16), Text = sub, FontFace = F.uiMedium, TextSize = 12, TextColor3 = if how.sub then tint:Lerp(C.text, 0.3) else C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 3, Parent = b })
		end
		local h = hint(item)
		if h and not beside then
			new("TextLabel", { Name = "Key", Position = UDim2.fromOffset(44, 16), Size = UDim2.fromOffset(0, 17), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.3, Text = h, FontFace = F.display, TextSize = 12, TextColor3 = C.sub, ZIndex = z + 3, Parent = b }, { Kit.corner(3), Kit.padding(0, 5, 0, 5) })
		end
		if item.dot then
			local ok, v = pcall(item.dot)
			dot(b, ok and v == true, z + 4, UDim2.new(1, -12, 0, 12))
		end
		Motion.attach(b, { scale = new("UIScale", { Name = "Press", Parent = b }), press = 0.96 })
		b.SelectionGained:Connect(function()
			lastId = item.id
		end)
		b.Activated:Connect(function()
			menu.press(item.id)
		end)
		return b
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
		Layers.tapOut(scrim, menu.close)
		-- (as tall as its buttons, when the screen has the room: a last row cut in half looked broken)
		local small = 0
		for _, item in menu.order do
			if item.group == "city" and item.id ~= "bag" and item.id ~= "skills" and shown(item) then
				small += 1
			end
		end
		local need = if wide then 134 + 28 + 100 + math.ceil(small / 4) * 94 else 102 + 30 + 84 + math.ceil(small / 2) * 54
		local frame = new("Frame", {
			Name = "CityMenu",
			AnchorPoint = if wide then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 1),
			Position = if wide then UDim2.fromScale(0.5, 0.52) else UDim2.new(0.5, 0, 1, -8),
			Size = if wide then UDim2.fromOffset(780, math.min(size.Y - 100, need)) else UDim2.new(1, -16, 0, math.min(size.Y - 72, need)),
			BackgroundColor3 = C.panel,
			BorderSizePixel = 0,
			Active = true,
			ZIndex = Z,
			Parent = gui,
		}, { Kit.corner(12) })
		Kit.pane(frame)
		if not wide then
			new("UISizeConstraint", { MaxSize = Vector2.new(560, 560), Parent = frame })
		end
		local headH = if wide then 134 else 102
		local tint, class, life = headOf(frame, Z + 1, wide, headH)
		Kit.closeButton(frame, menu.close, Z + 6).Position = UDim2.new(1, -10, 0, 12)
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
		}, { Kit.padding(12, 14, 14, 14), new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
		-- the two you open most, then the rest: four across, on a phone two
		local first = nil
		local own = {
			bag = if not life.weapon then function(slot: Frame)
				local mark = Emblem.make("act.shield", if wide then 64 else 34, tint)
				mark.AnchorPoint, mark.Position = Vector2.new(1, 0.5), UDim2.new(1, -14, 0.5, 0)
				mark.Parent = slot
			end else function(slot: Frame)
				ItemPreview.lazy(slot, life.weapon, { size = UDim2.fromScale(1, 1), frame = false, tag = false, zIndex = Z + 3 })
			end,
			skills = class and function(slot: Frame)
				local crest = HunterUi.classIcon(class, if wide then 74 else 38, tint)
				crest.AnchorPoint, crest.Position = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 0)
				crest.Parent = slot
				Kit.raise(crest, Z + 3)
			end,
		}
		for i, item in menu.order do
			if item.group == "city" and shown(item) then
				local big = item.id == "bag" or item.id == "skills"
				local say = nil
				if item.say then
					local ok, t = pcall(item.say)
					say = if ok and type(t) == "string" then t else nil
				end
				local b = card(body, item, i, Z + 2, if big then UDim2.new(0.5, -4, 0, if wide then 100 else 84) elseif wide then UDim2.new(0.25, -6, 0, 86) else UDim2.new(0.5, -4, 0, 46), {
					tint = if big or item.danger then tint else C.strokeHi,
					small = not wide,
					picture = if big then own[item.id] or function() end else nil,
					sub = say,
				})
				first = first or b
			end
		end
		panel = { kind = "city", frame = frame, body = body, scrim = scrim }
		Layers.open(frame, { kind = "menu", scrim = scrim, close = menu.close })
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
		-- THE HEAD EVERY WINDOW HAS: the Gate's own mark, its name, what to do now. (Its light and no
		-- picture: this one opens in the middle of a fight, so it must cost next to nothing.)
		if p.head then
			p.head:Destroy()
		end
		local rank = Theme.rankIndex(v.rank)
		local light = if v.inGate and rank then Theme.rankColors[rank] else C.accent
		local head = Kit.hero({ parent = p.frame, color = light, height = CityMenu.FIGHT_HEAD, zIndex = p.z })
		p.head = head
		local mark = if v.inGate and not v.duel then HunterUi.gateBadge(rank or 1, if v.kind == "red" or v.kind == "double" then v.kind else nil, 36) else Emblem.make("misc.fight", 30, C.text)
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromOffset(32, 37)
		mark.Parent = head
		Kit.raise(mark, p.z + 3)
		local words = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -60 - 48, 1, 0), ZIndex = p.z + 2, Parent = head }, { Kit.list(1, nil, nil, Enum.VerticalAlignment.Center) })
		local name = HunterUi.gateName(v.title or "Now")
		Kit.text({ Name = "Title", Text = name, FontFace = F.title, TextSize = if #name > 30 then 14 else 17, TextColor3 = C.text, LayoutOrder = 1, ZIndex = p.z + 3, Parent = words })
		Kit.text({ Name = "Objective", Text = (v.objective or "Fight on.") .. (if v.left then "  ·  " .. v.left else ""), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = p.z + 3, Parent = words })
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
			local b = entry(grid, item, i, z + 1, if item.fightWide then UDim2.new(1, 0, 0, 44) else UDim2.new(0.5, -4, 0, 44))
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
		}, { Kit.corner(12), Kit.stroke(C.strokeHi, 1, 0.72), new("UISizeConstraint", { MaxSize = Vector2.new(420, 900) }) })
		local x = Kit.closeButton(frame, menu.close, Z + 4)
		x.Position = UDim2.new(1, -4, 0, 4)
		-- (a mouse held by the shift lock comes free to press these)
		pcall(function()
			x.Modal = true
		end)
		local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, CityMenu.FIGHT_HEAD), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = Z + 1, Parent = frame }, { Kit.list(4), Kit.padding(6, 14, 14, 14) })
		panel = { kind = "fight", frame = frame, body = body, scrim = shade, z = Z }
		Layers.open(frame, { kind = "menu", scrim = shade, close = menu.close })
		fillFight(panel, readFight())
		focus(frame, panel.first)
		Motion.enter(frame, 0.985)
	end
	-- (a phone is turned with it open: drawn again for the screen as it is now)
	Kit.resized(gui, function()
		if panel and panel.kind == "city" then
			menu.open()
		elseif panel then
			menu.openFight()
		end
	end)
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
