--[[
	YOUR LIFE (BitLeveling): the page behind "Comes first" on the life screen. Three things, in
	the order you'd ask them:
		WHAT COMES FIRST    six ways to spend your years; one press, free, any time
		HOW IT'S GOING      home, work, money, body, name, trouble: a word, an arrow, a bar
		WORK, MONEY, HOME   the few facts behind them, and what this life lends you in a Gate
	Everything is read from life.loops (Games/BitLeveling/LifeLoops.luau writes it); a press sends
	the ordinary activity of that id. Opens from UI/LifeStrip.

		LifePage.open(ctx, layer)
		LifePage.arrow(parent, n, good, zIndex?) -> Frame      the small up or down mark (2: two of them)
		LifePage.barColor(bar) -> Color3
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Format = require(script.Parent:WaitForChild("Format"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local LifePage = {}

LifePage.ICON = {
	home = "act.house", work = "tab.work", school = "act.book", money = "cur.ahn", body = "act.dumbbell", friends = "tab.people", craft = "act.star", name = "act.mic", trouble = "misc.skull",
}

function LifePage.barColor(b: any): Color3
	if b.low then
		return C.crimsonHi
	end
	return if b.key == "money" then Theme.tint.gold elseif b.key == "body" then Theme.tint.blood elseif b.key == "trouble" then C.sub elseif b.key == "home" then C.good else C.accentHi
end

function LifePage.arrow(parent: Instance?, n: number, good: boolean, z: number?): Frame
	local two = math.abs(n) >= 2
	local f = new("Frame", { Name = "Arrow", BackgroundTransparency = 1, Size = UDim2.fromOffset(12, 14), ZIndex = z or 3, Parent = parent })
	for i = 1, if two then 2 else 1 do
		local c = Kit.chevron(f, 12, if good then C.good else C.crimsonHi, if n > 0 then "up" else "down", z or 3)
		c.Position = UDim2.new(0.5, 0, 0.5, if two then (i * 2 - 3) * 3 else 0)
	end
	return f
end

-- one bar of the life: its name, how it goes in a word, which way, and the bar
local function barRow(parent: Instance, b: any, order: number)
	local color = LifePage.barColor(b)
	local z = 4
	local f = new("Frame", { Name = "Bar_" .. b.key, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50), LayoutOrder = order, ZIndex = z, Parent = parent })
	local part = if b.name == "School" then "school" else b.key
	local icon = Emblem.life(LifePage.ICON[part] or "misc.star", 18, Theme.part(part))
	icon.Position = UDim2.fromOffset(0, 2)
	icon.Parent = f
	Kit.raise(icon, z)
	new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(0.5, -28, 0, 20), Text = b.name, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z, Parent = f })
	local moved = (b.arrow or 0) ~= 0
	new("TextLabel", { Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if moved then -18 else 0, 0, 0), Size = UDim2.new(0.5, 0, 0, 20), Text = b.word or "", FontFace = F.uiMedium, TextSize = 13, TextColor3 = if b.low then color else C.sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z, Parent = f })
	if moved then
		local a = LifePage.arrow(f, b.arrow, (b.arrow > 0) == (b.key ~= "trouble"), z)
		a.AnchorPoint, a.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 3)
	end
	Kit.bar({ parent = f, value = (b.value or 0) / 100, color = color, height = 5, position = UDim2.fromOffset(0, 24), zIndex = z })
	new("TextLabel", { Name = "Line", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 16), Text = Format.story(b.line), FontFace = F.ui, TextSize = 12, TextColor3 = C.faint, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = f })
end

-- a fact: what it is on the left, how much on the right
local function fact(parent: Instance, name: string, value: string, order: number, color: Color3?)
	local f = new("Frame", { Name = "Fact", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = order, ZIndex = 4, Parent = parent })
	new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.55, 1), Text = name, FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = f })
	new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.45, 1), Text = value, FontFace = F.uiBold, TextSize = 13, TextColor3 = color or C.text, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = f })
end

local function group(parent: Instance, name: string, order: number): Frame
	return new("Frame", { Name = name, BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 3, Parent = parent }, { Kit.corner(8), Kit.padding(12, 14, 12, 14), Kit.list(6) })
end

