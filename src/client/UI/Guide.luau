--[[
	The guidebook: how to play and what everything does.
		Guide.open(ctx, layer, startSection?) -> sheet
	The pages come from the server (handlers.guide, built from the content pack), so what it
	says about stats, statuses, talents, gear, books, careers and factions is always true.
	A tab per section, and a search box that looks through every page.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Sheets = require(script.Parent.Sheets)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local Guide = {}

local function clear(frame: Instance)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function entryCard(parent: Instance, order: number, e)
	local color = if e.color then Theme.rgb(e.color) else C.stroke
	local card = new("Frame", {
		Name = "Entry",
		BackgroundColor3 = C.panelHi,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, { Kit.corner(8), Kit.padding(11, 14, 12, 14), Kit.list(4) })
	local titleText = Format.escape(e.title or "")
	if e.tag then
		titleText ..= "   " .. Format.color(string.upper(Format.escape(e.tag)), if e.color then color else C.faint)
	end
	Kit.text({ Text = titleText, FontFace = F.title, TextSize = Theme.type.head, LayoutOrder = 1, ZIndex = 2, Parent = card })
	if e.sub then
		Kit.text({ Text = Format.escape(e.sub), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 2, ZIndex = 2, Parent = card })
	end
	if e.text and e.text ~= "" then
		Kit.text({ Text = Format.escape(e.text), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = 2, Parent = card })
	end
	return card
end

function Guide.open(ctx, layer: Instance, startSection: string?)
	-- (what the pack calls it: the Hunter style's is the Guide)
	local book = Theme.word("guide", "Guidebook")
	local sheet = Sheets.open(layer, book, nil, { tall = true, center = true, tabs = true, maxWidth = 720 })
	local content = sheet.content
	-- (its parts stand in the head, under its line, as in every other window)
	local tabs = Kit.tabs({ parent = sheet.tabRow or content, name = "GuideTabs", order = 1, zIndex = 3, size = if sheet.tabRow then UDim2.fromScale(1, 1) else nil })
	local search: any = new("TextBox", {
		Name = "Search",
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 40),
		Text = "",
		PlaceholderText = "Search the " .. string.lower(book),
		PlaceholderColor3 = C.faint,
		ClearTextOnFocus = false,
		FontFace = F.uiMedium,
		TextSize = 14,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
		ZIndex = 2,
		Parent = content,
	}, { Kit.corner(8), Kit.padding(0, 12, 0, 12), Kit.stroke(C.strokeHi, 1, 0.8) })
	local body = new("Frame", {
		Name = "Page",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 3,
		ZIndex = 2,
		Parent = content,
	}, { Kit.list(8) })

	local guide = nil
	local current = startSection

	local function showSection(id: string?)
		clear(body)
		if not guide then
			Kit.text({ Text = "Opening the " .. string.lower(book) .. "...", FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.sub, ZIndex = 2, Parent = body })
			return
		end
		local sec = guide.sections[1]
		for _, s in guide.sections do
			if s.id == id then
				sec = s
			end
		end
		current = sec.id
		tabs.set(sec.id)
		if sec.intro then
			Kit.text({ Text = Format.escape(sec.intro), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 0, ZIndex = 2, Parent = body })
		end
		for i, e in sec.entries do
			entryCard(body, i, e)
		end
		content.CanvasPosition = Vector2.new(0, 0)
	end

	local function showSearch(q: string)
		clear(body)
		q = string.lower(q)
		local n = 0
		for _, sec in guide.sections do
			for _, e in sec.entries do
				local hay = string.lower((e.title or "") .. " " .. (e.tag or "") .. " " .. (e.sub or "") .. " " .. (e.text or ""))
				if string.find(hay, q, 1, true) then
					n += 1
					if n <= 40 then
						local card = entryCard(body, n, e)
						Kit.text({ Text = string.upper(sec.name), FontFace = F.displayMed, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 0, ZIndex = 2, Parent = card })
					end
				end
			end
		end
		if n == 0 then
			Kit.empty(body, "Nothing in the " .. string.lower(book) .. " matches that. Try a shorter word.", 1)
		elseif n > 40 then
			Kit.text({ Text = string.format("%d more. Try a longer search.", n - 40), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 99, ZIndex = 2, Parent = body })
		end
	end

	search:GetPropertyChangedSignal("Text"):Connect(function()
		if not guide then
			return
		end
		local q = search.Text
		if #q >= 2 then
			showSearch(q)
		else
			showSection(current)
		end
	end)

	showSection(nil)
	ctx.actions.loadGuide(function(g)
		if sheet.isClosed() or not g then
			return
		end
		guide = g
		for _, s in g.sections do
			tabs.add(s.id, string.upper(s.name), function(id)
				search.Text = ""
				showSection(id)
			end)
		end
		showSection(current)
	end)
	return sheet
end

return Guide
