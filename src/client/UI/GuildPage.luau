--[[
	A GUILD'S PAGE (BitLeveling): the parts UI/GuildSheet puts together for your own guild and for
	any other one. Who its people are and what they wear is Games/BitLeveling/GuildPeople's; its
	record, place and friends come from the server (Guilds.page).

		GuildPage.people(body, def, order, { narrow, known? })   its people, standing in front of
		                                                         its crest: press one to read about them
		GuildPage.record(body, page, order, color, narrow)       cleared, lost, its place in the world
		GuildPage.steps(body, g, order, { color, ask })          YOUR GUILD: the five places, what each
		                                                         one gives, and ASK FOR IT
		GuildPage.ties(body, page, order, byId, openPage)        friends and rivals
		GuildPage.logo(def, size)                                its crest, from the players' logo kit
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local GuildPage = {}

local LETTERS = { "E", "D", "C", "B", "A", "S" }
local PART = { master = "MASTER", officer = "OFFICER", strike = "STRIKE TEAM", member = "MEMBER", recruit = "RECRUIT" }

-- (the shared rules, found the way UI/GuildUi finds GuildList)
local found: { [string]: any } = {}
local function shared(where: string, name: string): any?
	if found[name] == nil then
		found[name] = false
		pcall(function()
			local root = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
			local at = root
			for part in string.gmatch(where, "[^/]+") do
				at = at and at:FindFirstChild(part)
			end
			local m = at and at:FindFirstChild(name)
			if m then
				found[name] = require(m :: any)
			end
		end)
	end
	return found[name] or nil
end
local function People(): any?
	return shared("Games/BitLeveling", "GuildPeople")
end
GuildPage.People = People

-- where a guild is from, in a word or two: its part of Seoul, or its city
local PART_OF = { seoul_gangnam = "Seoul · Gangnam", seoul_mapo = "Seoul · Mapo", seoul_guro = "Seoul · Guro" }
function GuildPage.city(g: any): string
	local P = People()
	local d = P and g and P.byId[g.id]
	return PART_OF[g and g.home or ""] or (d and d.city) or tostring(g and g.home or "")
end
-- the streets of the walked city it looks after ("Market Street"), or nil: a guild from elsewhere
function GuildPage.streets(g: any): string?
	local P = People()
	local d = P and g and P.byId[g.id]
	local turf = d and P.turf(d)
	return if turf then P.STREET_NAMES[turf] else nil
end

function GuildPage.logo(def: any, size: number): Frame?
	local P, Logo = People(), shared("Hunter", "GuildLogo")
	local mine = P and def and P.byId[def.id]
	local logo = mine and P.logo(mine)
	if not logo or not Logo then
		return nil
	end
	local f = Logo.draw(nil, logo, { size = size })
	f.Name = "Crest"
	return f
end

local function rgb(t: any, but: Color3): Color3
	return if type(t) == "table" and t[1] then Color3.fromRGB(t[1], t[2], t[3]) elseif typeof(t) == "Color3" then t else but
end

-- ── its people, standing there ───────────────────────────────────────────────
function GuildPage.people(body: Instance, def: any, order: number, o: any): Frame?
	local P = People()
	if not P or not def then
		return nil
	end
	local list = P.members(def)
	local color, field = rgb(def.color, C.accent), rgb(def.color2, C.panelLo)
	local cols = if o.narrow then 3 else math.min(6, math.max(4, math.ceil(#list / 2)))
	local figH, capH = if o.narrow then 118 else 150, 50
	local rows = math.ceil(#list / cols)
	local rowH = figH + capH + 8
	local LINE = if o.narrow then 76 else 58 -- (who is picked, over them: seen from every row)
	local room = new("Frame", { Name = "People", BackgroundColor3 = field:Lerp(Color3.new(0, 0, 0), 0.45), ClipsDescendants = true, Size = UDim2.new(1, 0, 0, rows * rowH + LINE + 8), LayoutOrder = order, Parent = body }, {
		Kit.corner(12),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 160)) }), -- art: the light on the row of people
	})
	-- (the floor each row stands on, in its colour)
	for r = 1, rows do
		new("Frame", { Name = "Floor", BorderSizePixel = 0, BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.55), BackgroundTransparency = 0.45, Position = UDim2.fromOffset(0, LINE + (r - 1) * rowH + figH - 14), Size = UDim2.new(1, 0, 0, 22), ZIndex = 2, Parent = room }, {
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }),
		})
	end
	local words = new("TextLabel", { Name = "About", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.15, Size = UDim2.new(1, 0, 0, LINE), RichText = true, TextWrapped = true, Text = "", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = room }, { Kit.padding(6, 14, 6, 14) })
	local met = {}
	for _, k in o.known or {} do
		met[k.name] = k
	end
	local marks = {}
	local function pick(i: number)
		local m = list[i]
		local k = met[m.name]
		local role = tostring(m.role or PART[m.part] or "")
		words.Text = string.format("<b>%s</b>  %s", m.name, role) .. (if m.line then "\n" .. m.line else "") .. (if k then string.format("  <b>Bond %d</b>", k.bond or 0) else "")
		for j, s in marks do
			s.BackgroundTransparency = if j == i then 0.86 else 1
		end
	end
	local spots = {}
	for i, m in list do
		-- (the last row stands in the middle, however many are left)
		local r = (i - 1) // cols
		local inRow = if r == rows - 1 then #list - r * cols else cols
		local x = ((i - 1) % cols + 0.5) / cols + (cols - inRow) / cols / 2
		local spot = new("TextButton", { Name = "Person_" .. i, AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, LINE + r * rowH + 6), Size = UDim2.new(1 / cols, -4, 0, rowH - 4), ZIndex = 3, Parent = room }, { Kit.corner(8) })
		marks[i] = spot
		Motion.attach(spot :: any, { sound = "confirm" })
		spot.Activated:Connect(function()
			pick(i)
		end)
		local cap = new("Frame", { Name = "Caption", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, capH), ZIndex = 4, Parent = spot })
		new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), Text = m.name, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, FontFace = F.uiBold, TextSize = if o.narrow then 12 else 13, TextColor3 = C.text, ZIndex = 4, Parent = cap })
		new("TextLabel", { Name = "Rank", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, 0, 0, 15), RichText = true, Text = string.format('<font color="#%s">%s</font>  %s', Theme.rankColor(m.rank):ToHex(), LETTERS[math.clamp(m.rank, 1, 6)], PART[m.part] or ""), FontFace = F.display, TextSize = 12, TextColor3 = C.sub, ZIndex = 4, Parent = cap })
		spots[i] = spot
	end
	pick(1)
	-- (a body each: a few at a time, so opening the page never holds the screen up)
	task.spawn(function()
		local GuildUi = require(script.Parent:WaitForChild("GuildUi")) :: any
		for i, m in list do
			if not room.Parent then
				return
			end
			local desc = P.look(def, m)
			desc.seed, desc.name, desc.guild, desc.roster = i, m.name, def.id, m.roster
			local who = def.master
			if i == 1 and who and who.look then
				desc = GuildUi.masterLook(def, who)
			end
			GuildUi.figure(spots[i], desc, { name = "Figure", size = UDim2.new(1, 0, 0, figH), aspect = if o.narrow then 0.85 else 0.9, position = UDim2.fromOffset(0, 0), zIndex = 3, cornerRadius = 8 })
			local vp = spots[i]:FindFirstChild("Figure") :: any
			if vp then
				vp.BackgroundTransparency = 1
			end
			if i % 2 == 0 then
				task.wait()
			end
		end
	end)
	return room