-- (a page that is drawn into `content`; `press` is what choosing one does)
function LifePage.fill(ctx: any, content: Instance, life: any, press: (string) -> ())
	local L = life and life.loops
	for _, c in content:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	if type(L) ~= "table" then
		Kit.empty(content, "Your life is only just starting. A year from now there is more to see.", 1, nil, "page")
		return
	end
	local function money(n: number): string
		return Format.moneyShort(n, ctx.info)
	end

	-- WHAT COMES FIRST
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local wide = Kit.sizeOf(content).X >= 640
	if #(L.options or {}) > 0 then
		local hint = if L.first then L.first.line else "It rises every year. The rest waits a little."
		Kit.section(content, "What comes first", nextOrder(), if wide then hint else nil)
		if not wide then
			Kit.note(content, hint, nextOrder()) -- (a phone has no room beside the heading)
		end
		if L.ask then
			Kit.note(content, L.ask, nextOrder())
		end
		local grid = new("Frame", { Name = "First", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 3, Parent = content }, {
			new("UIGridLayout", { CellSize = UDim2.new(if wide then 1 / 3 else 0.5, -8, 0, 92), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, o in L.options do
			local open = o.enabled ~= false
			local b = new("TextButton", { Name = "First_" .. o.key, AutoButtonColor = false, Text = "", BackgroundColor3 = if o.on then C.panelHi:Lerp(C.accent, 0.16) else C.panelHi, BackgroundTransparency = if open then 0 else 0.5, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 3, Parent = grid }, { Kit.corner(8) })
			if o.on then
				Kit.stroke(C.accent, 1.4, 0.1).Parent = b
			end
			local tone = if o.on then C.accentHi elseif open then C.text else C.faint
			-- (each has its own colour: Theme.part. One that isn't open yet is grey, sign and words)
			local icon = if open then Emblem.life(LifePage.ICON[o.key] or "misc.star", 20, Theme.part(o.key)) else Emblem.make(LifePage.ICON[o.key] or "misc.star", 20, tone, tone)
			icon.Position = UDim2.fromOffset(12, 12)
			icon.Parent = b
			Kit.raise(icon, 4)
			new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 10), Size = UDim2.new(1, -48, 0, 24), Text = o.name, FontFace = F.uiBold, TextSize = 14, TextColor3 = tone, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = b })
			if open then
				for n, line in { o.gives, o.slips } do
					local y = 38 + (n - 1) * 24
					local a = LifePage.arrow(b, if n == 1 then 1 else -1, n == 1, 4)
					a.Position = UDim2.fromOffset(12, y + 4)
					new("TextLabel", { Name = if n == 1 then "Gives" else "Slips", BackgroundTransparency = 1, Position = UDim2.fromOffset(30, y), Size = UDim2.new(1, -38, 0, 24), Text = line or "", FontFace = F.ui, TextSize = 12, TextWrapped = true, LineHeight = 0.92, TextColor3 = if n == 1 then C.text else C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 4, Parent = b })
				end
			else
				new("TextLabel", { Name = "Why", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 40), Size = UDim2.new(1, -20, 0, 20), Text = o.reason or "Not yet", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = b })
			end
			Motion.attach(b, { sound = if open then "confirm" else "deny" })
			b.Activated:Connect(function()
				if open then
					Motion.run(b, function()
						press(if o.on then "ll_first_none" else o.id)
					end)
				end
			end)
		end
	end

	-- HOW IT'S GOING, and the facts behind it: side by side where there is room
	local cols = new("Frame", { Name = "Columns", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = 3, Parent = content }, { Kit.list(if wide then 16 else 10, if wide then Enum.FillDirection.Horizontal else nil) })
	local function column(n: number): Frame
		return new("Frame", { Name = "Column" .. n, BackgroundTransparency = 1, Size = UDim2.new(if wide then 0.5 else 1, if wide then -8 else 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = n, ZIndex = 3, Parent = cols }, { Kit.list(8) })
	end
	local one = column(1)
	Kit.section(one, "How it's going", 1)
	local bars = group(one, "Bars", 2)
	for i, b in L.bars or {} do
		barRow(bars, b, i)
	end
	local lends = L.lends or L.lendsHint
	if lends then
		local g = group(one, "Lends", 3)
		Kit.text({ Name = "Head", Text = "In a Gate", FontFace = F.uiBold, TextSize = 13, TextColor3 = C.accentHi, LayoutOrder = 1, ZIndex = 4, Parent = g })
		Kit.text({ Name = "Text", Text = Format.escape(lends), FontFace = F.ui, TextSize = 13, TextColor3 = if L.lends then C.text else C.sub, LayoutOrder = 2, ZIndex = 4, Parent = g })
	end

	local two = column(2)
	local n = 0
	local function at(): number
		n += 1
		return n
	end
	local w = L.work
	if w then
		Kit.section(two, "Work", at(), nil, "work")
		local g = group(two, "Work", at())
		Kit.text({ Name = "Title", Text = Format.escape(string.format("%s, %s", tostring(w.title or ""), tostring(w.place or ""))), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 4, Parent = g })
		if w.top then
			fact(g, "Next post", "This is the top", 2)
		elseif w.next then
			fact(g, "Next post", tostring(w.next), 2)
			fact(g, "Review", if w.nextAt and w.nextAt > (life.age or 0) then "at " .. w.nextAt else "The post is open", 3)
			if w.ready then
				fact(g, "Your chances", tostring(w.ready), 4)
			end
			if w.mate then
				fact(g, "Also wants it", tostring(w.mate), 5)
			end
		end
	end
	local m = L.money
	if m then
		Kit.section(two, "Money each year", at(), nil, "money")
		local g = group(two, "Money", at())
		fact(g, "Pay", if (m.inYear or 0) > 0 then "+" .. money(m.inYear) else "None", 1, if (m.inYear or 0) > 0 then C.good else C.sub)
		if m.places and m.places ~= 0 then
			fact(g, "Places you own", (if m.places > 0 then "+" else "") .. money(m.places), 2, if m.places > 0 then C.good else C.crimsonHi)
		end
		for i, x in m.out or {} do
			-- (below nothing it is a saving: your old room)
			local saves = (x.n or 0) < 0
			fact(g, tostring(x.name), (if saves then "+" else "-") .. money(math.abs(x.n or 0)), 2 + i, if saves then C.good else C.crimsonHi)
		end
		if (m.debt or 0) > 0 then
			fact(g, "You owe", money(m.debt), 30, C.crimsonHi)
		end
		if type(m.pay) == "table" and m.pay.id then
			Kit.button({ name = "PayBank", text = "PAY " .. string.upper(money(m.pay.n or 0)), size = UDim2.new(1, 0, 0, 40), textSize = 14, zIndex = 4, order = 60, parent = g, onClick = function()
				press(m.pay.id)
			end })
		end
		for i, x in m.waiting or {} do
			fact(g, tostring(x.name), "back at " .. tostring(x.back), 30 + i)
		end
	end
	local h = L.home or {}
	if h.partner or #(h.kids or {}) > 0 then
		Kit.section(two, "Home", at(), nil, "home")
		local g = group(two, "Home", at())
		local p = h.partner
		if p then
			fact(g, p.name .. (if p.married then ", married" else ", partner"), p.state or "", 1, if p.state == "Strained" then C.crimsonHi else C.good)
			if p.wants then
				Kit.text({ Name = "Wants", Text = Format.escape("Wants: " .. p.wants), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 4, Parent = g })
			end
		end
		for i, k in h.kids or {} do
			fact(g, string.format("%s, %d", k.name, k.age or 0), if (k.close or 0) >= 60 then "Close" elseif (k.close or 0) >= 35 then "Fine" else "Distant", i * 2 + 2, if (k.close or 0) < 35 then C.crimsonHi else nil)
			if k.dream then
				Kit.text({ Name = "Dream", Text = Format.escape("Dreams of: " .. k.dream), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = i * 2 + 3, ZIndex = 4, Parent = g })
			end
		end
	end
	-- (everybody at home, and what that does for you: UI/FamilyPage)
	if life.family and ctx.actions and ctx.actions.openFamilyPage then
		Kit.button({ name = "OpenFamily", text = "MY FAMILY", size = UDim2.new(1, 0, 0, 40), textSize = 14, zIndex = 4, order = at(), parent = two, onClick = function()
			ctx.actions.openFamilyPage()
		end })
	end
	-- (your home and your buildings: MY PLACES, UI/PlacesUI)
	if ctx.actions and ctx.actions.openPlaces then
		local waiting = tonumber(type(life.estate) == "table" and life.estate.waiting) or 0
		Kit.button({ name = "OpenPlaces", text = if waiting > 0 then "MY PLACES, " .. waiting .. " WAITING" else "MY PLACES", size = UDim2.new(1, 0, 0, 40), textSize = 14, zIndex = 4, order = at(), parent = two, onClick = function()
			ctx.actions.openPlaces()
		end })
	end
end

function LifePage.open(ctx: any, layer: Instance)
	local Sheets = require(script.Parent:WaitForChild("Sheets")) :: any
	local sheet
	sheet = Sheets.open(layer, "Your life", nil, { wide = true })
	sheet.hug()
	local function draw()
		LifePage.fill(ctx, sheet.content, ctx.state.life, function(id: string)
			ctx.actions.doActivity(id)
			if not sheet.isClosed() then
				draw()
			end
		end)
	end
	draw()
end

return LifePage
