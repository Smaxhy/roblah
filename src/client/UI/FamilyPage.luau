--[[
	YOUR FAMILY (BitLeveling): who they are, how things are at home, and what that does for you.
	In the order you'd ask it:
		HOW IT IS        one word, one line, and the home's bar
		WHAT IT DOES     every help in a short line, and what you go without
		EACH OF THEM     a job and a habit, what they want, what worries them, what they remember you
		                 for, what they give you, and one or two things to do together
		WHAT THEY LEFT   the keepsakes of the ones who are gone, and what each still does
	Somebody with nobody finds who stands in, and what can grow. Everything is read from
	life.family (Games/BitLeveling/Family.luau writes it, through Engine/View); a press sends the
	ordinary "do this with them". Opens from the PEOPLE tab and the Your life page.

		FamilyPage.open(ctx, layer)
		FamilyPage.fill(ctx, content, life, act)      act = { with = (relId, id) -> (), look = (rel) -> () }
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Format = require(script.Parent:WaitForChild("Format"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local AvatarView = require(script.Parent:WaitForChild("AvatarView"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local FamilyPage = {}

local ICON = {
	lessons = "act.book", gear = "act.shield", rest = "act.house", voice = "act.mic", fed = "act.coffee", shop = "cur.ahn", free = "act.star", hard = "act.dumbbell",
}
local function tone(mood: string): Color3
	return if mood == "close" then C.good elseif mood == "cold" then C.crimsonHi elseif mood == "alone" then C.sub else C.accentHi
end
local function bondTone(n: number): Color3
	return if n >= 55 then C.good elseif n < 35 then C.crimsonHi else C.accentHi
end

local function panel(parent: Instance, name: string, order: number): Frame
	return new("Frame", { Name = name, BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 3, Parent = parent }, { Kit.corner(8), Kit.padding(12, 14, 12, 14), Kit.list(7) })
end
-- a line with a small picture in front of it
local function line(parent: Instance, icon: string?, text: string, order: number, color: Color3, dim: boolean?)
	local f = new("Frame", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 4, Parent = parent })
	if icon then
		local e = Emblem.make(icon, 16, color, color)
		e.Position = UDim2.fromOffset(0, 1)
		e.Parent = f
		Kit.raise(e, 5)
	else
		new("Frame", { Name = "Dash", BackgroundColor3 = C.faint, BorderSizePixel = 0, Position = UDim2.fromOffset(3, 8), Size = UDim2.fromOffset(9, 2), ZIndex = 5, Parent = f })
	end
	Kit.text({ Name = "Text", Text = Format.escape(text), FontFace = F.ui, TextSize = 13, TextColor3 = if dim then C.sub else C.text, Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -26, 0, 0), ZIndex = 4, Parent = f })
end
-- "Wants   you, home before bedtime"
local function fact(parent: Instance, name: string, text: string, order: number, color: Color3?)
	local f = new("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 4, Parent = parent })
	new("TextLabel", { Name = "What", BackgroundTransparency = 1, Size = UDim2.fromOffset(86, 16), Text = name, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = f })
	Kit.text({ Name = "Text", Text = Format.escape(text), FontFace = F.ui, TextSize = 13, TextColor3 = color or C.text, Position = UDim2.fromOffset(90, 0), Size = UDim2.new(1, -90, 0, 0), ZIndex = 4, Parent = f })
end

-- one of them
local function person(ctx: any, parent: Instance, p: any, rel: any?, order: number, act: any)
	local g = panel(parent, "Person_" .. tostring(p.id), order)
	-- who: a face, what you call them, their name and age, their job and what they always do
	local head = new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 1, ZIndex = 4, Parent = g })
	local face = new("TextButton", { Name = "Face", AutoButtonColor = false, Text = "", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.fromOffset(50, 56), ZIndex = 4, Parent = head }, { Kit.corner(8) })
	if rel and rel.appearance then
		local view = AvatarView.new(ctx, { size = UDim2.fromScale(1, 1), framing = "portrait", zIndex = 5, background = C.panelLo })
		view:set(rel.appearance)
		view.frame.Parent = face
	else
		local e = Emblem.make("tab.people", 24, C.sub, C.sub)
		e.AnchorPoint, e.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		e.Parent = face
		Kit.raise(e, 5)
	end
	Motion.attach(face, { sound = "click" })
	face.Activated:Connect(function()
		if rel then
			act.look(rel)
		end
	end)
	local bond = p.bond or 0
	new("TextLabel", { Name = "Call", BackgroundTransparency = 1, Position = UDim2.fromOffset(62, 0), Size = UDim2.new(1, -150, 0, 20), Text = p.call .. (if p.call ~= p.name then ", " .. p.name else "") .. (if p.age then ", " .. p.age else ""), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = head })
	new("TextLabel", { Name = "Step", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(84, 20), Text = p.step or "", FontFace = F.uiBold, TextSize = 13, TextColor3 = bondTone(bond), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4, Parent = head })
	local about = (p.job or p.kind) .. "." .. (if p.away then " Moved away." elseif p.live then " Lives with you." else "")
	-- (a long one takes a second line on a phone, and the bar goes under it)
	local tall = if Kit.thumb() > 40 and #about > 38 then 14 else 0
	head.Size = UDim2.new(1, 0, 0, 58 + math.max(0, tall - 8))
	new("TextLabel", { Name = "Job", BackgroundTransparency = 1, Position = UDim2.fromOffset(62, 20), Size = UDim2.new(1, -62, 0, 16 + tall), Text = about, TextWrapped = tall > 0, TextYAlignment = Enum.TextYAlignment.Top, FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = head })
	Kit.bar({ parent = head, value = bond / 100, color = bondTone(bond), height = 5, position = UDim2.fromOffset(62, 44 + tall), size = UDim2.new(1, -62, 0, 5), zIndex = 4 })
	-- three or four things, at a glance
	if p.worry then
		fact(g, "Worry", p.worry, 2, C.crimsonHi)
		if p.need then
			fact(g, "Needs", p.need, 3)
		end
	end
	if p.wish then
		fact(g, "Wants", p.wish .. ".", 4)
	end
	if p.habit then
		fact(g, "Always", p.habit .. ".", 5, C.sub)
	end
	if p.mem then
		fact(g, "Remembers", p.mem, 6, C.sub)
	end
	for i, t in p.does or {} do
		if i <= 3 then
			line(g, "act.star", t, 6 + i, C.good)
		end
	end
	-- and what you can do about it
	if #(p.todo or {}) > 0 then
		local row = new("Frame", { Name = "Do", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 20, ZIndex = 4, Parent = g }, { Kit.list(8, Enum.FillDirection.Horizontal) })
		for i, t in p.todo do
			local text = string.upper(t.name) .. (if t.cost then "  " .. Format.moneyShort(t.cost, ctx.info) else "")
			Kit.button({
				name = "Do_" .. t.id, text = text, size = UDim2.new(1 / #p.todo, if #p.todo > 1 then -4 else 0, 1, 0), textSize = 13, zIndex = 5, order = i, parent = row, style = if i == 1 then nil else "ghost",
				locked = if t.enabled then nil else t.why or "Not now",
				onClick = function()
					act.with(p.id, t.id)
				end,
			})
		end
	end
end

function FamilyPage.fill(ctx: any, content: Instance, life: any, act: any)
	for _, c in content:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local v = life and life.family
	if type(v) ~= "table" then
		Kit.empty(content, "Start a life to see who you were born to.", 1, nil, "page")
		return
	end
	local order = 0
	local function at(): number
		order += 1
		return order
	end
	local wide = Kit.sizeOf(content).X >= 640
	local rels = {}
	for _, r in life.relations or {} do
		rels[r.id] = r
	end

	-- HOW IT IS
	local top = panel(content, "Mood", at())
	local row = new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 1, ZIndex = 4, Parent = top })
	local e = Emblem.make("act.house", 22, tone(v.mood), tone(v.mood))
	e.Position = UDim2.fromOffset(0, 1)
	e.Parent = row
	Kit.raise(e, 5)
	if v.mood ~= "alone" then
		new("TextLabel", { Name = "Number", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 120, 1, 0), Text = "Home " .. math.floor((v.home or 0) + 0.5) .. " of 100", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4, Parent = row })
	end
	new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -160, 1, 0), Text = v.word, FontFace = F.display, TextSize = 17, TextColor3 = tone(v.mood), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = row })
	Kit.text({ Name = "Line", Text = Format.escape(v.line), FontFace = F.ui, TextSize = 14, TextColor3 = C.text, LayoutOrder = 2, ZIndex = 4, Parent = top })
	if v.mood ~= "alone" then
		Kit.bar({ parent = top, name = "Home", value = (v.home or 0) / 100, color = tone(v.mood), height = 6, order = 3, zIndex = 4 })
	end

	-- WHAT IT DOES FOR YOU
	if #(v.helps or {}) + #(v.misses or {}) + #(v.nexts or {}) > 0 then
		Kit.section(content, if v.mood == "alone" or v.mood == "cold" then "What it's like" else "What home does for you", at(), nil, "home")
		local g = panel(content, "Does", at())
		for i, h in v.helps or {} do
			line(g, ICON[h.k] or "act.star", h.text, i, C.good)
		end
		for i, m in v.misses or {} do
			line(g, nil, m, 20 + i, C.faint, true)
		end
		for i, n in v.nexts or {} do
			line(g, "act.key", n, 40 + i, C.accentHi, true)
		end
	end

	-- WHO STANDS IN, for somebody with nobody
	local s = v.standIn
	if s then
		Kit.section(content, "Who stands in", at(), nil, "family")
		local g = panel(content, "StandIn", at())
		Kit.text({ Name = "Who", Text = Format.escape(s.who), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 4, Parent = g })
		Kit.text({ Name = "Text", Text = Format.escape(s.text), FontFace = F.ui, TextSize = 14, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 4, Parent = g })
		Kit.text({ Name = "GrowHead", Text = "What can grow", FontFace = F.uiBold, TextSize = 14, TextColor3 = C.accentHi, LayoutOrder = 3, ZIndex = 4, Parent = g })
		Kit.text({ Name = "Grow", Text = Format.escape(s.grow), FontFace = F.ui, TextSize = 14, TextColor3 = C.text, LayoutOrder = 4, ZIndex = 4, Parent = g })
	end

	-- EACH OF THEM: two beside each other where there's room
	local living, gone = {}, {}
	for _, p in v.people or {} do
		table.insert(if p.alive then living else gone, p)
	end
	if #living > 0 then
		Kit.section(content, "Who they are", at(), if wide then "Tap a face to see everything about them" else nil, "family")
		local cols = new("Frame", { Name = "People", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = at(), ZIndex = 3, Parent = content }, { Kit.list(if wide then 12 else 10, if wide then Enum.FillDirection.Horizontal else nil) })
		local columns, tall = {}, { 0, 0 }
		for i = 1, if wide then 2 else 1 do
			columns[i] = new("Frame", { Name = "Column" .. i, BackgroundTransparency = 1, Size = UDim2.new(if wide then 0.5 else 1, if wide then -6 else 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, ZIndex = 3, Parent = cols }, { Kit.list(10) })
		end
		for i, p in living do
			-- (the shorter column takes the next one)
			local c = if wide and tall[2] < tall[1] then 2 else 1
			tall[c] += 5 + (if p.worry then 3 else 0) + #(p.does or {})
			person(ctx, columns[c], p, rels[p.id], i, act)
		end
	end

	-- WHAT THEY LEFT, and the ones who are gone
	if #(v.keep or {}) > 0 then
		Kit.section(content, "What they left you", at(), nil, "goals")
		local g = panel(content, "Kept", at())
		for i, k in v.keep do
			local f = new("Frame", { Name = "Keep" .. i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, ZIndex = 4, Parent = g }, { Kit.list(2) })
			Kit.text({ Name = "Name", Text = "<b>" .. Format.escape(k.name) .. "</b>  " .. Format.color(Format.escape("from " .. tostring(k.who) .. (if k.at then ", when you were " .. k.at else "")), C.faint), FontFace = F.ui, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 4, Parent = f })
			Kit.text({ Name = "Does", Text = Format.escape(k.does .. (if k.on then "." else ". Put away: four count at once.")), FontFace = F.uiMedium, TextSize = 13, TextColor3 = if k.on then C.good else C.faint, LayoutOrder = 2, ZIndex = 4, Parent = f })
			Kit.text({ Name = "Story", Text = Format.escape(k.story), FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = 4, Parent = f })
		end
	end
	if v.before then
		Kit.section(content, "Before you", at(), nil, "past")
		local g = panel(content, "Before", at())
		Kit.text({ Name = "Name", Text = "<b>" .. Format.escape(v.before.name) .. "</b>  " .. Format.color(Format.escape(v.before.call), C.faint), FontFace = F.ui, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 4, Parent = g })
		Kit.text({ Name = "Text", Text = Format.escape(v.before.text), FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 4, Parent = g })
	end
	if #gone > 0 then
		Kit.section(content, "Gone", at())
		local g = panel(content, "Gone", at())
		for i, p in gone do
			Kit.text({ Name = "Gone" .. i, Text = "<b>" .. Format.escape(p.call .. (if p.call ~= p.name then ", " .. p.name else "")) .. "</b>  " .. Format.color(Format.escape(tostring(p.age or "")), C.faint) .. "\n" .. Format.escape(p.after or p.mem or ""), FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = i, ZIndex = 4, Parent = g })
		end
	end
end

function FamilyPage.open(ctx: any, layer: Instance)
	local Sheets = require(script.Parent:WaitForChild("Sheets")) :: any
	local life = ctx.state.life
	local sheet
	sheet = Sheets.open(layer, if life and life.family and life.family.name then "The " .. life.family.name .. " family" else "Your family", nil, { wide = true })
	sheet.hug()
	local function draw()
		FamilyPage.fill(ctx, sheet.content, ctx.state.life, {
			with = function(relId: any, id: string)
				ctx.actions.interact(relId, id)
				if not sheet.isClosed() then
					draw()
				end
			end,
			look = function(rel: any)
				if ctx.actions.openPerson then
					ctx.actions.openPerson(rel)
				end
			end,
		})
	end
	draw()
	return sheet
end

return FamilyPage