end

-- ── what it has done ─────────────────────────────────────────────────────────
function GuildPage.record(body: Instance, page: any, order: number, color: Color3, narrow: boolean?): Frame
	local s = page.standing or {}
	local up = (s.was or 0) - (s.place or 0)
	local tiles = {
		{ "Gates cleared", tostring(page.cleared or 0), if (page.helped or 0) > 0 then string.format("%d by Hunters it let in", page.helped) else nil, C.text },
		{ "Gates lost", tostring(page.lost or 0), nil, C.text },
		{ "In the world", string.format("%d of %d", s.place or 0, s.of or 0), if up > 0 then string.format("Up %d this year", up) elseif up < 0 then string.format("Down %d this year", -up) else "Same as last year", if up > 0 then Theme.tint.green elseif up < 0 then Theme.tint.red else C.sub },
		{ "In its city", string.format("%d of %d", s.home or 0, s.homeOf or 0), nil, C.text },
	}
	local cols = if narrow then 2 else 4
	local f = new("Frame", { Name = "Record", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = body }, { Kit.list(6) })
	local grid = new("Frame", { Name = "Numbers", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 158 else 76), LayoutOrder = 1, Parent = f }, {
		new("UIGridLayout", { CellSize = UDim2.new(1 / cols, -6, 0, 76), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = cols }),
	})
	for i, t in tiles do
		local cell = new("Frame", { Name = "Number_" .. i, BackgroundColor3 = C.panelHi, LayoutOrder = i, Parent = grid }, { Kit.corner(8), Kit.padding(8, 12, 8, 12), Kit.list(1) })
		new("TextLabel", { Name = "What", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 15), Text = t[1], TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 1, Parent = cell })
		new("TextLabel", { Name = "Value", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), Text = t[2], TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.title, TextSize = 22, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.45), LayoutOrder = 2, Parent = cell })
		if t[3] then
			new("TextLabel", { Name = "Note", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 15), Text = t[3], TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.uiMedium, TextSize = 12, TextColor3 = t[4], LayoutOrder = 3, Parent = cell })
		end
	end
	-- (the last Gates of its own you had something to do with, or saw end)
	for i, e in page.log or {} do
		local text = if e.what == "helped" then "Cleared by a Hunter it let in" elseif e.what == "lost" then "Lost to a break" else "Cleared"
		local r = Kit.row({ parent = f, order = 1 + i, title = string.format("%s-rank Gate%s", LETTERS[math.clamp(e.rank or 1, 1, 6)], if e.place then ", " .. tostring(e.place) else ""), sub = if e.year then "Gate Year " .. tostring(e.year) else nil })
		Kit.status(r, text, if e.what == "lost" then "bad" else "good")
	end
	return f
