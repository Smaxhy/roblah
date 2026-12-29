--[[
	A CLASS'S MONARCHS, side by side (four of them: two and two; stacked on a phone): an emblem, one sentence on how it
	plays, its ultimate and what it needs. Hunter/Crowns has the words.

		CrownCards.draw(parent, { class, z, order, narrow, chosen = subclass id?, crowned = boolean?,
			under = (card, crown, color) -> ()? })                 under: more of the caller's own
		CrownCards.need(parent, ladder, z, order)                  Hard or Extreme, said plainly
		CrownCards.emblem(id, size, color) -> Frame
		CrownCards.count(class) -> n, "three"      how many paths a class has, and the word for it
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent:WaitForChild("Theme"))
local Emblem = require(script.Parent:WaitForChild("Emblem")) :: any
local Kit = require(script.Parent:WaitForChild("NpcProfile")).kit
local F, C = Theme.fonts, Kit.C
local make = Kit.make
local WHITE = Color3.new(1, 1, 1)

local CrownCards = {}

-- the emblems: 24 x 24, like UI/Emblem's (L a line, O a disc, B a box)
do
	local function L(x1: number, y1: number, x2: number, y2: number, i: string?, w: string?): any
		return { t = "L", x1 = x1, y1 = y1, x2 = x2, y2 = y2, i = i or "l", w = w }
	end
	local function O(x: number, y: number, w: number, h: number, i: string, outline: boolean?): any
		return { t = "R", x = x, y = y, w = w, h = h, i = i, o = 1, s = if outline then "n" else nil }
	end
	local function B(x: number, y: number, w: number, h: number, i: string): any
		return { t = "R", x = x, y = y, w = w, h = h, i = i }
	end
	local MARKS: { [string]: { any } } = {
		blade_master = { L(12, 2, 12, 17, "a", "b"), L(9, 16, 15, 16), L(12, 17, 12, 22), L(5, 7, 5, 18, "a", "b"), L(3, 17, 7, 17), L(19, 7, 19, 18, "a", "b"), L(17, 17, 21, 17) },
		iron_breaker = { B(12.5, 11, 15, 5, "a"), L(2, 9.5, 6, 11, "a", "b"), B(12.5, 15, 6, 4, "a"), B(12.5, 19.5, 12, 4, "a"), L(12, 1.5, 12, 5.5), L(6.5, 2.5, 8.5, 6), L(17.5, 2.5, 15.5, 6) },
		wildheart = { L(5, 3, 8, 20, "a", "b"), L(11, 2, 14, 22, "a", "b"), L(17, 3, 20, 20, "a", "b"), L(3, 9, 5, 16), L(21, 4, 22, 9) },
		arcanist = { L(4, 16, 8, 5), L(8, 5, 18, 5), L(18, 5, 20, 15), L(20, 15, 12, 21), L(12, 21, 4, 16), O(4, 16, 4, 4, "a"), O(8, 5, 4, 4, "a"), O(18, 5, 4, 4, "a"), O(20, 15, 4, 4, "a"), O(12, 21, 4, 4, "a") },
		tempest_weaver = { L(4.5, 3, 4.5, 9), L(1.5, 6, 7.5, 6), L(16.5, 18, 22.5, 18), L(15, 2, 9, 12, "a", "b"), L(9, 12, 15, 12, "a", "b"), L(15, 12, 9, 22, "a", "b") },
		emberwright = { O(12, 14.5, 11, 13, "a"), O(12, 7, 6, 9, "a"), O(12, 17, 5, 7, "h"), O(3.5, 18.5, 4, 6, "a"), O(20.5, 18.5, 4, 6, "a") },
		gravecaller = { L(4, 21, 5, 11, "l", "b"), L(5, 11, 11, 5, "l", "b"), L(20, 21, 19, 11, "l", "b"), L(19, 11, 13, 5, "l", "b"), L(12, 4, 12, 9), O(12, 14, 7, 8.5, "a"), O(12, 14, 3, 4, "h"), L(8, 20.5, 16, 20.5, "a", "b") },
		phantom = { O(11, 12, 17, 17, "a"), O(15, 9.5, 13, 13, "k"), L(12, 18, 21, 18), L(15, 21, 20, 21) },
		venom_dancer = { O(12, 7, 6, 6, "a"), L(12, 1, 12, 5, "a", "b"), O(6, 17.5, 6, 6, "a"), L(6, 11.5, 6, 15.5, "a", "b"), O(18, 17.5, 6, 6, "a"), L(18, 11.5, 18, 15.5, "a", "b"), L(9, 17.5, 15, 17.5) },
		rimeblade = { L(12, 2, 12, 22, "a", "b"), L(3.5, 7, 20.5, 17, "a", "b"), L(3.5, 17, 20.5, 7, "a", "b"), L(9, 3, 12, 6), L(15, 3, 12, 6), L(9, 21, 12, 18), L(15, 21, 12, 18) },
		sentinel = { L(2, 20, 8.5, 8, "a", "b"), L(8.5, 8, 12, 14, "a", "b"), L(11, 15.5, 15.5, 4, "a", "b"), L(15.5, 4, 22, 20, "a", "b"), L(2, 20.5, 22, 20.5), L(13.5, 8.5, 17.5, 9) },
		bulwark = { L(4, 5, 12, 2, "a", "b"), L(12, 2, 20, 5, "a", "b"), L(4, 5, 4, 12, "a", "b"), L(20, 5, 20, 12, "a", "b"), L(4, 12, 12, 22, "a", "b"), L(20, 12, 12, 22, "a", "b"), L(12, 6, 12, 16), L(8, 10, 16, 10) },
		tidewall = { L(2, 9, 7, 4, "a", "b"), L(7, 4, 12, 9, "a", "b"), L(12, 9, 17, 4, "a", "b"), L(17, 4, 22, 9, "a", "b"), L(2, 15, 7, 10), L(7, 10, 12, 15), L(12, 15, 17, 10), L(17, 10, 22, 15), L(3, 20, 21, 20, "a", "b") },
		marksman = { O(12, 12, 18, 18, "l", true), O(12, 12, 8, 8, "a", true), O(12, 12, 3, 3, "a"), L(12, 1, 12, 6, "a", "b"), L(12, 18, 12, 23, "a", "b"), L(1, 12, 6, 12, "a", "b"), L(18, 12, 23, 12, "a", "b") },
		pathfinder = { L(2, 7, 16, 7, "a", "b"), L(16, 7, 19.5, 3.5, "a", "b"), L(5, 12, 22, 12, "a", "b"), L(2, 17, 14, 17, "a", "b"), L(14, 17, 17.5, 20.5, "a", "b"), L(1, 12, 3, 12) },
		beastcaller = { L(4, 5, 4, 21), B(6.7, 8, 4, 6, "a"), L(11, 2, 11, 21), B(14, 5.5, 4.6, 7, "a"), L(18, 5, 18, 21), B(20.6, 8, 4, 6, "a") },
		lifebinder = { O(12, 5.5, 6, 6, "a"), O(18.2, 10, 6, 6, "a"), O(15.8, 17.3, 6, 6, "a"), O(8.2, 17.3, 6, 6, "a"), O(5.8, 10, 6, 6, "a"), O(12, 12, 5, 5, "h") },
		exorcist = { O(12, 12, 9, 9, "a"), L(12, 1.5, 12, 5), L(12, 19, 12, 22.5), L(1.5, 12, 5, 12), L(19, 12, 22.5, 12), L(4.5, 4.5, 7, 7), L(17, 17, 19.5, 19.5), L(4.5, 19.5, 7, 17), L(17, 7, 19.5, 4.5) },
		choirwarden = { L(9, 5, 9, 17, "a", "b"), L(9, 5, 19, 3, "a", "b"), L(19, 3, 19, 15, "a", "b"), O(6.8, 17.5, 5.5, 4.5, "a"), O(16.8, 15.5, 5.5, 4.5, "a"), L(9, 8.5, 19, 6.5) },
	}
	for id, ops in MARKS do
		Emblem.add("crown." .. id, { c = { 232, 186, 74 }, ops = ops })
	end
	CrownCards.marks = MARKS
end

local function colorOf(c: any): Color3
	return Color3.fromRGB(c.color.core[1], c.color.core[2], c.color.core[3])
end

function CrownCards.emblem(id: string, size: number, color: Color3?): Frame
	return Emblem.make("crown." .. id, size, color)
end

function CrownCards.of(class: string?): { any }
	local Crowns = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Crowns")) :: any
	return Crowns.of(class)
end

local WORDS = { "one", "two", "three", "four", "five", "six" }
function CrownCards.count(class: string?): (number, string)
	local n = #CrownCards.of(class)
	return n, WORDS[n] or tostring(n)
end

-- Hard or Extreme: what this life can do, in plain words (ladder: server/HunterLive/Upgrades' view)
function CrownCards.need(parent: Instance, ladder: any, z: number, order: number): TextLabel
	local v = ladder or {}
	local ok = v.crownOpen
	local text = if ok == false
		then string.format("This life is on %s, so it can't reach a Monarch. A Monarch needs a life on Hard or Extreme: you choose that when you start a new life. S+ is still open to you here.", v.difficulty or "an easier difficulty")
		else string.format("A Monarch needs a life on Hard or Extreme%s, S rank and Hunter Level 450.", if ok then " (yours is on " .. tostring(v.difficulty) .. ")" else "")
	return Kit.label(parent, { Name = "CrownNeed", Text = text, FontFace = F.uiBold, TextSize = 13, TextColor3 = if ok == false then C.warn else C.sub, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = order, ZIndex = z })
end

function CrownCards.draw(parent: Instance, o: any): Frame
	local z, narrow = o.z or 4, o.narrow == true
	local all = CrownCards.of(o.class)
	local many = #all
	local row = make("Frame", { Name = o.name or "Crowns", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 1, ZIndex = z }, parent)
	if narrow then
		Kit.list(row, 8)
	else
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = many > 3, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalFlex = Enum.UIFlexAlignment.Fill, ItemLineAlignment = Enum.ItemLineAlignment.Stretch }, row)
	end
	-- (a share of the row each; four or more stand two to a row, or their words get no room)
	local share = if many > 3 then UDim2.new(0.5, -4, 0, 0) else UDim2.new(1 / math.max(1, many), -6, 0, 0)
	for i, c in all do
		local col = colorOf(c)
		local mine = o.chosen == c.id
		local card = make("Frame", { Name = (o.prefix or "Crown_") .. c.id, LayoutOrder = i, BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = if narrow then UDim2.new(1, 0, 0, 0) else share, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = z }, row)
		Kit.corner(card, 8)
		Kit.stroke(card, if mine then col else C.strokeHi, if mine then 2 else 1, if mine then 0.1 else 0.7)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE:Lerp(col, if mine then 0.45 else 0.16), WHITE:Lerp(Color3.new(), 0.28)) }, card)
		Kit.padding(card, 10, 10, 12, 10)
		Kit.list(card, 5)
		local size = if narrow then 44 else 60
		local top = make("Frame", { Name = "Mark", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 6), LayoutOrder = 1, ZIndex = z + 1 }, card)
		local mark = CrownCards.emblem(c.id, size, col)
		mark.AnchorPoint = Vector2.new(if narrow then 0 else 0.5, 0.5)
		mark.Position = UDim2.new(if narrow then 0 else 0.5, if narrow then 4 else 0, 0.5, 0)
		mark.ZIndex = z + 1
		mark.Parent = top
		local function line(name: string, text: string, order: number, color: Color3, px: number, face: any, into: Instance?, extra: any?): TextLabel
			local p = { Name = name, Text = text, RichText = true, FontFace = face, TextSize = px, TextColor3 = color, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, px + 3), LayoutOrder = order, ZIndex = z + 1 }
			for k, v in extra or {} do
				p[k] = v
			end
			return Kit.label(into or card, p)
		end
		local center = if narrow then nil else { TextXAlignment = Enum.TextXAlignment.Center }
		if narrow then
			-- (a phone: the title sits beside its emblem)
			line("Title", c.title, 1, col:Lerp(WHITE, 0.35), 15, F.display, top, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(size + 14, 0), Size = UDim2.new(1, -(size + 14), 1, 0), TextYAlignment = Enum.TextYAlignment.Center })
		else
			line("Title", c.title, 2, col:Lerp(WHITE, 0.35), 15, F.display, nil, center)
		end
		if c.way then
			line("Way", string.upper(c.way) .. (if mine then (if o.crowned then "  ·  YOUR CROWN" else "  ·  YOUR PATH") else ""), 3, C.text, 13, F.uiBold, nil, center)
		end
		line("Plays", c.plays, 4, C.text, 13, F.uiMedium)
		if c.ultimate then
			line("Ultimate", string.format("<b>Ultimate:</b> %s", c.ultimate), 5, C.text, 13, F.uiMedium)
		end
		line("Needs", "<b>Needs:</b> " .. c.needs .. ".", 6, C.sub, 13, F.uiMedium)
		if o.under then
			o.under(card, c, col)
		end
	end
	return row
end

return CrownCards
