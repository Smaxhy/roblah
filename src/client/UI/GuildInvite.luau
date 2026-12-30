--[[
	A GUILD'S LETTER (BitLeveling): when a guild scouts you (gd_recruit) or another guild tries
	to take you from yours (gd_poach), the card comes with the letter itself, over it: the crest
	pressed into the wax, the guild's name, its tier and its grade, where its hall is, the master
	who signed it standing there (their R6 figure, turning a little), the letter's words, and
	THE OFFER laid out: your role and title, the pay against what you earn now, the Gates you'd
	go into, the perks, what the guild is known for, and its name over the years. Its buttons
	answer the card: SIGN, SAY NO (or STAY), and ASK FOR MORE (a charisma check, the card's own).
	READ AS A CARD puts the letter aside; the card is still there.

		GuildInvite.show(playerGui, call, { pending, answer(index) -> res?, apply?, toast?, crest })
		GuildInvite.close()          GuildInvite.isOpen()

	Its own layer (ScreenGui "LifeSimInvite", over the cards): client/App counts it as a screen
	that's open. The offer is the server's (Games/BitLeveling/Guilds.offerView, in gdView); the
	letter's long words (hall, motto) are GuildList's, read here.
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Layers = require(script.Parent:WaitForChild("Layers")) :: any -- (one window at a time)
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local GuildInvite = {}
local layer: ScreenGui? = nil
local shown: Frame? = nil

local WHITE = Color3.new(1, 1, 1)
local GOLD = Theme.tint.gold
local GREEN = Theme.tint.green
local TIER_COLORS = {
	small = Theme.tint.green,
	mid = Theme.tint.blue,
	major = Theme.tint.violet,
	top = Theme.tint.gold,
}

local function rgb(t: any, fallback: Color3): Color3
	if typeof(t) == "Color3" then
		return t
	end
	if type(t) == "table" and t[1] then
		return Color3.fromRGB(t[1], t[2], t[3])
	end
	return fallback
end
-- (the band's guild colour, deep enough for its white name: UI/GuildUi.deep's rule)
local function deep(color: Color3): Color3
	local lum = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	return color:Lerp(Color3.new(0, 0, 0), math.clamp(0.35 + (lum - 0.5) * 0.8, 0.35, 0.62))
end
local function num(n: number?): string
	local s = tostring(math.floor(n or 0))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return out
end

-- the card's words with every {token} filled, as Sim:render fills a card: the offer's own
-- tokens first (Guilds.offerView sends the ones the card was queued with), then the guild's
-- names; a token nobody knows goes rather than show its braces
local function fill(text: any, tokens: { [string]: any }): string
	local s = tostring(text or "")
	if not string.find(s, "{", 1, true) then
		return s
	end
	s = string.gsub(s, "{(%w+)}", function(k)
		local v = tokens[k]
		return if v ~= nil then tostring(v) else ""
	end)
	s = string.gsub(s, " +([,%.!?;:])", "%1")
	s = string.gsub(s, "  +", " ")
	return s
end
GuildInvite._fill = fill

local function tokensOf(offer: any): { [string]: any }
	local g = offer.guild or {}
	local master = g.master or {}
	local t = {
		gdOther = g.name,
		gdOtherShort = g.short or g.name,
		gdOtherMaster = master.name,
		gdOtherTier = if g.tierName then string.lower(tostring(g.tierName)) else nil,
	}
	for k, v in offer.tokens or {} do
		t[k] = v
	end
	return t
end

function GuildInvite.close()
	if shown then
		local f = shown
		shown = nil
		pcall(function()
			f:Destroy()
		end)
	end
	if layer then
		layer.Enabled = false
	end
end
function GuildInvite.isOpen(): boolean
	return shown ~= nil and shown.Parent ~= nil
end

local function layerIn(playerGui: Instance): ScreenGui
	local g = playerGui:FindFirstChild("LifeSimInvite") :: ScreenGui?
	if not g then
		g = new("ScreenGui", { Name = "LifeSimInvite", DisplayOrder = 12, IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui }) :: any
	end
	(g :: ScreenGui).Enabled = true
	layer = g
	return g :: ScreenGui
end

-- the letter itself, from the offer (offerView) and the card (its words and its choices)
local function build(gui: ScreenGui, offer: any, opts: any): Frame
	local pending = opts.pending or {}
	local g = offer.guild or {}
	-- the card's words: the server's (offerView renders the card with the offer's names in it),
	-- else the card's own; either way no {token} is left showing
	local tokens = tokensOf(offer)
	local words = offer.words or {}
	local function choiceLabel(i: number, ch: any): string
		local idx = ch.index or i
		return fill((words.labels and words.labels[idx]) or ch.label or "?", tokens)
	end
	local function choiceHint(i: number, ch: any): string?
		local idx = ch.index or i
		local h = (words.hints and words.hints[idx]) or ch.hint
		return if h then fill(h, tokens) else nil
	end
	local color = rgb(g.color, C.accent)
	local color2 = rgb(g.color2, C.panelLo)
	local narrow = false
	pcall(function()
		narrow = gui.AbsoluteSize.X > 1 and gui.AbsoluteSize.X < 700
	end)
	local static = nil
	pcall(function()
		local GuildUi = require(script.Parent:WaitForChild("GuildUi") :: any)
		static = GuildUi.static(g.id)
	end)
	local Z = 2
	local scrim = new("Frame", { Name = "Invite", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.3, Size = UDim2.fromScale(1, 1), Active = true, Parent = gui })
	local panel = new("Frame", {
		Name = "Letter",
		AnchorPoint = Vector2.new(0.5, 0.5),
		-- (a phone's letter starts under the top bar, where the game's buttons sit, like every sheet)
		Position = if narrow then UDim2.new(0.5, 0, 0.5, 8) else UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.95, 0, if narrow then 0.88 else 0.92, 0),
		BackgroundColor3 = C.panel,
		ZIndex = Z,
		Parent = scrim,
	}, {
		new("UISizeConstraint", { MaxSize = Vector2.new(640, 760) }),
		Kit.corner(12),
		Kit.stroke(color, 2, 0.15),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Theme.tint.sub) }),
	})
	Layers.open(scrim, { kind = "card" })
	Motion.enter(panel)
	-- the guild's band across the top, its colours
	local band = new("Frame", { Name = "Band", BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, if narrow then 96 else 108), ZIndex = Z, Parent = panel }, {
		Kit.corner(12),
		new("UIGradient", { Rotation = 0, Color = ColorSequence.new(deep(color), color2:Lerp(Color3.new(0, 0, 0), 0.55)) }),
	})
	-- (the band's lower corners squared off)
	new("Frame", { Name = "Square", BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 14), ZIndex = Z, Parent = band }, {
		new("UIGradient", { Rotation = 0, Color = ColorSequence.new(deep(color), color2:Lerp(Color3.new(0, 0, 0), 0.55)) }),
	})
	-- the wax seal: the crest on a disc
	local sealSize = if narrow then 70 else 84
	local seal = new("Frame", { Name = "Seal", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(sealSize, sealSize), BackgroundColor3 = color2:Lerp(Color3.new(0, 0, 0), 0.35), ZIndex = Z + 1, Parent = band }, {
		Kit.round(),
		Kit.stroke(color:Lerp(WHITE, 0.3), 2, 0.1),
	})
	local crestFn = opts.crest
	if crestFn then
		local cr = crestFn(g, sealSize - 14)
		cr.AnchorPoint = Vector2.new(0.5, 0.5)
		cr.Position = UDim2.fromScale(0.5, 0.5)
		cr.Parent = seal
		Kit.raise(cr, Z + 2)
	end
	local head = new("Frame", { Name = "Head", BackgroundTransparency = 1, Position = UDim2.fromOffset(sealSize + 28, 10), Size = UDim2.new(1, -(sealSize + 40), 1, -16), ZIndex = Z + 1, Parent = band }, {
		new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
	})
	local kicker = if offer.kind == "poach" then "AN OFFER FROM" else "A LETTER FROM"
	new("TextLabel", { Name = "Kicker", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), Text = kicker, TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.display, TextSize = 12, TextColor3 = WHITE, TextTransparency = 0.25, LayoutOrder = 1, ZIndex = Z + 1, Parent = head })
	new("TextLabel", { Name = "GuildName", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 24 else 30), Text = tostring(g.name or "A guild"), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, FontFace = F.title, TextColor3 = WHITE, LayoutOrder = 2, ZIndex = Z + 1, Parent = head }, {
		new("UITextSizeConstraint", { MaxTextSize = if narrow then 22 else 28 }),
	})
	local tags = new("Frame", { Name = "Tags", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 3, ZIndex = Z + 1, Parent = head }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
	})
	local grade = HunterUi.rankBadge(g.grade or 1, 24)
	grade.LayoutOrder = 1
	grade.Parent = tags
	Kit.raise(grade, Z + 2)
	local function tag(text: string, c: Color3, order: number)
		new("TextLabel", { Name = "Tag", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = string.upper(text), TextColor3 = c, FontFace = F.display, TextSize = 12, LayoutOrder = order, ZIndex = Z + 2, Parent = tags }, { Kit.round(), Kit.padding(0, 8, 0, 8), Kit.stroke(c, 1, 0.4) })
	end
	tag(tostring(g.tierName or g.tier or "guild"), TIER_COLORS[g.tier or ""] or WHITE, 2)
	if not narrow then
		tag((require(script.Parent:WaitForChild("GuildPage")) :: any).city(g), WHITE, 3)
	end
	if (g.sRanks or 0) > 0 then
		tag(if g.sRanks == 1 then "1 S-rank" else tostring(g.sRanks) .. " S-ranks", GOLD, 4)
	end

	-- the rest scrolls (a phone's letter is long)
	local bandH = if narrow then 96 else 108
	local footH = if narrow then 150 else 92
	local scroll = new("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, bandH),
		Size = UDim2.new(1, 0, 1, -(bandH + footH)),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = color,
		ZIndex = Z,
		Parent = panel,
	}, {
		Kit.padding(14, 18, 14, 18),
		new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local order = 0
	local function o(): number
		order += 1
		return order
	end
	local function text(parent: Instance, name: string, t: string, size: number, c: Color3, font: any, ord: number?): TextLabel
		return new("TextLabel", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, RichText = true, TextWrapped = true, Text = t, TextXAlignment = Enum.TextXAlignment.Left, FontFace = font, TextSize = size, TextColor3 = c, LayoutOrder = ord or o(), ZIndex = Z, Parent = parent }) :: TextLabel
	end
	-- the master who signed it, and the letter's words beside them
	local master = g.master or {}
	local top = new("Frame", { Name = "FromMaster", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o(), ZIndex = Z, Parent = scroll })
	local pw = if narrow then 116 else 150
	local ph = if narrow then 140 else 196
	local figure = new("Frame", { Name = "Master", BackgroundColor3 = C.panelLo, Size = UDim2.fromOffset(pw, ph + 40), ZIndex = Z, Parent = top }, { Kit.corner(10), Kit.stroke(color, 1, 0.45) })
	-- (head to feet, the way every named person is drawn: GuildUi.masterLook, GuildUi.figure)
	pcall(function()
		local GuildUi = require(script.Parent:WaitForChild("GuildUi") :: any)
		GuildUi.figure(figure, GuildUi.masterLook(static or g.id, master), { name = "MasterPortrait", size = UDim2.fromOffset(pw - 8, ph - 4), position = UDim2.fromOffset(4, 4), zIndex = Z + 1, cornerRadius = 8 })
	end)
	-- (their name and role at a size you can read: they wrap, and the caption grows upward)
	local mName = new("Frame", { Name = "Caption", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -5), Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = Z + 1, Parent = figure }, {
		new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	new("TextLabel", { Name = "MasterName", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 15), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Text = tostring(master.name or "?"), FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, ZIndex = Z + 1, Parent = mName })
	local cls = (Theme.classes[master.class or ""] and Theme.classes[master.class or ""].name) or tostring(master.class or "")
	new("TextLabel", { Name = "MasterRole", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 13), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Text = string.format("GUILD MASTER · %s-RANK %s", Theme.rankLetters[math.clamp(master.rank or 1, 1, 6)], string.upper(cls)), FontFace = F.display, TextSize = 12, TextColor3 = Theme.rankColor(master.rank or 1), LayoutOrder = 2, ZIndex = Z + 1, Parent = mName })
	local letterWords = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(pw + 14, 0), Size = UDim2.new(1, -(pw + 14), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = Z, Parent = top }, {
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	text(letterWords, "Title", fill(words.title or pending.title, tokens), if narrow then 16 else 19, color:Lerp(WHITE, 0.35), F.title, 1)
	text(letterWords, "LetterText", fill(words.text or pending.text, tokens), if narrow then 12 else 14, C.text, F.serif or F.uiMedium, 2)
	local motto = static and static.motto
	if motto and motto ~= "" then
		text(letterWords, "Motto", string.format('<i>"%s"</i>', motto), 12, C.sub, F.serif or F.uiMedium, 3)
	end
	-- THE OFFER
	new("TextLabel", { Name = "OfferHeading", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Text = "THE OFFER", TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.display, TextSize = 14, TextColor3 = GOLD, LayoutOrder = o(), ZIndex = Z, Parent = scroll })
	local terms = new("Frame", { Name = "Terms", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o(), ZIndex = Z, Parent = scroll }, {
		new("UIGridLayout", { CellSize = if narrow then UDim2.new(0.5, -5, 0, 62) else UDim2.new(1 / 3, -7, 0, 66), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local function term(name: string, label: string, value: string, sub: string?, c: Color3?, ord: number)
		local cell = new("Frame", { Name = name, BackgroundColor3 = C.panelHi, LayoutOrder = ord, ZIndex = Z, Parent = terms }, { Kit.corner(8), Kit.stroke(c or color, 1, 0.55), Kit.padding(7, 10, 7, 10) })
		new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 13), Text = label, TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.display, TextSize = 12, TextColor3 = C.faint, ZIndex = Z, Parent = cell })
		new("TextLabel", { Name = "Value", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 22), RichText = true, Text = value, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, FontFace = F.display, TextColor3 = c or C.text, ZIndex = Z, Parent = cell }, { new("UITextSizeConstraint", { MaxTextSize = 17 }) })
		if sub then
			new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 14), RichText = true, Text = sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, ZIndex = Z, Parent = cell })
		end
	end
	term("Role", "YOUR ROLE", string.upper(tostring(offer.role or "Recruit")), offer.title and tostring(offer.title) or offer.career, color:Lerp(WHITE, 0.3), 1)
	local pay = offer.salary or 0
	local payNote = "a year, to start"
	if offer.current and offer.current > 0 then
		local diff = pay - offer.current
		if diff > 0 then
			payNote = string.format('<font color="' .. Kit.tone.good .. '">+%s</font> on what you earn now', num(diff))
		elseif diff < 0 then
			payNote = string.format('<font color="' .. Kit.tone.bad .. '">%s</font> on what you earn now', num(diff))
		else
			payNote = "what you earn now"
		end
	end
	term("Salary", "SALARY", num(pay) .. " M", payNote, GOLD, 2)
	term("Grade", "ITS STRONGEST", string.format("%s-RANK", Theme.rankLetters[math.clamp(g.grade or 1, 1, 6)]), string.format("%s members", num(g.members)), Theme.rankColor(g.grade or 1), 3)
	-- the Gates, the perks, what it's known for
	local gatesBox = new("Frame", { Name = "Gates", BackgroundColor3 = C.panelHi, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o(), ZIndex = Z, Parent = scroll }, {
		Kit.corner(8),
		Kit.stroke(color, 1, 0.55),
		Kit.padding(9, 12, 9, 12),
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	text(gatesBox, "GatesLabel", "GATE ACCESS", 12, C.faint, F.display, 1)
	text(gatesBox, "GatesText", tostring(offer.gates or ""), 13, C.text, F.uiMedium, 2)
	local perksBox = new("Frame", { Name = "Perks", BackgroundColor3 = C.panelHi, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o(), ZIndex = Z, Parent = scroll }, {
		Kit.corner(8),
		Kit.stroke(color, 1, 0.55),
		Kit.padding(9, 12, 9, 12),
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	text(perksBox, "PerksLabel", "PERKS", 12, C.faint, F.display, 1)
	for i, p in offer.perks or {} do
		text(perksBox, "Perk", string.format('<font color="' .. Kit.tone.good .. '">+</font> %s', tostring(p)), 13, C.text, F.uiMedium, 1 + i)
	end
	local spec = new("Frame", { Name = "Specialty", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o(), ZIndex = Z, Parent = scroll })
	local specList = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = spec })
	pcall(function()
		(specList :: any).Wraps = true
	end)
	new("TextLabel", { Name = "SpecLabel", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, Text = "KNOWN FOR", FontFace = F.display, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 0, ZIndex = Z, Parent = spec })
	for i, sname in g.specialty or {} do
		new("TextLabel", { Name = "Spec", BackgroundColor3 = color, BackgroundTransparency = 0.8, Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, Text = string.upper(tostring(sname)), TextColor3 = color:Lerp(WHITE, 0.4), FontFace = F.display, TextSize = 12, LayoutOrder = i, ZIndex = Z, Parent = spec }, { Kit.round(), Kit.padding(0, 9, 0, 9), Kit.stroke(color, 1, 0.4) })
	end
	-- its name over the years, its hall
	local rep = new("Frame", { Name = "Reputation", BackgroundColor3 = C.panelLo, Size = UDim2.new(1, 0, 0, 96), LayoutOrder = o(), ZIndex = Z, Parent = scroll }, { Kit.corner(8), Kit.padding(8, 12, 8, 12) })
	pcall(function()
		local GuildUi = require(script.Parent:WaitForChild("GuildUi") :: any)
		GuildUi.trend(rep, g.trend, color:Lerp(WHITE, 0.2), UDim2.fromScale(1, 1), { labels = true, z = Z })
	end)
	local hq = static and static.hq
	if hq and hq ~= "" then
		text(scroll, "Hall", string.format('<font color="' .. Kit.tone.sub .. '">HEADQUARTERS</font>: %s', hq), 12, C.sub, F.uiMedium)
	end

	-- the answers, along the bottom
	local foot = new("Frame", { Name = "Answers", BackgroundColor3 = C.panelLo, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, footH), ZIndex = Z, Parent = panel }, {
		Kit.corner(12),
		Kit.padding(10, 14, 10, 14),
	})
	-- (a phone's hint takes two lines under the buttons rather than losing its end)
	local hintH = if narrow then 28 else 16
	local row = new("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -(hintH + 2)), ZIndex = Z, Parent = foot })
	local list = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = row })
	pcall(function()
		(list :: any).Wraps = true
	end)
	local answered = false
	local armed: TextButton? = nil
	local armedAt = 0
	-- (one main button, the menu's blue; a phone gives it a row of its own and the two others half each)
	local STYLE = { { "Accept", C.accent, "confirm" }, { "Decline", C.panelHi, "back" }, { "AskMore", C.panelHi, "confirm" } }
	local others = #(pending.choices or {}) - 1
	for i, ch in pending.choices or {} do
		local st = STYLE[i] or { "Choice" .. i, C.panelHi, "confirm" }
		local light = i == 1 or i == 3
		local b = new("TextButton", {
			Name = st[1],
			AutoButtonColor = false,
			Size = if not narrow then UDim2.fromOffset(0, 44) elseif i == 1 or others < 2 then UDim2.new(1, 0, 0, 44) else UDim2.new(0.5, -4, 0, 44),
			AutomaticSize = if narrow then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
			TextWrapped = narrow,
			BackgroundColor3 = st[2],
			Text = string.upper(choiceLabel(i, ch)),
			TextColor3 = if i == 1 then C.onAccent else C.text,
			FontFace = F.display,
			TextSize = if i == 1 then 14 else 13,
			LayoutOrder = if i == 1 then (if narrow then 0 else 3) elseif i == 2 then 1 else 2,
			ZIndex = Z + 1,
			Parent = row,
		}, { Kit.corner(8), Kit.padding(0, if narrow then 6 else 20, 0, if narrow then 6 else 20), Kit.stroke(if i == 1 then st[2]:Lerp(WHITE, 0.3) else C.stroke, 1, 0.2) })
		if ch.enabled == false then
			Motion.attach(b, { sound = st[3] })
			Motion.setEnabled(b, false)
		else
			Motion.attach(b, { sound = st[3] })
			b.Activated:Connect(function()
				if answered then
					return
				end
				if light then
					if armed ~= b or os.clock()-armedAt > 5 then
						armed, armedAt = b, os.clock()
						b.Text = if i == 3 then "JOIN IF WON?" else "CONFIRM JOIN?"
						task.delay(5,function()
							if b.Parent then b.Text = string.upper(choiceLabel(i,ch)) end
						end)
						return
					end
					if os.clock()-armedAt < .35 then return end
				end
				Motion.run(b, function()
					answered = true
					GuildInvite.close()
					if opts.answer then
						opts.answer(i)
					end
				end)
			end)
		end
	end
	local hintBits = {}
	for i, ch in pending.choices or {} do
		local hint = choiceHint(i, ch)
		if i == 3 and hint then
			table.insert(hintBits, hint .. " (a Charisma check)")
		end
	end
	new("TextLabel", { Name = "Hint", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, hintH), Text = table.concat(hintBits, ""), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = narrow, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, ZIndex = Z, Parent = foot })
	-- put it aside: the card is still under it
	local aside = new("TextButton", { Name = "ReadAsCard", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Text = "READ AS A CARD", TextColor3 = WHITE, FontFace = F.display, TextSize = 12, ZIndex = Z + 3, Parent = panel }, { Kit.round(), Kit.padding(0, 10, 0, 10) })
	Motion.attach(aside, { sound = "back" })
	local function putAside()
		Motion.run(aside, function()
			GuildInvite.close()
		end)
	end
	aside.Activated:Connect(putAside)
	-- (a small word on a phone: ten pixels over and under it take the press too)
	for _, up in if narrow then { true, false } else {} do
		local reach = new("TextButton", { Name = "Reach", Text = "", AutoButtonColor = false, Selectable = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, if up then 1 else 0), Position = UDim2.fromScale(0.5, if up then 0 else 1), Size = UDim2.new(1, 20, 0, 10), ZIndex = Z + 4, Parent = aside })
		reach.Activated:Connect(putAside)
	end
	return scrim
end

-- show the letter for the card on screen: the offer comes from gdView (a few tries: the client
-- may be busy with the update that brought the card)
function GuildInvite.show(playerGui: Instance, call: (string, any?) -> any, opts: any?): Frame?
	opts = opts or {}
	GuildInvite.close()
	local offer = opts.offer
	if not offer then
		for _ = 1, 8 do
			local res = call("gdView")
			if res and res.guilds then
				offer = res.guilds.offer
				break
			end
			task.wait(0.3)
		end
	end
	if not offer or not offer.guild then
		return nil
	end
	local gui = layerIn(playerGui)
	local f = build(gui, offer, opts)
	shown = f
	return f
end

return GuildInvite