end

-- ── your way up in it ────────────────────────────────────────────────────────
function GuildPage.steps(body: Instance, g: any, order: number, o: any): Frame
	local color = o.color
	local f = new("Frame", { Name = "Steps", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = body }, { Kit.list(6) })
	local gives = g.page and g.page.gives or {}
	-- (side by side where there is room, each a little higher than the last; under each other on a
	-- phone)
	local wide = not o.narrow
	local RISE = 9
	local count = math.max(1, #(g.ranks or {}))
	local stairs: any = f
	if wide then
		stairs = new("Frame", { Name = "Stairs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 142 + RISE * (count - 1)), LayoutOrder = 1, Parent = f })
	end
	for i, name in g.ranks or {} do
		local at, past = i == g.rank, i < (g.rank or 0)
		local lines = gives[i] or {}
		local r = new("Frame", { Name = "Step_" .. i, BackgroundColor3 = if at then color:Lerp(C.panel, 0.72) else C.panelHi, BackgroundTransparency = if i > (g.rank or 0) then 0.35 else 0, AnchorPoint = if wide then Vector2.new(0, 1) else Vector2.zero, Position = if wide then UDim2.new((i - 1) / count, if i == 1 then 0 else 3, 1, 0) else UDim2.new(), Size = if wide then UDim2.new(1 / count, -6, 1, -RISE * (count - i)) else UDim2.new(1, 0, 0, 0), AutomaticSize = if wide then Enum.AutomaticSize.None else Enum.AutomaticSize.Y, LayoutOrder = i, Parent = stairs }, { Kit.corner(8), Kit.padding(9, 12, 9, 12), Kit.list(if wide then 5 else 2) })
		new("TextLabel", { Name = "Place", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), RichText = true, Text = name .. (if at then '  <font size="12">You</font>' else ""), TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.uiBold, TextSize = 14, TextColor3 = if at then color:Lerp(Color3.new(1, 1, 1), 0.4) elseif past then C.text else C.sub, LayoutOrder = 1, Parent = r })
		for k, line in lines do
			new("TextLabel", { Name = "Gives", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Text = line, TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.uiMedium, TextSize = 13, TextColor3 = if at or past then C.text else C.sub, LayoutOrder = 1 + k, Parent = r })
		end
	end
	local n = g.next
	if n then
		local box = new("Frame", { Name = "Next", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 9, Parent = f }, { Kit.list(6) })
		if not n.ok then
			Kit.note(box, string.format("Next: %s. %s", tostring(n.title), tostring(n.why)), 1)
			local line = new("Frame", { Name = "Way", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 10), LayoutOrder = 2, Parent = box })
			HunterUi.bar(line, { value = math.clamp((n.favour or 0) / math.max(1, n.need or 1), 0, 1), color = color, height = 8, size = UDim2.new(1, 0, 0, 8), position = UDim2.fromOffset(0, 1) })
		else
			local b = Kit.button({ text = "BECOME " .. string.upper(tostring(n.title)), style = "primary", size = UDim2.new(1, 0, 0, 48), order = 1, parent = box, onClick = o.ask })
			b.Name = "Rise"
		end
	end
	return f
end

-- ── who it stands with, and against ──────────────────────────────────────────
function GuildPage.ties(body: Instance, page: any, order: number, byId: (string) -> any?, openPage: (string) -> ()): Frame
	local block = new("Frame", { Name = "Ties", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = body }, { Kit.list(6) })
	local function wall(title: string, note: string, ids: { string }, tone: Color3, at: number)
		local any_ = false
		for _, id in ids do
			any_ = any_ or byId(id) ~= nil
		end
		if not any_ then
			return
		end
		Kit.section(block, title, at, note)
		local row = new("Frame", { Name = title, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = at + 1, Parent = block })
		local l = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
		pcall(function()
			(l :: any).Wraps = true
		end)
		for i, id in ids do
			local g = byId(id)
			if g then
				local b = new("TextButton", { Name = "Guild_" .. id, AutoButtonColor = false, Text = "", Size = UDim2.fromOffset(170, 56), BackgroundColor3 = C.panelHi, LayoutOrder = i, Parent = row }, { Kit.corner(8), Kit.stroke(tone, 1, 0.5) })
				local cr = GuildPage.logo(g, 42)
				if cr then
					cr.Position = UDim2.fromOffset(7, 7)
					cr.Parent = b
				end
				new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(56, 10), Size = UDim2.new(1, -62, 0, 18), Text = tostring(g.short), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, Parent = b })
				new("TextLabel", { Name = "Tier", BackgroundTransparency = 1, Position = UDim2.fromOffset(56, 29), Size = UDim2.new(1, -62, 0, 15), Text = tostring(g.tierName), TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, Parent = b })
				Motion.attach(b :: any, { sound = "confirm" })
				b.Activated:Connect(function()
					Motion.run(b, function()
						openPage(id)
					end)
				end)
			end
		end
	end
	wall("Friends", "Their fee is less for you", page.friends or {}, Theme.tint.green, 1)
	wall("Rivals", "Their fee is more for you", page.rivals or {}, Theme.tint.red, 3)
	return block
end

return GuildPage
