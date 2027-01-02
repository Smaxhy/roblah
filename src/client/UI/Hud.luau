--[[
	Main life screen, styled as a case file: a FILE card header, the life log
	as a running report, segmented stat bars, and the action bar.
]]

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Sheets = require(script.Parent.Sheets)
local Format = require(script.Parent.Format)
local AvatarView = require(script.Parent.AvatarView)
local Celebrate = require(script.Parent.Celebrate)
local Emblem = require(script.Parent.Emblem)
local Tip = require(script.Parent.Tip)
local Layout = require(script.Parent.Layout)
local Feed = require(script.Parent.Feed)
local HunterUi = require(script.Parent.HunterUi)
-- (BitLeveling) job, home, family and mood, always in sight (UI/LifeStrip)
local LifeStrip = require(script.Parent.LifeStrip)
-- (the opening) NEXT GOAL: one clear thing to do now, and why (UI/NextGoal.luau)
local NextGoalUi = require(script.Parent.NextGoal)
local AheadUi = require(script.Parent:WaitForChild("Ahead")) :: any
-- (the Hunter style) a phone's file card: the name, the age, the class (and a row of chips when
-- there are any)
local HEAD_H = 84
-- (graphite) a phone's tabs are along the bottom, under the year button: DO, PEOPLE, GOALS, STATS,
-- MORE, the same five words a computer has over its right panel
local TABS_H = 54

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local MAX_LOG_ITEMS = 160
local SEGMENTS = 5 -- the tiers of a stat (a notch on its bar at each)

local Hud = {}
Hud.__index = Hud

-- (BitLeveling) a life's Hunter rank and class (UI/HunterUi)
Hud.rankOf = HunterUi.lifeRank
Hud.classOf = HunterUi.lifeClass
-- where a life is, in the Hunter style's words: the city, not a ward number and a side of a wall
local function placeText(info: any, life: any): string
	local word = (info.city and info.city.word) or "Ward"
	local lead = string.format("%s %d", word, life.district.number)
	local parts = if Theme.isHunter() then {} else { lead }
	local dname = life.district.name or ""
	if dname ~= "" and string.lower(dname) ~= string.lower(lead) then
		table.insert(parts, dname)
	end
	if not Theme.isHunter() then
		table.insert(parts, life.side.short)
	end
	if #parts == 0 then
		table.insert(parts, lead)
	end
	return string.upper(table.concat(parts, " · "))
end
local function fileText(life: any): string
	return string.upper(Theme.word("fileNo", "File")) .. " " .. string.format("%04d", life.fileNo or 0)
end

-- "Gate Year 13" -> "GATE YEAR ", 13 (a label without a number at the end has no dial)
local function splitYear(life: any): (string, number?)
	local label = life.yearLabel or ("Year " .. tostring(life.year))
	local word, num = string.match(label, "^(.-)(%-?%d+)$")
	if word and num then
		return string.upper(word), tonumber(num)
	end
	return string.upper(label), nil
end

-- AGE 9 · GATE YEAR 13 · NO WORK, in one row, its two numbers on odometers (UI/Motion) that roll
-- when a year passes
local function dialRow(props: any): any
	local size = props.textSize or 13
	local row = new("Frame", {
		Name = props.name or "Dials",
		BackgroundTransparency = 1,
		Position = props.position,
		Size = props.size,
		ClipsDescendants = true,
		Parent = props.parent,
	}, { Kit.list(0, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
	local function word(name: string, order: number, color: Color3?): TextLabel
		return Kit.caps({ Name = name, Text = "", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = size, TextColor3 = color or C.sub, LayoutOrder = order, Parent = row })
	end
	local o: any = { frame = row }
	if props.ageOnly then
		-- (the Hunter style's header says the age and nothing else: no year, no job, no dots)
		local layout = row:FindFirstChildOfClass("UIListLayout")
		if layout then
			layout.Padding = UDim.new(0, 6)
		end
		word("AgeWord", 1).Text = "AGE"
		o.age = Motion.odometer({ name = "AgeDial", textSize = size, font = F.display, color = props.ageColor or C.text, layoutOrder = 2, height = size + 3 })
		o.age.frame.Parent = row
		function o.set(_, life: any, _rest: string?, animate: boolean?)
			o.age:set(life.age or 0, animate)
		end
		return o
	end
	word("AgeWord", 1).Text = "AGE "
	o.age = Motion.odometer({ name = "AgeDial", textSize = size, font = F.display, color = props.ageColor or C.text, layoutOrder = 2, height = size + 3 })
	o.age.frame.Parent = row
	word("Sep", 3).Text = "  ·  "
	o.yearWord = word("YearWord", 4)
	o.year = Motion.odometer({ name = "YearDial", textSize = size, font = F.displayMed, color = C.sub, layoutOrder = 5, height = size + 3 })
	o.year.frame.Parent = row
	o.rest = word("Rest", 6)
	function o.set(_, life: any, rest: string?, animate: boolean?)
		o.age:set(life.age or 0, animate)
		local yw, yn = splitYear(life)
		o.yearWord.Text = yw
		o.year.frame.Visible = yn ~= nil
		if yn then
			o.year:set(yn, animate)
		end
		o.rest.Text = if rest and rest ~= "" then "  ·  " .. string.upper(rest) else ""
	end
	return o
end

-- the birthdays a year button celebrates: grown up, and every new decade from twenty
local function milestone(age: number): (string?, string?)
	if age == 18 then
		return "Eighteen", "You're an adult now."
	elseif age >= 20 and age % 10 == 0 then
		return "Age " .. tostring(age), "A new decade begins."
	end
	return nil, nil
end
Hud.milestone = milestone

-- a stat's level: I to V, then (v0.13) VI at 100 and VII at 120, for a life whose limits broke,
-- and (v0.17) on to XXI at 400
local LEVELS = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX", "XXI" }
local function levelOf(v: number): string
	return LEVELS[math.clamp(math.floor(v / 20) + 1, 1, #LEVELS)]
end

-- A STAT: its mark, its name, its tier on a tag of its color, the number, and a bar. The bar
-- is one smooth fill over a dark track with a notch at every tier (20, 40, 60, 80), so you
-- can see how far the next perk is.
local function statBar(parent, def, order, key: string?)
	-- (docs/GUI.md) each stat's thin bar has its own quiet colour (Theme.part), the same as what trains
	-- it in DO; Health is red and MP blue, as in a fight
	local plain = Theme.flags.graphite
	local color = Theme.rgb(def.color)
	if plain then
		color = if def.short == "VIT" or key == "health" then Theme.tint.red elseif def.short == "MP" then Theme.tint.mana else (Theme.part(key) or Theme.part(def.id) or Theme.tint.sub)
	end
	local frame = new("Frame", { Name = "Stat_" .. tostring(key or order), BackgroundTransparency = 1, LayoutOrder = order, Parent = parent })
	local label = Kit.caps({ Name = if Theme.isHunter() then "StatName" else nil, Text = def.name, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, -46, 0, 15), TextSize = 12, TextColor3 = C.sub, Parent = frame })
	if Theme.isHunter() then
		-- (a phone's narrow column says the short name, STR or INT; the left panel of a wide screen
		-- has room for the whole word: Hud:setWide picks)
		label.Text = string.upper(if #def.name <= 5 then def.name else (def.short or def.name))
		label.FontFace = F.displayMed
	end
	-- the number, and beside it what this year has changed ("+3")
	local right = new("Frame", {
		Name = "Right",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, -1),
		Size = UDim2.new(0, 0, 0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = frame,
	}, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local change = new("TextLabel", {
		Name = "Change",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "",
		FontFace = F.displayMed,
		TextSize = 12,
		TextColor3 = C.good,
		Visible = false,
		LayoutOrder = 1,
		Parent = right,
	})
	local value = new("TextLabel", {
		Name = "Value",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "0",
		RichText = true,
		FontFace = F.display,
		TextSize = 14,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Right,
		LayoutOrder = 2,
		Parent = right,
	})
	local bar = Kit.bar({ parent = frame, name = "Track", position = UDim2.new(0, 0, 0, 19), color = color, height = 4 })
	-- (a phone's narrow cell: "VIT +2 71". The bar under it says how much of it is left)
	local tight, moved = false, 0
	local last: any = nil
	local function say()
		if last then
			value.Text = if last.max and last.max ~= 100 and not tight then string.format('%d<font size="12" color="' .. Kit.tone.sub .. '">/%d</font>', last.v, last.max) else tostring(last.v)
		end
	end
	return {
		frame = frame,
		anchor = value,
		label = label,
		def = def,
		-- max: Health's maximum when it isn't 100 ("142/160"); over the maximum the bar is full
		-- and the number turns gold
		set = function(v: number, max: number?, skill: boolean?)
			local top = max or 100
			last = { v = v, max = max }
			say()
			value.TextColor3 = if (max and v > max) or (skill and v > 100) then C.money else C.text
			bar.set(v / math.max(1, top), true)
		end,
		-- how much this year has changed it
		changed = function(d: number)
			moved = d
			change.Visible = d ~= 0 and not (tight and math.abs(d) >= 100) -- (no room beside a phone's three)
			change.Text = Format.signed(d)
			change.TextColor3 = if d > 0 then C.good else C.bad
		end,
		tight = function(on: boolean)
			tight = on
			change.Visible = moved ~= 0 and not (on and math.abs(moved) >= 100)
			say()
		end,
	}
end

-- floating "+3" / "-2" next to a label when a number changes
local function popup(anchor: GuiObject, delta: number, positive: Color3?, negative: Color3?, say: ((number) -> string)?)
	if delta == 0 or not anchor.Parent then
		return
	end
	local label = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -2, 0, 2),
		Size = UDim2.new(0, 60, 0, 16),
		Text = (if delta > 0 then "+" else "") .. (if say then say(delta) else Format.number(delta)),
		FontFace = F.display,
		TextSize = 14,
		TextColor3 = if delta > 0 then (positive or C.good) else (negative or C.bad),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 5,
		Parent = anchor,
	})
	Kit.tween(label, 1.1, { Position = UDim2.new(1, -2, 0, -16), TextTransparency = 1 })
	task.delay(1.15, function()
		label:Destroy()
	end)
end

-- a tab of the bottom row: no face of its own, only its icon and its word
function Hud:bareTab(b: any)
	b:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
		if b.BackgroundTransparency < 1 then
			b.BackgroundTransparency = 1
		end
	end)
	b.BackgroundTransparency = 1
	local st = b:FindFirstChildOfClass("UIStroke")
	if st then
		st.Enabled = false
	end
end

function Hud.build(ctx, parent)
	local self = setmetatable({}, Hud)
	self.ctx = ctx
	self.info = ctx.info
	self.order = 0
	self.items = {}
	self.busy = false

	local root = new("Frame", {
		Name = "Hud",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = parent,
	})
	self.root = root

	-- ── FILE card ──
	local hunterHead = Theme.isHunter()
	self.headerH = if hunterHead then HEAD_H else 112
	local header = Kit.panel({
		Name = "Header",
		Size = UDim2.new(1, 0, 0, self.headerH),
		AutomaticSize = Enum.AutomaticSize.None,
		Parent = root,
	}, nil, C.accent)
	Kit.padding(12, 14, 12, 14).Parent = header
	-- mugshot: the character as they look right now (gear, injuries, age)
	-- (graphite) you stand in the card itself, from its top edge down to the line under your name
	local bust = hunterHead and Theme.flags.graphite
	if bust then
		Kit.plate(header, { cut = 14, tint = C.accent })
	end
	self.portrait = AvatarView.new(ctx, { size = if bust then UDim2.fromOffset(84, 76) else UDim2.fromOffset(60, 60), position = if bust then UDim2.fromOffset(-12, -12) else nil, framing = "portrait", chart = not Theme.flags.graphite, background = if bust then false else nil })
	self.portrait.frame.Parent = header
	Kit.corner(8).Parent = self.portrait.frame
	if Theme.isHunter() then
		-- the licence's rank sits on the mugshot's corner
		self.portraitRank = new("Frame", { Name = "PortraitRank", BackgroundTransparency = 1, Position = if bust then UDim2.fromOffset(52, 38) else UDim2.fromOffset(42, 42), Size = UDim2.fromOffset(24, 24), ZIndex = 4, Parent = header })
	end
	local TEXT_X = if bust then 80 else 72
	self.fileLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, TEXT_X, 0, 0),
		Size = UDim2.new(0.4, 0, 0, 14),
		Text = "FILE 0000",
		FontFace = F.type,
		TextSize = if Theme.isHunter() then 12 else 13,
		TextColor3 = if Theme.isHunter() then C.accent else C.crimsonHi,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})
	self.placeLabel = Kit.caps({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0.6, 0, 0, 14),
		TextSize = 12,
		TextColor3 = C.faint,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = header,
	})
	-- the name shrinks to fit before it's ever cut short: it's the one thing here that's yours
	self.nameLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, TEXT_X, 0, 16),
		Size = UDim2.new(1, -96 - TEXT_X, 0, 32),
		Text = "",
		FontFace = if Theme.isHunter() then F.title else F.display,
		TextSize = 28,
		TextScaled = true,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = header,
	}, { new("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 17 }) })
	-- AGE 9 · GATE YEAR 13 · NO WORK (the numbers roll when a year passes)
	self.subDials = dialRow({
		name = "SubLabel",
		position = UDim2.new(0, TEXT_X, 0, if hunterHead then 38 else 48),
		size = UDim2.new(1, -96 - TEXT_X, 0, if hunterHead then 20 else 16),
		textSize = if hunterHead then 17 else 13,
		ageColor = C.accentHi,
		ageOnly = hunterHead,
		parent = header,
	})
	self.moneyLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 20),
		Size = UDim2.new(0, 96, 0, 24),
		Text = "",
		FontFace = F.mono,
		TextSize = 22,
		TextColor3 = C.money,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = header,
	})
	local currencyCaption = Kit.caps({
		Name = "CurrencyCaption",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 46),
		Size = UDim2.new(0, 120, 0, 14),
		Text = self.info.meta.currency,
		TextSize = 12,
		TextColor3 = C.faint,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = header,
	})
	self.currencyCaption = currencyCaption
	if hunterHead then
		-- (the file number and the city are on the district sheet, a tap on the file away)
		self.fileLabel.Visible = false
		self.placeLabel.Visible = false
		self.nameLabel.Position = UDim2.new(0, TEXT_X, 0, 1)
		self.nameLabel.Size = UDim2.new(1, -92 - TEXT_X, 0, 28)
		self.moneyLabel.Position = UDim2.new(1, 0, 0, 3)
		currencyCaption.Position = UDim2.new(1, 0, 0, 36)
		self.subDials.frame.Position = UDim2.new(0, TEXT_X, 0, 34)
		self.subDials.frame.Size = UDim2.new(0, 62, 0, 22)
		-- YOUR CLASS, by the age: its badge and its name in its colour
		self.headClass = HunterUi.classTag(nil, { size = 20, textSize = 14 })
		self.headClass.Position = UDim2.fromOffset(TEXT_X + 66, 35)
		self.headClass.Parent = header
	end
	self.chips = new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -24),
		Size = UDim2.new(1, 0, 0, 24),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		ZIndex = 3,
		Parent = header,
	}, { Kit.list(6, Enum.FillDirection.Horizontal) })
	if hunterHead and Theme.flags.graphite then
		self.lifeStrip = LifeStrip.build(ctx, header)
		self.lifeStrip.frame.Position = UDim2.new(0, 0, 1, -LifeStrip.ROW_H + 4)
		self.lifeStrip.frame.ZIndex = 3
		self.chips.Visible = false
		self.headerH = HEAD_H + LifeStrip.ROW_H + 2
		header.Size = UDim2.new(1, 0, 0, self.headerH)
	end
	local headerTap = new("TextButton", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -120, 0, 64),
		Text = "",
		ZIndex = 2,
		Parent = header,
	})
	headerTap.Activated:Connect(function()
		ctx.actions.openDistrict()
	end)
	self.header = header

	-- ── nav: goals, crew, rankings, store, music ──
	local bottomTabs = Theme.flags.graphite
	self.navH = if bottomTabs then 0 elseif hunterHead then 52 else 34
	self.tabsH = if bottomTabs then TABS_H else 0
	local nav = new("Frame", {
		Name = "Nav",
		BackgroundTransparency = 1,
		AnchorPoint = if bottomTabs then Vector2.new(0, 1) else Vector2.new(0, 0),
		Position = if bottomTabs then UDim2.fromScale(0, 1) else UDim2.new(0, 0, 0, self.headerH + 8),
		Size = UDim2.new(1, 0, 0, if bottomTabs then TABS_H else self.navH),
		Parent = root,
	}, { Kit.list(if bottomTabs then 0 else 6, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
	self.navButtons = {}
	self.nav = nav
	-- Goals, the archive (lore), the City, your crew, the rankings, and the menu
	-- (sound, display, family name, help, the store where there is one, the mod menu)
	local navItems = {
		{ id = "family", text = "People", action = "openFamily", w = 0.27, icon = "tab.people" },
		{ id = "story", text = "Story", action = "openStory", w = 0.25, icon = "tab.story" },
		{ id = "you", text = "You", action = "openYouPanel", w = 0.2, icon = "tab.you" },
		{ id = "menu", text = "More", action = "openMorePanel", w = 0.28, icon = "tab.menu" },
	}
	if bottomTabs then
		navItems[2].text = "Goals"
		navItems[3].text = "Stats"
	end
	for i, item in navItems do
		local b = Kit.button({
			name = "Nav_" .. item.id,
			text = if hunterHead then "" else item.text,
			style = if item.id == "menu" then "paper" else "ghost",
			size = if bottomTabs then UDim2.fromScale(1 / 5, 1) else UDim2.new(if hunterHead then 1 / #navItems else item.w, -5, 1, 0),
			order = i + 1,
			textSize = 13,
			onClick = function()
				local fn = ctx.actions[item.action]
				if fn then
					fn()
				end
			end,
		})
		if hunterHead then
			-- (an icon, and one word under it: the same tabs a computer shows in its side panel)
			if bottomTabs then
				self:bareTab(b)
			end
			local icon = Emblem.life(item.icon, 20)
			icon.Name = "Icon"
			icon.AnchorPoint = Vector2.new(0.5, 0)
			icon.Position = UDim2.new(0.5, 0, 0, 7)
			icon.Parent = b
			new("TextLabel", {
				Name = "Word",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 0, 1, -21),
				Size = UDim2.new(1, 0, 0, 16),
				Text = string.upper(item.text),
				FontFace = F.display,
				TextSize = 13,
				TextColor3 = C.sub,
				Parent = b,
			})
		end
		b.Parent = nav
		self.navButtons[item.id] = b
	end

	self:buildStoryStrip(ctx, root)
	NextGoalUi.build(self, ctx, root)
	AheadUi.build(self, root) -- (what the next years hold, by the button that brings them)

	-- ── companions: linked friends you're living alongside ──
	local companions = Kit.panel({
		Name = "Companions",
		Position = UDim2.new(0, 0, 0, 162),
		Size = UDim2.new(1, 0, 0, 44),
		AutomaticSize = Enum.AutomaticSize.None,
		Visible = false,
		Parent = root,
	})
	Kit.padding(0, 10, 0, 12).Parent = companions
	Kit.caps({
		Text = "With you",
		FontFace = F.display,
		Size = UDim2.new(0, 62, 1, 0),
		TextSize = 12,
		TextColor3 = C.strange,
		Parent = companions,
	})
	self.companionList = new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 66, 0, 0),
		Size = UDim2.new(1, -66, 1, 0),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		Parent = companions,
	}, { Kit.list(8, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
	self.companions = companions
	self.companionViews = {}

	-- ── the report (life log) ──
	local logPanel = Kit.panel({
		Name = "Log",
		Position = UDim2.new(0, 0, 0, 162),
		Size = UDim2.new(1, 0, 1, -162 - 214),
		AutomaticSize = Enum.AutomaticSize.None,
		ClipsDescendants = true,
		Parent = root,
	})
	self.logPanel = logPanel
	if Theme.isHunter() and Theme.flags.graphite then
		Kit.plate(logPanel, { cut = 14, tl = false })
	end
	-- the light of the life over the report and the figure (Theme.lifeLight)
	self.lights = {}
	if Theme.flags.graphite then
		-- (what you read stands on plain graphite; the light of the years is on your own card)
		if not bust then
			local top = Kit.wash(header, { height = 84, zIndex = 0 })
			-- (out to the panel's own edges, past its padding)
			top.Position, top.Size = UDim2.fromOffset(-14, -12), UDim2.new(1, 28, 0, 84)
			table.insert(self.lights, top)
		end
	end
	-- the world-event strip sits over the top of the log while one is on
	local setWorldStrip = Celebrate.world(ctx, root)
	self.worldStrip = root:FindFirstChild("WorldEvent")
	self.setWorld = function(world)
		setWorldStrip(world)
		self:layout()
	end
	local scroll = new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.strokeHi,
		Parent = logPanel,
	}, {
		Kit.padding(10, 14, 16, 14),
		Kit.list(8),
	})
	self.scroll = scroll
	-- (years above this one: the log's top edge fades, it never cuts a line in half)
	local fade = new("Frame", { Name = "TopFade", BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.new(1, -6, 0, 34), ZIndex = 3, Visible = false, Parent = logPanel }, {
		Kit.corner(10),
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.12), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		fade.Visible = scroll.CanvasPosition.Y > 6
	end)

	-- ── stats ──
	-- two columns of bars on a phone; one column in the left panel of a wide screen
	local statCount = #self.info.stats.order
	local statRows = math.ceil(statCount / 2)
	self.statCount = statCount
	-- (graphite) a phone has four to a row: seven stats and the mana pool, two short rows
	self.statCols = if Theme.flags.graphite then 4 else 2
	if self.statCols == 4 then
		statRows = math.ceil((statCount + 1) / 4)
	end
	self.statRows = statRows
	self.statsH = if self.statCols == 4 then statRows * 34 + 14 else statRows * 32 + 50
	local statsPanel = Kit.panel({
		Name = "Stats",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -92),
		Size = UDim2.new(1, 0, 0, self.statsH),
		AutomaticSize = Enum.AutomaticSize.None,
		Parent = root,
	})
	self.statsPanel = statsPanel
	Kit.padding(12, 14, 8, 14).Parent = statsPanel
	local gridLayout = new("UIGridLayout", {
		CellSize = UDim2.new(0.5, -8, 0, 26),
		CellPadding = UDim2.new(0, 16, 0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local grid = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, statRows * 32 - 6),
		Parent = statsPanel,
	}, { gridLayout })
	self.statGrid, self.statGridLayout = grid, gridLayout
	self.statBars = {}
	for i, key in self.info.stats.order do
		self.statBars[key] = statBar(grid, self.info.stats.defs[key], i, key)
	end

	-- sanity: a centered meter with tick marks
	local sanityRow = new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, statRows * 32 + 2),
		Size = UDim2.new(1, 0, 0, 28),
		Parent = statsPanel,
	})
	self.sanityRow = sanityRow
	-- hover (or tap) a stat to read what it does
	self:attachStatTips(grid)
	-- (a game with no Sanity meter, info.noSanity, shows MP in this row instead: how much mana
	-- the life holds, and how fast it comes back)
	local noSanity = self.info.noSanity == true
	self.noSanity = noSanity
	if noSanity then
		Tip.attach(sanityRow, "MP", "Mana. Every skill and spell is paid from it. The pool grows with your rank, Intelligence and Mana, and it comes back on its own.")
	else
		Tip.attach(sanityRow, "Sanity", "Tilts every coin you flip: heads chance is 50% plus your Sanity. At the bottom, you break.")
	end
	self.sanityLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0.55, 0, 0, 15),
		Text = if noSanity then "MP" else "SANITY",
		RichText = true,
		FontFace = F.displayMed,
		TextSize = 12,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = sanityRow,
	})
	self.headsLabel = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0.45, 0, 0, 15),
		Text = "",
		FontFace = F.mono,
		TextSize = 12,
		TextColor3 = C.faint,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = sanityRow,
	})
	local track = new("Frame", {
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, 19),
		Size = UDim2.new(1, 0, 0, if Theme.flags.graphite then 4 else 7),
		Parent = sanityRow,
	}, { if Theme.flags.graphite then Kit.round() else nil })
	for i = 1, if noSanity then 0 else 9 do
		new("Frame", {
			BackgroundColor3 = if i == 5 then C.strokeHi else C.stroke,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(i / 10, 0, 0.5, 0),
			Size = UDim2.new(0, if i == 5 then 2 else 1, 1, if i == 5 then 6 else 2),
			ZIndex = 2,
			Parent = track,
		})
	end
	self.sanityFill = new("Frame", {
		BackgroundColor3 = if noSanity then Theme.tint.mana else C.strange,
		BorderSizePixel = 0,
		Position = UDim2.new(if noSanity then 0 else 0.5, 0, 0, 0),
		Size = UDim2.new(0, 0, 1, 0),
		Parent = track,
	}, { if Theme.flags.graphite then Kit.round() else nil })

	-- (the three that matter for this life are on the screen; one press shows them all, and another
	-- puts them away: docs/GUI.md)
	self.fewStats = Theme.isHunter() and Theme.flags.graphite == true
	if self.fewStats then
		local more = new("TextButton", { Name = "AllStats", Text = "", AutoButtonColor = false, BackgroundColor3 = C.panelHi, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Parent = statsPanel }, { Kit.corner(5) })
		self.moreStats = more
		self.moreWord = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Size = UDim2.new(1, -18, 1, 0), Text = "ALL STATS", FontFace = F.displayMed, TextSize = 12, TextColor3 = C.accentHi, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = more })
		Motion.attach(more)
		more.Activated:Connect(function()
			self.allStats = not self.allStats
			self:layoutStats()
		end)
	end

	self:buildYearStrip(root)

	-- ── action bar ──
	local bar = new("Frame", {
		Name = "Actions",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -self.tabsH),
		Size = UDim2.new(1, 0, 0, if bottomTabs then 72 else 84),
		Parent = root,
	})
	local activities, setActivities = Kit.button({
		name = "Activities",
		text = "Activities",
		style = "secondary",
		size = UDim2.new(0.3, -6, 0, 56),
		position = UDim2.new(0, 0, 0.5, 0),
		anchor = Vector2.new(0, 0.5),
		textSize = 17,
		onClick = function()
			ctx.actions.openActivities()
		end,
	})
	activities.Parent = bar
	self.activitiesButton = activities
	self.setActivitiesEnabled = setActivities
	self.actionsBadge = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 5, 0, -6),
		Size = UDim2.new(0, 20, 0, 20),
		BackgroundColor3 = C.crimson,
		Text = "3",
		FontFace = F.display,
		TextSize = 13,
		TextColor3 = C.text,
		ZIndex = 3,
		Parent = activities,
	}, { Kit.corner(3) })

	local walkStyle = Theme.isHunter()
	local menu, setMenu = Kit.button({
		name = if walkStyle then "WalkCity" else "LifeMenu",
		text = if walkStyle then "Walk" else "Life",
		style = "secondary",
		cut = 12,
		size = UDim2.new(0.3, -6, 0, 56),
		position = UDim2.new(1, 0, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		textSize = 17,
		onClick = function()
			local life = self.life
			if walkStyle and life and life.alive and (life.age or 12) < 12 and ctx.actions.skipToTwelve then
				-- (the city opens at 12: until then this button takes you there)
				ctx.actions.skipToTwelve()
			elseif walkStyle and ctx.actions.walkCity then
				ctx.actions.walkCity()
			else
				ctx.actions.openLife()
			end
		end,
	})
	menu.Parent = bar
	self.lifeButton = menu
	self.walkButton = if walkStyle then menu else nil
	self.setMenuEnabled = setMenu

	if Theme.isHunter() then
		-- (DO, not ACTIVITIES: one word and an icon, like the tabs)
		local function face(btn: TextButton, icon: string, word: string)
			btn.Text = ""
			local row = new("Frame", {
				Name = "Face",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Parent = btn,
			}, { Kit.list(8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
			local mark = Emblem.make(icon, 22)
			mark.LayoutOrder = 1
			mark.Parent = row
			local label = new("TextLabel", {
				Name = "Word",
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 22),
				AutomaticSize = Enum.AutomaticSize.X,
				Text = word,
				FontFace = F.display,
				TextSize = 17,
				TextColor3 = btn.TextColor3,
				LayoutOrder = 2,
				Parent = row,
			})
			-- (dimmed with the button while it can't be pressed)
			btn:GetPropertyChangedSignal("TextTransparency"):Connect(function()
				label.TextTransparency = btn.TextTransparency
			end)
		end
		if bottomTabs then
			-- DO is the first of the bottom tabs
			activities.Parent = nav
			activities.LayoutOrder = 1
			activities.AnchorPoint = Vector2.new(0, 0)
			activities.Position = UDim2.new()
			activities.Size = UDim2.fromScale(1 / 5, 1)
			activities.Text = ""
			self:bareTab(activities)
			local icon = Emblem.life("tab.do", 20)
			icon.Name = "Icon"
			icon.AnchorPoint = Vector2.new(0.5, 0)
			icon.Position = UDim2.new(0.5, 0, 0, 7)
			icon.Parent = activities
			local word = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -21), Size = UDim2.new(1, 0, 0, 16), Text = "DO", FontFace = F.display, TextSize = 13, TextColor3 = C.sub, Parent = activities })
			activities:GetPropertyChangedSignal("TextTransparency"):Connect(function()
				word.TextTransparency = activities.TextTransparency
			end)
			-- (the count of things left to do is a quiet mark in the accent, not an alarm)
			self.actionsBadge.BackgroundColor3 = C.accent
			self.actionsBadge.TextColor3 = C.onAccent
			self.actionsBadge.Position = UDim2.new(0.5, 24, 0, 2)
			self.actionsBadge.Size = UDim2.fromOffset(17, 17)
			self.actionsBadge.TextSize = 12
			local r = self.actionsBadge:FindFirstChildOfClass("UICorner")
			if r then
				r.CornerRadius = UDim.new(1, 0)
			end
			-- a keyline over the tabs
			new("Frame", { Name = "TabsRule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.86, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -TABS_H), Parent = root })
			self.tabsRule = root:FindFirstChild("TabsRule")
		else
			face(activities, "tab.do", "LIFE")
		end
		face(menu, "tab.city", "CITY")
		Tip.attach(menu, "The city", "Your home, your street, shops, people and Gates. It opens at 12, with your Hunter license.")
	end
	self.actionBar = bar
	self:buildAgeButton(bar)
	self:buildLeft()
	-- (UI/Motion) the PARTY and GUILD pills that land in the year strip answer like buttons too
	self.yearStrip.ChildAdded:Connect(function(child)
		if child:IsA("GuiButton") then
			Motion.attach(child, {})
		end
	end)
	-- the actions badge bumps when its count changes
	self.actionsBadge:GetPropertyChangedSignal("Text"):Connect(function()
		if self.actionsBadge.Visible then
			Motion.bump(self.actionsBadge)
		end
	end)
	return self
end

-- ── THE YEAR BUTTON ──────────────────────────────────────────────────────────
-- The most pressed button in the game, so it's the best one (UI/Motion):
--   - lit and breathing while a year can pass; DECIDE pulses while a card waits (and brings it)
--   - hover lifts it and brightens its edge; a press squashes it, with a ripple from the finger
--   - a tap is a year. HOLD it (or Space, Enter, a pad's X) and a fill runs: let go at 2 or 5
--     and that many years pass, one at a time, stopping the moment a card needs an answer.
--     Sliding off it (or Esc, or a pad's B) cancels; a tap while they pass stops them.
--   - the year turning: the age and year roll like an odometer, a light sweeps the life
--     column, the new age lands with a pop; birthdays that matter and rank ups are celebrated
-- How long a hold takes: nothing for a moment (a tap), then the fill; 2 years at the first
-- mark, 5 at the end.
-- how long the pointer rests on the year button before its tip comes up
Hud.TIP_DELAY = 0.6
Hud.HOLD = { start = 0.28, two = 0.45, five = 1.15, steps = { 2, 5 } }

function Hud:buildAgeButton(bar: any)
	-- the holder is where the button sits; behind the button inside it, a soft aura that breathes
	local holder = new("Frame", {
		Name = "AgeHolder",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0.4, -4, 0, 70),
		Parent = bar,
	})
	self.ageHolder = holder
	-- (two rings of light hugging it, a tight one and a wide soft one: a glow without an image)
	local function ring(name: string, grow: number, thick: number, alpha: number, radius: number): UIStroke
		local f = new("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, grow, 1, grow),
			BackgroundTransparency = 1,
			ZIndex = 1,
			Parent = holder,
		}, { Kit.corner(radius) })
		f.Visible = not Theme.flags.graphite -- (the button is lit by its own colour alone)
		return new("UIStroke", { Color = C.accentHi, Thickness = thick, Transparency = alpha, Parent = f })
	end
	self.ageAura = ring("AgeAura", 4, 3, 0.6, 7)
	self.ageAuraWide = ring("AgeAuraWide", 14, 7, 0.88, 12)
	local age, setAge = Kit.button({
		name = "AgeUp",
		text = "",
		style = "primary",
		cut = 14,
		size = UDim2.fromScale(1, 1),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		pressScale = 0.93,
		zIndex = 2,
		-- (actions.ageUp plays the year's own sound)
		sound = false,
		-- (a second press in the same instant as the first, a bounce, is dropped: one year)
		cooldown = 0.15,
		onClick = function()
			self:ageActivated()
		end,
	})
	age.Parent = holder
	self.ageButton = age
	self.setAgeEnabled = function(on: boolean)
		self.ageEnabled = on
		setAge(on)
	end
	self.ageEnabled = true
	-- (lit from above by Kit.button itself)
	Kit.brackets(age, C.ink, 8, 2, 3)
	-- crimson top edge
	self.ageEdge = new("Frame", {
		Name = "Edge",
		BackgroundColor3 = C.crimson,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 3),
		Visible = not Theme.flags.graphite,
		ZIndex = 3,
		Parent = age,
	})
	-- a glint that crosses the face now and then (a looped gradient: nothing runs per frame)
	self.ageGlint = new("Frame", {
		Name = "Glint",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
		Parent = age,
	}, { Kit.corner(Theme.sizes.corner) })
	self.ageGlintGradient = new("UIGradient", {
		Rotation = 18,
		Offset = Vector2.new(-1.6, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(0.5, 0.78),
			NumberSequenceKeypoint.new(0.58, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = self.ageGlint,
	})
	-- the hold fill: it runs across the face while you hold, with a mark at 2 years
	self.ageFill = new("Frame", {
		Name = "HoldFill",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		Visible = false,
		ZIndex = 3,
		Parent = age,
	}, { Kit.corner(Theme.sizes.corner) })
	local h = Hud.HOLD
	self.ageMarks = new("Frame", { Name = "HoldMarks", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 4, Parent = age })
	for _, at in { h.two / h.five } do
		new("Frame", { Name = "Mark", BackgroundColor3 = C.onAccent or C.ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(at, 0, 1, -3), Size = UDim2.fromOffset(2, 12), ZIndex = 4, Parent = self.ageMarks })
	end
	-- the words: +1 YEAR (or DECIDE, or the count you're holding for) and the preview under it
	self.ageLabel = new("TextLabel", {
		Name = "AgeLabel",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		RichText = true,
		FontFace = F.display,
		TextSize = 22,
		TextColor3 = C.onAccent or C.ink,
		ZIndex = 5,
		Parent = age,
	})
	self.ageLabelScale = new("UIScale", { Parent = self.ageLabel })
	-- the key that does it, on a computer (a pad's X with a pad)
	self.ageKey = new("TextLabel", {
		Name = "KeyHint",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -7, 0, 7),
		Size = UDim2.fromOffset(0, 14),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.onAccent or C.ink,
		BackgroundTransparency = 0.82,
		Text = "SPACE",
		FontFace = F.mono,
		TextSize = 12,
		TextColor3 = C.onAccent or C.ink,
		TextTransparency = 0.2,
		Visible = false,
		ZIndex = 5,
		Parent = age,
	}, { Kit.corner(3), Kit.padding(0, 4, 0, 4) })
	self:showKeyHint()
	pcall(function()
		UserInputService.LastInputTypeChanged:Connect(function()
			self:showKeyHint()
		end)
	end)

	-- holding it: the pointer (a mouse or a finger) down on it, and up
	age.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			-- a press puts the hover tip away (it would sit over the count)
			self.ageTipToken = (self.ageTipToken or 0) + 1
			Tip.hide(age)
			self:holdBegin("pointer")
		end
	end)
	age.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			self:holdEnd("pointer")
		end
	end)
	age.MouseButton1Down:Connect(function()
		self:holdBegin("pointer")
	end)
	age.MouseButton1Up:Connect(function()
		self:holdEnd("pointer")
	end)
	-- sliding off it cancels a hold
	age.MouseLeave:Connect(function()
		self.ageTipToken = (self.ageTipToken or 0) + 1
		Tip.hide(age)
		if self.hold and self.hold.source == "pointer" then
			self:holdCancel()
		end
	end)
	-- on a computer, resting on it a moment says what the next year holds (not at once: a quick
	-- tap shouldn't flash a tip over the button)
	age.MouseEnter:Connect(function()
		local ok, mouse = pcall(function()
			return UserInputService.MouseEnabled
		end)
		if not (ok and mouse) then
			return
		end
		self.ageTipToken = (self.ageTipToken or 0) + 1
		local mine = self.ageTipToken
		task.delay(Hud.TIP_DELAY, function()
			if self.ageTipToken ~= mine or self.hold or self.chain or not age.Parent then
				return
			end
			if self.life and self.life.alive then
				Tip.show(age, if self.life.pending then "A card is waiting" else "Live a year", self:previewText(true))
			end
		end)
	end)
	self.ageMood = nil
	Motion.onLevel(function()
		-- a new motion setting: the idle loops start again as that level has them
		local mood = self.ageMood
		self.ageMood = nil
		if mood then
			self:setAgeMood(mood)
		end
	end)
end

-- SPACE on a computer, X with a pad, nothing on a phone (the whole button is the target there)
function Hud:showKeyHint()
	local key = self.ageKey
	if not key then
		return
	end
	local ok, text = pcall(function()
		local last = UserInputService:GetLastInputType()
		if string.sub(last.Name, 1, 7) == "Gamepad" then
			return "X"
		end
		if UserInputService.KeyboardEnabled and not (UserInputService.TouchEnabled and not UserInputService.MouseEnabled) then
			return "SPACE"
		end
		return nil
	end)
	key.Visible = ok and text ~= nil
	if ok and text then
		key.Text = text
	end
end

-- what the next press does, in a line: "AGE 26 NEXT · GATE SEASON · 2 ALERTS"
function Hud:previewText(long: boolean?): string
	local life = self.life
	if not life then
		return ""
	end
	if life.pending then
		return if long then "Decide it to go on. The year waits for you." else "A CARD IS WAITING"
	end
	local parts = { string.format("AGE %d NEXT", (life.age or 0) + 1) }
	local mood = (life.crisis and life.crisis.name) or (life.mood and life.mood.name)
	if mood and long then
		table.insert(parts, string.upper(mood))
	end
	local hw = life.hw
	local alerts = if type(hw) == "table" then tonumber(hw.alerts) or 0 else 0
	-- (on a narrow button, a phone's, the line under +1 YEAR keeps to the age)
	local narrow = false
	pcall(function()
		local w = self.ageButton.AbsoluteSize.X
		narrow = w > 0 and w < 220
	end)
	if alerts > 0 and (long or not narrow) then
		table.insert(parts, string.format("%d ALERT%s", alerts, if alerts == 1 then "" else "S"))
	end
	if long then
		local text = table.concat(parts, " · ")
		local crew = self.crewAge
		if crew then
			return text .. "\nYour " .. Theme.word("crew", "crew") .. " ages together: everyone presses, then the year turns."
		end
		return text .. "\nTap for a year. Hold to live 2 or 5, stopping at any card."
	end
	return table.concat(parts, " · ")
end

-- the button's mood: its color and what loops on it while it waits for you
--   idle    a year can pass: the aura breathes, a glint crosses now and then
--   decide  a card waits: warm, and DECIDE pulses
--   busy    working, or nothing to do: still
--   hold    held down / years passing: bright and still
function Hud:setAgeMood(mood: string)
	if self.ageMood == mood then
		return
	end
	self.ageMood = mood
	for _, h in self.ageLoops or {} do
		h.stop()
	end
	self.ageLoops = {}
	local function loop(inst, t, props, style, reverses)
		local h = Motion.own(self.ageButton, Motion.loop(inst, t, props, style, reverses))
		if h then
			table.insert(self.ageLoops, h)
		end
	end
	local warm = C.money or C.accentHi
	local aura, wide, glint, labelScale = self.ageAura, self.ageAuraWide, self.ageGlintGradient, self.ageLabelScale
	labelScale.Scale = 1
	glint.Offset = Vector2.new(-1.6, 0)
	if mood == "idle" then
		aura.Color, wide.Color = C.accentHi, C.accent
		aura.Transparency, wide.Transparency = 0.6, 0.88
		self.ageEdge.BackgroundColor3 = C.crimson
		loop(aura, 1.7, { Transparency = 0.15 }, Enum.EasingStyle.Sine)
		loop(wide, 1.7, { Transparency = 0.62 }, Enum.EasingStyle.Sine)
		loop(glint, 4.2, { Offset = Vector2.new(1.6, 0) }, Enum.EasingStyle.Linear, false)
	elseif mood == "decide" then
		aura.Color, wide.Color = warm, warm
		aura.Transparency, wide.Transparency = if Motion.reduced() then 0.1 else 0.45, if Motion.reduced() then 0.6 else 0.85
		self.ageEdge.BackgroundColor3 = warm
		loop(aura, 0.6, { Transparency = 0 }, Enum.EasingStyle.Sine)
		loop(wide, 0.6, { Transparency = 0.5 }, Enum.EasingStyle.Sine)
		loop(labelScale, 0.6, { Scale = 1.07 }, Enum.EasingStyle.Sine)
	elseif mood == "hold" then
		aura.Color, wide.Color = Color3.new(1, 1, 1), C.accentHi
		aura.Transparency, wide.Transparency = 0.1, 0.55
		self.ageEdge.BackgroundColor3 = C.accentHi
	else
		aura.Transparency, wide.Transparency = 1, 1
		self.ageEdge.BackgroundColor3 = C.crimson
	end
end

-- ── pressing it ──
-- (a tap is Activated; a hold is the pointer or a key held past HOLD.start)
function Hud:ageActivated()
	-- the release that ended a hold (or a cancel) also sends Activated: it's the hold's
	if os.clock() - (self.holdUsedAt or -10) < 0.35 then
		return
	end
	self:tap()
end

function Hud:tap()
	if self.chain then
		-- a tap while years pass stops them after the one in hand
		self.chain.stop = true
		self:refreshButtons()
		return
	end
	if not self.ageEnabled then
		return
	end
	self.ctx.actions.ageUp()
end

-- a hold can live several years when a year could pass now and nobody else decides when (a crew
-- that ages together takes each year to a ready check)
function Hud:canHold(): boolean
	local life = self.life
	return life ~= nil and life.alive == true and life.pending == nil and not self.busy and self.crewAge == nil and self.ageEnabled == true
end

function Hud:holdBegin(source: string)
	if self.hold or self.chain then
		return
	end
	if not self.ageEnabled then
		return
	end
	local hold = { source = source, t0 = os.clock(), level = 1, can = self:canHold() }
	self.hold = hold
	if source == "key" then
		Motion.setPressed(self.ageButton, true)
	end
	if hold.can then
		hold.stopClock = Motion.onClock(function()
			self:holdStep()
		end)
	end
end

function Hud:holdProgress(): number
	local hold = self.hold
	if not hold then
		return 0
	end
	local h = Hud.HOLD
	return math.clamp((os.clock() - hold.t0 - h.start) / h.five, 0, 1)
end

function Hud:holdStep()
	local hold = self.hold
	if not hold or hold.cancelled then
		return
	end
	local h = Hud.HOLD
	local elapsed = os.clock() - hold.t0
	if elapsed < h.start then
		return
	end
	local p = self:holdProgress()
	if not hold.shown then
		hold.shown = true
		self.ageFill.Visible = true
		self.ageMarks.Visible = true
		self:setAgeMood("hold")
	end
	self.ageFill.Size = UDim2.fromScale(p, 1)
	local level = if p >= 1 then 5 elseif p >= h.two / h.five then 2 else 1
	if level ~= hold.level then
		hold.level = level
		Motion.bump(self.ageLabel)
		Motion.sound("holdStep", { pitch = if level >= 5 then 1.25 else 1 })
		Motion.haptic("step")
		self:refreshButtons()
	end
	if level >= 5 and hold.stopClock then
		-- full: nothing more to fill
		hold.stopClock()
		hold.stopClock = nil
	end
end

local function endHoldVisuals(self)
	local fill = self.ageFill
	if fill.Visible then
		Motion.tween(fill, 0.18, { Size = UDim2.fromScale(0, 1) })
		task.delay(Motion.time(0.2, true), function()
			if not self.hold then
				fill.Visible = false
				self.ageMarks.Visible = false
			end
		end)
	end
end

function Hud:holdEnd(source: string)
	local hold = self.hold
	if not hold or hold.source ~= source then
		return
	end
	self.hold = nil
	if hold.stopClock then
		hold.stopClock()
	end
	if source == "key" then
		Motion.setPressed(self.ageButton, false)
	end
	endHoldVisuals(self)
	if hold.cancelled then
		self:refreshButtons()
		return
	end
	if hold.level >= 2 then
		self.holdUsedAt = os.clock()
		Motion.sound("holdGo")
		Motion.haptic("land")
		self:ageYears(hold.level)
	else
		self:refreshButtons()
		if source == "key" then
			-- (a key's tap: a pointer's comes as Activated, straight after this)
			Motion.ripple(self.ageButton, nil)
			Motion.run(self.ageButton, function()
				self:tap()
			end)
		end
	end
end

function Hud:holdCancel()
	local hold = self.hold
	if not hold then
		return
	end
	hold.cancelled = true
	self.hold = nil
	if hold.stopClock then
		hold.stopClock()
	end
	if hold.source == "key" then
		Motion.setPressed(self.ageButton, false)
	end
	self.holdUsedAt = os.clock()
	if hold.shown then
		Motion.sound("cancel")
	end
	endHoldVisuals(self)
	self:refreshButtons()
end

-- what keeps a run of years going: a life that can take another year, nothing on screen waiting
-- for an answer, nothing running over the HUD. Returns false and why not.
function Hud:canAgeOn(): (boolean, string?)
	local ctx = self.ctx
	local st = ctx.state or {}
	local life = st.life
	if not life or not life.alive then
		return false, "life"
	end
	if life.pending then
		return false, "card"
	end
	if st.crew and st.crew.age then
		return false, "crew"
	end
	if (ctx.battleOpen and ctx.battleOpen()) or (ctx.duelOpen and ctx.duelOpen()) then
		return false, "fight"
	end
	if life.run and life.run.stage then
		return false, "run"
	end
	local ok, ds = pcall(function()
		return ctx.actions.decisionState and ctx.actions.decisionState()
	end)
	if ok and type(ds) == "table" and (ds.screen ~= "hud" or ds.cardOnScreen) then
		return false, "screen"
	end
	if #Sheets.stack > 0 then
		return false, "sheet"
	end
	-- (the party screen, the Auction House, a prompt... opened while the years pass)
	local okO, over = pcall(function()
		return ctx.actions.overlayOpen and ctx.actions.overlayOpen()
	end)
	if okO and over then
		return false, "overlay"
	end
	if not self.root.Visible then
		return false, "hidden"
	end
	return true, nil
end

-- several years, one at a time: each is a real +1 YEAR, and the run stops the moment a card
-- needs an answer (or anything else takes the screen), or when you tap to stop it
function Hud:ageYears(n: number): boolean
	if self.chain then
		return false
	end
	local ctx = self.ctx
	local chain = { want = math.max(1, math.floor(n)), done = 0, step = 1, stop = false }
	self.chain = chain
	self:refreshButtons()
	task.spawn(function()
		local st = ctx.state
		for i = 1, chain.want do
			-- (wait out whatever the last year set off: its report, a cutscene, a fight's screen)
			for _ = 1, 400 do
				if not (st.busy or st.applying or st.cinema) then
					break
				end
				task.wait(0.05)
			end
			if chain.stop then
				chain.why = "stopped"
				break
			end
			local ok, why = self:canAgeOn()
			if not ok then
				chain.why = why
				break
			end
			chain.step = i
			self:refreshButtons()
			local before = st.life and st.life.age
			ctx.actions.ageUp()
			for _ = 1, 400 do
				if not (st.busy or st.applying) then
					break
				end
				task.wait(0.05)
			end
			local after = st.life
			if not after or after.age == before then
				chain.why = "stalled" -- (the server said no, or the crew holds the year)
				break
			end
			chain.done += 1
			if after.pending then
				chain.why = "card"
				break
			end
			if i < chain.want then
				-- a beat to see the year land before the next
				task.wait(if Motion.level == "reduced" then 0.25 elseif Motion.level == "lite" then 0.4 else 0.6)
			end
		end
		self.lastChain = chain
		self.chain = nil
		self:refreshButtons()
		if chain.why == "card" then
			-- (the card is up: the button, now DECIDE, gives a nudge)
			Motion.pop(self.ageButton, 1.06)
		end
	end)
	return true
end

-- ── pieces of the life screen, each built by its own function ───────────────
function Hud:buildStoryStrip(ctx: any, root: any)
	-- ── your story: the current goal, always in sight (tap for the Story tab) ──
	local storyStrip = new("TextButton", {
		Name = "StoryStrip",
		AutoButtonColor = false,
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, 120),
		Size = UDim2.new(1, 0, 0, 58),
		Text = "",
		Visible = false,
		ClipsDescendants = true,
		Parent = root,
	}, { Kit.corner(3) })
	Kit.stroke(C.stroke, 1, 0.3).Parent = storyStrip
	self.storyBar = new("Frame", { BackgroundColor3 = C.crimsonHi, BorderSizePixel = 0, Size = UDim2.new(0, 4, 1, 0), Parent = storyStrip })
	-- top line: whose story this is, and its chapters as pips
	self.storyTag = new("TextLabel", {
		Name = "StoryTag",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 7),
		Size = UDim2.new(1, -190, 0, 15),
		Text = "",
		FontFace = F.display,
		TextSize = 13,
		TextColor3 = C.crimsonHi,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = storyStrip,
	})
	self.storyPips = new("Frame", {
		Name = "Chapters",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 9),
		Size = UDim2.new(0, 160, 0, 10),
		Parent = storyStrip,
	}, { Kit.list(4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center) })
	-- under it: what to do now, and when the next chapter comes
	self.storyLabel = new("TextLabel", {
		Name = "StoryGoal",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 25),
		Size = UDim2.new(1, -130, 0, 28),
		Text = "",
		RichText = true,
		FontFace = F.serif,
		TextSize = 13,
		TextColor3 = C.text,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = storyStrip,
	})
	self.storyNext = new("TextLabel", {
		Name = "StoryNext",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 28),
		Size = UDim2.new(0, 110, 0, 22),
		Text = "",
		RichText = true,
		FontFace = F.displayMed,
		TextSize = 12,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = storyStrip,
	})
	storyStrip.Activated:Connect(function()
		if ctx.actions.openStory then
			ctx.actions.openStory()
		end
	end)
	self.storyStrip = storyStrip

end

function Hud:buildYearStrip(root: any)
	-- ── this year: what's left to spend ──
	local yearStrip = new("Frame", {
		Name = "ThisYear",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -86),
		Size = UDim2.new(1, 0, 0, 20),
		Parent = root,
	}, { Kit.list(14, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
	self.yearStrip = yearStrip
	local pill = Theme.isHunter()
	local function counter(name: string, label: string, color: Color3, order: number, tip: string)
		local holder = new("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order, Parent = yearStrip }, {
			Kit.list(4, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center),
		})
		if pill and not Theme.flags.graphite then
			-- (a badge: the word and the dots on a pill of their own color)
			holder.BackgroundColor3 = color
			holder.BackgroundTransparency = 0.84
			Kit.round().Parent = holder
			Kit.padding(0, 10, 0, 10).Parent = holder
			local list = holder:FindFirstChildOfClass("UIListLayout")
			if list then
				list.Padding = UDim.new(0, 5)
			end
		end
		new("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = label,
			FontFace = F.display,
			TextSize = if pill then 13 else 12,
			TextColor3 = if pill and not Theme.flags.graphite then color:Lerp(Color3.new(1, 1, 1), 0.35) else C.sub,
			LayoutOrder = 0,
			Parent = holder,
		})
		Tip.attach(holder, label, tip)
		return { holder = holder, color = color, pips = {} }
	end
	self.counters = {
		actions = counter("Do", "DO", if Theme.flags.graphite then (Theme.part("tab.do") or C.accent) else C.accentHi, 1, "Things you can still do this year. Speed and Intelligence give you more."),
		social = counter("People", "PEOPLE", if Theme.flags.graphite then (Theme.part("people") or C.accent) else C.strange, 2, "Time you still have for family and friends this year. Charisma gives you more."),
	}

end

function Hud:attachStatTips(grid: any)
	for _, key in self.info.stats.order do
		local def = self.info.stats.defs[key]
		local row = grid:FindFirstChild("Stat_" .. key)
		if row and def then
			Tip.attach(row, def.name, function()
				-- what it is, then the perks you have from it, then the next one
				local lines = { def.desc }
				local perks = self.life and self.life.perks and self.life.perks[key]
				if perks then
					for _, p in perks.have do
						table.insert(lines, "Have " .. p.name .. ": " .. p.desc)
					end
					if perks.next then
						table.insert(lines, "At " .. tostring(perks.next.at) .. ": " .. perks.next.name .. ". " .. perks.next.desc)
					end
				end
				local nature = self.life and self.life.nature
				if nature and nature.stat == key then
					table.insert(lines, "Your nature: " .. nature.name .. ". " .. nature.desc)
				end
				return table.concat(lines, "\n")
			end)
		end
	end
end

function Hud:setCounters(life: any)
	-- this year's counters: a pip for each thing you can still do
	local function pips(c, left: number?, total: number?)
		c.holder.Visible = total ~= nil and total > 0
		if not c.holder.Visible then
			return
		end
		for i = 1, math.max(total or 0, #c.pips) do
			local pip = c.pips[i]
			if not pip then
				pip = new("Frame", { Name = "Pip", BorderSizePixel = 0, Size = if Theme.flags.graphite then UDim2.fromOffset(7, 7) else UDim2.fromOffset(10, 10), LayoutOrder = i, Parent = c.holder }, { Kit.round() })
				c.pips[i] = pip
			end
			pip.Visible = i <= (total or 0)
			pip.BackgroundColor3 = if i <= (left or 0) then c.color else C.stroke
		end
	end
	pips(self.counters.actions, life.actionsLeft, life.actionsPerYear)
	pips(self.counters.social, life.socialLeft, life.socialPerYear)
end

function Hud:setStory(story: any)
	if story and story.name then
		local tone = Theme.tone(story.tone)
		self.storyBar.BackgroundColor3 = tone
		self.storyTag.TextColor3 = tone
		self.storyTag.Text = "YOUR STORY  ·  " .. string.upper(story.name)
		local line = if story.ending then story.ending else (story.goal or story.hook or "")
		self.storyLabel.Text = Format.escape(line)
		-- the chapters: behind you, the next one, still ahead
		for _, child in self.storyPips:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for i, ch in story.chapters or {} do
			local pip = new("Frame", {
				Name = "Pip",
				BackgroundColor3 = if ch.state == "done" then tone elseif ch.state == "next" then C.text else C.stroke,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(if ch.state == "next" then 12 else 9, 9),
				LayoutOrder = i,
				Parent = self.storyPips,
			}, { Kit.corner(3) })
			Tip.attach(pip, if ch.title then ch.title else "Age " .. tostring(ch.age), if ch.state == "done" then "Behind you." elseif ch.state == "next" then "Comes at " .. tostring(ch.age) .. "." else nil)
		end
		self.storyNext.Text = if story.ending
			then Format.color("ENDED", C.faint)
			elseif story.nextAge then "NEXT  ·  " .. Format.color("AGE " .. tostring(story.nextAge), C.text)
			else ""
	end
end

-- ── WIDE SCREENS: the left panel. Who you are, at full height. ──────────────
-- Built once; shown when the screen has room for three panels (Hud:setWide). The stat bars
-- and the chips move into it, and the small file card above the log goes away.
function Hud:buildLeft()
	local ctx = self.ctx
	local left = Kit.panel({
		Name = "You",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0, -Layout.GAP, 0, 0),
		Size = UDim2.new(0, 300, 1, 0),
		AutomaticSize = Enum.AutomaticSize.None,
		Visible = false,
		Parent = self.root,
	}, nil, C.accent)
	Kit.padding(12, 14, 12, 14).Parent = left
	self.left = left
	-- (graphite) YOU, IN THE CITY: no box round you. You stand on the edge of your own card, as on the
	-- title, before a plain dark ground (UI/Ground), and the card says who you are
	local open = Theme.isHunter() and Theme.flags.graphite
	if open then
		left.BackgroundTransparency = 1
		for _, c in left:GetChildren() do
			if c:IsA("UIStroke") then
				c.Enabled = false
			end
		end
		self.leftCard = new("Frame", { Name = "Card", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, -14, 1, 12), Size = UDim2.new(1, 28, 0, 200), ZIndex = 0, Parent = left })
		Kit.cut(self.leftCard, { tl = false, cut = 14 })
		self.leftEdge = new("Frame", { Name = "Edge", BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), ZIndex = 2, Parent = self.leftCard }, {
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.7) }) }),
		})
	end
	-- the figure, head to foot, against the height chart
	local stage = new("Frame", {
		Name = "Stage",
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 232),
		ClipsDescendants = true,
		Parent = left,
	})
	Kit.corner(8).Parent = stage
	Kit.stroke(C.strokeHi, 1, if open then 1 else 0.86).Parent = stage
	stage.BackgroundTransparency = if open then 1 else 0
	self.stage = stage
	-- light rising from the floor behind them, in the color of their nature
	self.stageGlow = new("Frame", {
		Name = "Glow",
		BackgroundColor3 = C.accent,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.72),
		Parent = stage,
	}, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.86), NumberSequenceKeypoint.new(1, 0.6) }) }),
	})
	if open then
		-- (the light at their feet)
		self.stageGlow.Size = UDim2.new(1, 0, 0, 12)
		local g = self.stageGlow:FindFirstChildOfClass("UIGradient")
		g.Rotation, g.Transparency = 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) })
	elseif Theme.flags.graphite then
		-- (a sky behind them, down to the floor)
		local sky = Kit.wash(stage, { height = 248, radius = 8 })
		local fade = sky:FindFirstChildOfClass("UIGradient") :: any
		if fade then
			fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.66), NumberSequenceKeypoint.new(0.6, 0.86), NumberSequenceKeypoint.new(1, 1) })
		end
		table.insert(self.lights, sky)
	end
	self.figure = AvatarView.new(ctx, { size = UDim2.fromScale(1, 1), framing = "full", feet = open, chart = not Theme.flags.graphite, background = false, zIndex = 2 })
	self.figure.frame.Parent = stage
	self.leftFile = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 6),
		Size = UDim2.new(0.5, 0, 0, 14),
		Text = "FILE 0000",
		FontFace = F.type,
		TextSize = if Theme.isHunter() then 12 else 13,
		TextColor3 = if Theme.isHunter() then C.accent else C.crimsonHi,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
		Parent = stage,
	})
	self.leftDifficulty = Kit.caps({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 6),
		Size = UDim2.new(0.5, 0, 0, 14),
		TextSize = 12,
		TextColor3 = C.faint,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
		Parent = stage,
	})
	-- the age, big, in the corner of the stage: it rolls over when a year passes
	local dial = new("Frame", {
		Name = "StageAge",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -6),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		ZIndex = 3,
		Parent = stage,
	}, { Kit.list(-4) })
	Kit.caps({ Name = "Word", Text = "AGE", Size = UDim2.fromOffset(40, 12), TextSize = 12, TextColor3 = C.faint, LayoutOrder = 1, ZIndex = 3, Parent = dial })
	self.stageAge = Motion.odometer({ name = "StageDial", textSize = 34, font = F.display, color = C.text, layoutOrder = 2, height = 36, zIndex = 3 })
	self.stageAge.frame.Parent = dial
	self.stageDial = dial
	local stageTap = new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 4, Parent = stage })
	do
		local edge = stage:FindFirstChildOfClass("UIStroke")
		if edge then
			stageTap.MouseEnter:Connect(function()
				Kit.tween(if open then self.stageGlow else edge, 0.12, if open then { BackgroundTransparency = 0 } else { Color = C.accentHi })
			end)
			stageTap.MouseLeave:Connect(function()
				Kit.tween(if open then self.stageGlow else edge, 0.16, if open then { BackgroundTransparency = 0.4 } else { Color = C.stroke })
			end)
		end
	end
	stageTap.Activated:Connect(function()
		ctx.actions.openLife()
	end)
	self.stage = stage
	-- (a long name, Seo-yun Tsujimura, shrinks to fit rather than losing its end)
	self.leftName = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 240),
		Size = UDim2.new(1, 0, 0, 30),
		Text = "",
		FontFace = if Theme.isHunter() then F.title else F.display,
		TextSize = 28,
		TextScaled = true,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = left,
	}, { new("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 17 }) })
	self.leftDials = dialRow({ name = "LeftSub", position = UDim2.fromOffset(0, 272), size = UDim2.new(1, -110, 0, 16), textSize = 13, ageColor = C.accentHi, parent = left })
	self.leftWork = Kit.caps({ Position = UDim2.fromOffset(0, 290), Size = UDim2.new(1, -110, 0, 16), TextSize = 12, TextColor3 = C.accent, TextTruncate = Enum.TextTruncate.AtEnd, Parent = left })
	-- your nature: the stat you lean on
	self.leftNature = new("TextLabel", {
		Name = "Nature",
		BackgroundColor3 = C.accentHi,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 324),
		Size = UDim2.new(0, 0, 0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "",
		FontFace = F.display,
		TextSize = 13,
		TextColor3 = C.accentHi,
		Visible = false,
		Parent = left,
	}, { Kit.corner(3), Kit.padding(0, 8, 0, 8) })
	Tip.attach(self.leftNature, function()
		return (self.life and self.life.nature and self.life.nature.name) or "Your nature"
	end, function()
		return (self.life and self.life.nature and self.life.nature.desc) or nil
	end)
	if Theme.isHunter() then
		-- THE LICENCE: rank and class (or "Unawakened"), then the nature, on one row
		self.licence = new("Frame", {
			Name = "Licence",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 324),
			Size = UDim2.new(1, 0, 0, 22),
			Parent = left,
		}, { Kit.list(6, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
		self.leftNature.Position = UDim2.new()
		self.leftNature.LayoutOrder = 9
		self.leftNature.TextSize = 12
		self.leftNature.Parent = self.licence
		local nc = self.leftNature:FindFirstChildOfClass("UICorner")
		if nc then
			nc.CornerRadius = UDim.new(1, 0)
		end
	end
	self.leftPlace = Kit.caps({ Position = UDim2.fromOffset(0, 308), Size = UDim2.new(1, 0, 0, 14), TextSize = 12, TextColor3 = C.faint, TextTruncate = Enum.TextTruncate.AtEnd, Parent = left })
	self.leftMoney = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 270),
		Size = UDim2.new(0, 110, 0, 22),
		Text = "",
		FontFace = F.mono,
		TextSize = 22,
		TextColor3 = C.money,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = left,
	})
	local leftCurrency = Kit.caps({
		Name = "LeftCurrency",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 292),
		Size = UDim2.new(0, 110, 0, 12),
		Text = self.info.meta.currency,
		TextSize = 12,
		TextColor3 = C.faint,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = left,
	})
	self.leftCurrency = leftCurrency
	-- what's on file: injuries, what you are, what you carry, the state of the City
	local chipTop = 352
	if self.licence then
		-- (the Hunter style: no file number, no world, no second age line, no job and no city
		-- here: the stage says the age, the licence the rank, and the rest is a tap away)
		chipTop = 392
		self.leftFile.Visible = false
		self.leftDifficulty.Visible = false
		self.leftDials.frame.Visible = false
		self.leftWork.Visible = false
		self.leftPlace.Visible = false
		-- the class gets a row of its own under the name, big enough to read at a glance
		stage.Size = UDim2.new(1, 0, 0, 248)
		self.leftName.Position = UDim2.fromOffset(0, 258)
		self.leftClass = HunterUi.classTag(nil, { size = 26, textSize = 17 })
		self.leftClass.Position = UDim2.fromOffset(0, 294)
		self.leftClass.Parent = left
		self.licence.Position = UDim2.fromOffset(0, 330)
		-- the money on a row of its own under the licence: "12 MILLION WON"
		local moneyRow = new("Frame", {
			Name = "MoneyRow",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 360),
			Size = UDim2.new(1, 0, 0, 24),
			Parent = left,
		}, { Kit.list(6, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
		self.leftMoney.AnchorPoint = Vector2.new(0, 0)
		self.leftMoney.Position = UDim2.new()
		self.leftMoney.Size = UDim2.fromOffset(0, 24)
		self.leftMoney.AutomaticSize = Enum.AutomaticSize.X
		self.leftMoney.TextXAlignment = Enum.TextXAlignment.Left
		self.leftMoney.LayoutOrder = 1
		self.leftMoney.Parent = moneyRow
		leftCurrency.AnchorPoint = Vector2.new(0, 0)
		leftCurrency.Position = UDim2.new()
		leftCurrency.Size = UDim2.fromOffset(0, 14)
		leftCurrency.AutomaticSize = Enum.AutomaticSize.X
		leftCurrency.TextSize = 12
		leftCurrency.LayoutOrder = 2
		leftCurrency.Parent = moneyRow
		self.leftStage = stage
		self.leftMoneyRow = moneyRow
	end
	self.leftChips = new("Frame", {
		Name = "ChipSlot",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, chipTop),
		Size = UDim2.new(1, 0, 1, -chipTop - (self.statCount * 32 + 50) - 10),
		ClipsDescendants = true,
		Parent = left,
	})
	if self.licence then
		self:layoutLeft(false)
	end
end

-- (the Hunter style) the left panel top to bottom: the figure takes the room that's left, then
-- the name, the class, the licence, the money, the chips (only when there are some) and the
-- stats on the bottom edge, so there's never a hole between them on any screen height
local LEFT_ROWS = { name = 10, class = 46, licence = 82, money = 112, chips = 144 }
-- the stats' height on the left panel (the MP pool under them)
function Hud:leftStatsH(): number
	if self.fewStats then
		return 20 + (if self.allStats then self.statCount * 32 + 34 else 3 * 32) + 24
	end
	return self.statCount * 32 + (if Theme.flags.graphite then 42 else 50)
end

-- THE THREE STATS OF THIS LIFE: Health, then what the class fights with. With no class yet, the
-- two that are highest: what this child is turning into.
function Hud:mainStats(): { [string]: boolean }
	local life, out = self.life, {}
	local order, defs = self.info.stats.order, self.info.stats.defs
	local vital = self.info.stats.vital or (if defs.health then "health" else nil)
	local n = 0
	local function take(key: string?)
		if key and defs[key] and not out[key] and n < 3 then
			out[key] = true
			n += 1
		end
	end
	take(vital)
	local class = life and Hud.rankOf(life) and Hud.classOf(life)
	local def = class and Theme.classes[string.lower(tostring(class))]
	for word in string.gmatch(if def then def.stats else "", "%a+") do
		for _, key in order do
			if string.lower(defs[key].name) == string.lower(word) then
				take(key)
			end
		end
	end
	local rest = {}
	for i, key in order do
		table.insert(rest, { key = key, i = i, v = life and life.stats and tonumber(life.stats[key]) or 0 })
	end
	table.sort(rest, function(a, b)
		return if a.v ~= b.v then a.v > b.v else a.i < b.i
	end)
	for _, e in rest do
		take(e.key)
	end
	return out
end

-- which stats show, and how tall their panel is: three, or all of them
function Hud:layoutStats()
	if not self.fewStats then
		return
	end
	local full, all = self.full, self.allStats == true
	local main = self:mainStats()
	for key, bar in self.statBars do
		bar.frame.Visible = all or main[key] == true
	end
	self.sanityRow.Visible = all
	self.moreWord.Text = if all then "FEWER" elseif full then "ALL STATS" else "ALL"
	local old = self.moreStats:FindFirstChild("Chevron")
	if old then
		old:Destroy()
	end
	local mark = Kit.chevron(self.moreStats, 12, C.accentHi, if all then "up" else "down", 4)
	mark.AnchorPoint = Vector2.new(1, 0.5)
	mark.Position = UDim2.new(1, if full then 0 else -2, 0.5, 0)
	if full then
		local shown = if all then self.statCount else 3
		self.statGrid.Size = UDim2.new(1, 0, 0, shown * 32 - 6)
		self.sanityRow.Position = UDim2.fromOffset(0, self.statCount * 32)
		self.moreStats.Position = UDim2.fromOffset(0, shown * 32 + (if all then 34 else 0) - 4)
		self.moreStats.Size = UDim2.new(1, 0, 0, 30)
		self.statsPanel.Size = UDim2.new(1, 0, 0, self:leftStatsH())
		if self.licence then
			self:layoutLeft(self.leftChips.Visible)
		end
	else
		-- (a phone: the three and the button in one row; all of them take two rows more)
		local rows = if all then self.statRows else 1
		self.statsH = rows * 34 + 14 + (if all then 30 else 0)
		self.statGrid.Size = UDim2.new(1, 0, 0, rows * 34 - 8)
		if all then
			self.moreStats.Position = UDim2.fromOffset(0, rows * 34 - 6)
			self.moreStats.Size = UDim2.new(1, 0, 0, 34)
		else
			self.moreStats.Position = UDim2.new(0.75, 4, 0, -9)
			self.moreStats.Size = UDim2.new(0.25, -4, 0, 44)
		end
		self.statsPanel.Size = UDim2.new(1, 0, 0, self.statsH)
		self:layout()
	end
end
function Hud:layoutLeft(hasChips: boolean)
	if not (self.leftStage and self.licence) then
		return
	end
	local statsH = self:leftStatsH()
	local LEFT_CHIPS_H = if self.lifeStrip and self.lifeStrip.wide then self.lifeStrip:height() else LifeStrip.WIDE_H
	local below = LEFT_ROWS.chips + (if hasChips then LEFT_CHIPS_H else 0) + Theme.space.s + statsH
	self.leftStage.Size = UDim2.new(1, 0, 1, -below)
	if self.leftCard then
		self.leftCard.Size = UDim2.new(1, 28, 0, below + 12)
	end
	local function at(d: number): UDim2
		return UDim2.new(0, 0, 1, d - below)
	end
	self.leftName.Position = at(LEFT_ROWS.name)
	if self.leftClass then
		self.leftClass.Position = at(LEFT_ROWS.class)
	end
	self.licence.Position = at(LEFT_ROWS.licence)
	if self.leftMoneyRow then
		self.leftMoneyRow.Position = at(LEFT_ROWS.money)
	end
	self.leftChips.Position = at(LEFT_ROWS.chips)
	self.leftChips.Size = UDim2.new(1, 0, 0, if hasChips then LEFT_CHIPS_H else 0)
	self.leftChips.Visible = hasChips
end

function Hud:show(visible: boolean)
	self.root.Visible = visible
end

-- WHAT YOUR LIFE STANDS BEFORE (UI/Ground): plain, with one soft light behind your Hunter. `under` is
-- the layer under every page (App: LifeSimBack)
function Hud:setPlace(under: Instance)
	self.ground = Ground.page(under)
	local function follow()
		self.ground.frame.Visible = self.root.Visible
	end
	self.root:GetPropertyChangedSignal("Visible"):Connect(follow)
	follow()
end

-- the crew's age-up ready check (crew.age from the server), or nil
function Hud:setCrewAge(age)
	self.crewAge = age
	self:refreshButtons()
end

function Hud:setBusy(busy: boolean)
	self.busy = busy
	self:refreshButtons()
end

-- THE WAY OUT INTO THE CITY says what waits there: people while you're young, Gates once you can
function Hud:sayCity()
	local walk = self.walkButton
	local face = walk and walk:FindFirstChild("Face")
	if not face or not self.life then
		return
	end
	local line = walk:FindFirstChild("Line")
	if not line then
		line = new("TextLabel", { Name = "Line", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -8, 0, 15), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = walk.ZIndex + 1, Parent = walk })
		face.Position = UDim2.fromOffset(0, 7)
		face.Size = UDim2.new(1, 0, 0, 28)
	end
	-- (a rank and no licence: the same button is GET MY LICENCE until it's pressed once)
	local hw = self.life.hw or {}
	-- (before 12 there is no city: the button is SKIP TO 12)
	local child = self.life.alive ~= false and (self.life.age or 12) < 12 and self.ctx.actions.skipToTwelve ~= nil
	local word = walk:FindFirstChild("Word", true)
	if word then
		word.Text = if child then (if self.wide then "SKIP TO 12" else "SKIP") elseif hw.canLicence then (if self.wide then "GET MY LICENSE" else "LICENSE") elseif self.wide then "ENTER CITY" else "CITY"
	end
	line.Text = if child then (if self.wide then "Straight to Rank Day" else "To age 12") elseif hw.canLicence then (if self.wide then "One press. No exam." else "One press, free")
		elseif hw.licensed and Hud.rankOf(self.life) then (if self.wide then "Gates, bosses and work" else "Gates and work")
		elseif hw.rewritten then "No Gates here"
		else (if self.wide then "Opens at 12" else "From age 12")
end

function Hud:refreshButtons()
	local life = self.life
	local pending = life and life.pending ~= nil
	local alive = life and life.alive
	local canAct = alive and not pending and not self.busy
	-- with a card waiting, the button says DECIDE and brings the card back; while years pass, a
	-- tap stops them (so it stays pressable while each one is fetched)
	self.setAgeEnabled(canAct == true or (alive == true and pending and not self.busy) or self.chain ~= nil)
	self.setActivitiesEnabled(canAct == true)
	self.setMenuEnabled(not self.busy)
	local crewAge = self.crewAge
	local function two(title: string, sub: string): string
		return title .. '\n<font size="12">' .. sub .. "</font>"
	end
	local chain, hold = self.chain, self.hold
	local mood = "busy"
	if chain then
		-- years passing: which one, and how to stop
		self.ageLabel.Text = two(string.format("YEAR %d/%d", chain.step or 1, chain.want), if chain.stop then "STOPPING" else "TAP TO STOP")
		mood = "hold"
	elseif hold and hold.shown and not hold.cancelled then
		self.ageLabel.Text = two(if hold.level >= 2 then string.format("%d YEARS", hold.level) else "HOLD", if hold.level >= 5 then "LET GO" elseif hold.level >= 2 then "LET GO, OR HOLD FOR 5" else "HOLD FOR 2 OR 5")
		mood = "hold"
	elseif pending then
		self.ageLabel.Text = two("DECIDE", "A CARD IS WAITING")
		mood = if alive and not self.busy then "decide" else "busy"
	elseif life and crewAge and crewAge.youReady then
		-- waiting on the crew: press again to take it back
		self.ageLabel.Text = string.format('READY %d/%d\n<font size="12">WAITING FOR YOUR CREW</font>', crewAge.ready or 0, crewAge.total or 0)
		mood = "busy"
	elseif life and crewAge then
		self.ageLabel.Text = string.format('+1 YEAR\n<font size="12">CREW READY %d/%d</font>', crewAge.ready or 0, crewAge.total or 0)
		mood = if canAct then "idle" else "busy"
	elseif life then
		local nextStep=self:previewText(false)
		-- (what this very press brings, when there is something: a tin that opens, a door, a story's next part)
		local w = self.ageButton.AbsoluteSize.X
		local brings = AheadUi.next(life)
		if brings and w > 0 and #brings * 7.6 + 24 <= w then
			nextStep = brings
		end
        self.ageLabel.Text = two("+1 YEAR", nextStep)
		mood = if canAct then "idle" else "busy"
	else
		self.ageLabel.Text = "+1 YEAR"
	end
	self:setAgeMood(mood)
	self:sayCity()
end

function Hud:setLife(life)
	local previous = self.life
	self.life = life
	local info = self.info
	local word = (info.city and info.city.word) or "Ward"
	self.fileLabel.Text = fileText(life)
	-- "District 16 · Backstreets" (a District whose name is just its number isn't said twice)
	local _ = word
	self.placeLabel.Text = placeText(info, life)
	self.lifePlace = life.district and life.district.id
	for _, light in self.lights do
		light.BackgroundColor3 = Theme.lifeLight(life.age, life.year, self.lifePlace)
	end
	local hunter = Theme.isHunter()
	local rank = if hunter then Hud.rankOf(life) else nil
	local class = if hunter and rank then Hud.classOf(life) else nil
	if self.ground then
		self.ground.set({ color = if rank then Theme.rankColor(rank) else nil, dead = not life.alive })
	end
	if hunter then
		-- (docs/GUI.md) the whole interface takes your class's colour
		Theme.setClass(class)
	end
	if self.portraitRank then
		self.portraitRank:ClearAllChildren()
		if rank then
			HunterUi.rankBadge(rank, 24).Parent = self.portraitRank
			Kit.raise(self.portraitRank, 4)
		end
	end
	self.nameLabel.Text = life.first .. " " .. life.last -- (as the city writes it: UI/CityMenu)
	local work = if life.career then (life.career.rank .. ", " .. life.career.name) else "No work"
	-- the same life a year (or more) on: the numbers roll and the year is marked (Hud:yearPassed)
	local sameLife = previous ~= nil and previous.id == life.id
	local aged = sameLife and (life.age or 0) > (previous.age or 0)
	self.subDials:set(life, work, aged)
	-- (past a thousand million it's billions: "1.25" over "billion won", Engine/Money)
	local amount, unit = Format.moneyParts(life.money, self.info)
	self.moneyLabel.Text = amount
	self.moneyLabel.TextColor3 = if life.money < 0 then C.bad else C.money
	if self.currencyCaption then
		self.currencyCaption.Text = unit
	end
	if self.leftCurrency then
		self.leftCurrency.Text = unit
	end
	if self.left then
		self.leftFile.Text = self.fileLabel.Text
		self.leftName.Text = self.nameLabel.Text
		self.leftDials:set(life, nil, aged)
		self.stageAge:set(life.age or 0, aged)
		self.leftWork.Text = string.upper(work)
		self.leftPlace.Text = self.placeLabel.Text
		self.leftMoney.Text = self.moneyLabel.Text
		self.leftMoney.TextColor3 = self.moneyLabel.TextColor3
		local hard = life.difficulty
		self.leftDifficulty.Text = if hard then string.upper(hard.name) .. (if hard.lives and hard.lives.total > 1 then string.format("  ·  %d %s LEFT", hard.lives.left, if hard.lives.left == 1 then "LIFE" else "LIVES") else "") else ""
		if self.leftNature then
			local nature = life.nature
			self.leftNature.Visible = nature ~= nil
			if nature then
				local sdef = info.stats.defs[nature.stat]
				local color = if sdef and sdef.color then Theme.rgb(sdef.color) else C.accentHi
				self.leftNature.Text = string.upper(nature.name)
				self.leftNature.TextColor3 = if Theme.flags.graphite then C.sub else color
				self.leftNature.BackgroundColor3 = if Theme.flags.graphite then C.strokeHi else color
				self.stageGlow.BackgroundColor3 = color
			else
				self.stageGlow.BackgroundColor3 = C.accent
			end
		end
		if self.licence then
			for _, c in self.licence:GetChildren() do
				if c:IsA("GuiObject") and c ~= self.leftNature then
					c:Destroy()
				end
			end
			if rank then
				local pill = HunterUi.rankPill(rank, Theme.rankLetters[rank] .. "-rank Hunter", 22)
				pill.LayoutOrder = 1
				pill.Parent = self.licence
				Tip.attach(pill, life.form.name, life.form.desc)
				-- the light on the stage is the rank's
				self.stageGlow.BackgroundColor3 = Theme.rankColor(rank)
				if self.leftEdge then
					self.leftEdge.BackgroundColor3 = Theme.rankColor(rank)
				end
			else
				local pill = Kit.chip("Unawakened", C.faint, 1)
				pill.Size = UDim2.new(0, 0, 0, 22)
				pill.Parent = self.licence
				Tip.attach(pill, "Unawakened", "No mana has woken in you. Most people never awaken; some do, at any age.")
			end
		end
		self.figure:set(life.appearance)
		-- (behind you, the place your days are spent: home, then school, then your work or the street)
		if hunter and self.stage and self.wide and not self.leftCard then
			local place = if (life.age or 0) < 6 then "home" elseif (life.age or 0) < 18 then "school" elseif life.hw and life.hw.licensed then "hunter_plaza" elseif life.job then "office" else "street"
			if self.stagePlace ~= place then
				self.stagePlace = place
				if self.stageArt then
					self.stageArt:Destroy()
				end
				self.stageArt = Kit.hero({ parent = self.stage, scene = place, seed = 7, color = C.accent, size = UDim2.fromScale(1, 1), zIndex = 0, radius = 8, even = 0.5 })
			end
		end
	end
	-- YOUR CLASS, plainly, by the name (left panel and the phone's file card)
	if hunter then
		local classId = if rank then Hud.classOf(life) else nil
		local pickedId, pickedWords = nil, nil
		if not classId then
			pickedId, pickedWords = HunterUi.picked(life)
		end
		for _, tag in { self.leftClass, self.headClass } do
			if tag then
				HunterUi.setClassTag(tag, classId or pickedId, nil, pickedWords)
				if not tag:GetAttribute("Tipped") then
					tag:SetAttribute("Tipped", true)
					Tip.attach(tag, function()
						local id = self.life and Hud.rankOf(self.life) and Hud.classOf(self.life)
						local def = id and Theme.classes[id]
						local _, words = HunterUi.picked(self.life)
						return if def then def.name else words or "No class yet"
					end, function()
						local id = self.life and Hud.rankOf(self.life) and Hud.classOf(self.life)
						local def = id and Theme.classes[id]
						local mine = HunterUi.picked(self.life)
						return if def then (def.line .. " Leans on " .. def.stats .. ".")
							elseif mine then "The class you picked. You wake up as one on Rank Day, at 12."
							else "You get a class when you awaken."
					end)
				end
			end
		end
		-- a quiet line of the class's colour along the panel's top
		if self.left then
			local accent = self.left:FindFirstChild("ClassAccent")
			if not accent then
				accent = new("Frame", {
					Name = "ClassAccent",
					BorderSizePixel = 0,
					BackgroundTransparency = 0.35,
					Position = UDim2.new(0, -14, 0, -12),
					Size = UDim2.new(1, 28, 0, 3),
					ZIndex = 3,
					Parent = self.left,
				})
			end
			accent.Visible = classId ~= nil and not Theme.flags.graphite
			if classId then
				accent.BackgroundColor3 = Theme.classColor(classId)
			end
		end
	end

	for _, chip in self.chips:GetChildren() do
		if chip:IsA("GuiObject") then
			chip:Destroy()
		end
	end
	-- every chip says what it is when you hover it (or tap it on a phone)
	local order = 0
	local function chip(text: string, color: Color3, title: string, body: string?)
		order += 1
		local c = Kit.chip(text, color, order)
		c.Parent = self.chips
		Tip.attach(c, title, body)
	end
	for _, c in life.conditions or {} do
		local left = if (c.years or 0) > 0 then string.format("%d more year%s.", c.years, if c.years == 1 then "" else "s") else ""
		chip(c.name .. " · " .. c.years .. "y", if c.good then C.good else C.crimsonHi, c.name, ((c.desc or "") .. " " .. left))
	end
	if life.form and life.form.id ~= "human" and not (self.licence and rank) then
		chip(life.form.name, if rank then Theme.rankColor(rank) else C.strange, life.form.name, life.form.desc or "What you've become.")
	end
	for _, g in life.gear or {} do
		-- (the chip says the gear's name; what's in brackets, its enchants, is in the tip)
		local short = string.gsub(g.name, "%s*%b()", "")
		chip(if short ~= "" then short else g.name, C.sub, g.name, ((g.desc or "") .. (if g.effect then " " .. g.effect else "")))
	end
	for _, w in life.world do
		chip(w.label, C.sub, w.name or (if Theme.isHunter() then "The world" else "The City"), w.label)
	end
	-- (v0.12) what kind of year it is: a hard one, or one with a mood of its own
	if life.crisis then
		chip(life.crisis.name, if life.crisis.color then Theme.rgb(life.crisis.color) else C.crimsonHi, life.crisis.name, (life.crisis.text or "") .. " All year: every fight is harder, and bad luck comes more often.")
	elseif life.mood then
		chip(life.mood.name, if life.mood.color then Theme.rgb(life.mood.color) else C.accentHi, life.mood.name, life.mood.text)
	end
	if order == 0 and not hunter then
		Kit.chip("No marks on file", C.faint, 1).Parent = self.chips
	end
	if hunter then
		if self.lifeStrip then
			-- (what a row of little tags said is one word under MOOD, and all of it on a tap)
			self.lifeStrip:set(life)
			self:placeStrip()
			self:layoutLeft(true)
		else
			self.chips.Visible = order > 0 or self.full == true
			self:setHeaderH(if order > 0 then HEAD_H + 28 else HEAD_H)
			self:layoutLeft(order > 0)
		end
	end

	local vitalKey = info.stats and info.stats.vital
	for key, bar in self.statBars do
		-- (v0.13) a stat whose limit is past 100 shows it ("104/115"), and its bar fills to it
		local cap = life.caps and life.caps[key]
		local isVital = key == vitalKey or key == "health"
		if bar.changed then
			-- what this year has changed so far (a new year starts the count again)
			if not self.yearBase or self.yearBase.id ~= life.id or self.yearBase.age ~= life.age then
				self.yearBase = { id = life.id, age = life.age, stats = table.clone(if sameLife and previous and previous.stats then previous.stats else life.stats) }
			end
			bar.changed((life.stats[key] or 0) - (self.yearBase.stats[key] or 0))
		end
		bar.set(life.stats[key] or 0, if isVital and life.maxHealth then life.maxHealth elseif cap and cap > 100 then cap else nil, not isVital)
	end
	if self.fewStats then
		-- (which three only changes with the class, or as a child grows into something)
		local names = {}
		for key in self:mainStats() do
			table.insert(names, key)
		end
		table.sort(names)
		local key = table.concat(names, " ")
		if key ~= self.mainKey then
			self.mainKey = key
			self:layoutStats()
		end
	end

	if self.noSanity then
		-- MP: out of a fight the pool is full; the row says how deep it is and how fast it refills
		local mp = life.mp
		local max = (type(mp) == "table" and tonumber(mp.max)) or 0
		local regen = (type(mp) == "table" and tonumber(mp.regen)) or 0
		Kit.tween(self.sanityFill, 0.3, { Size = UDim2.new(if max > 0 then 1 else 0, 0, 1, 0) })
		self.sanityLabel.Text = if Theme.flags.graphite then "POOL " .. Format.color(tostring(max), C.text) else "MP " .. Format.color(tostring(max), Theme.tint.mana)
		self.headsLabel.Text = string.format("+%.1f/s", regen)
	else
		local s = life.sanity or 0
		local range = math.max(1, info.stats.sanity.max - info.stats.sanity.min)
		local w = math.abs(s) / range
		if s >= 0 then
			Kit.tween(self.sanityFill, 0.3, { Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(w, 0, 1, 0) })
			self.sanityFill.BackgroundColor3 = C.strange
		else
			Kit.tween(self.sanityFill, 0.3, { Position = UDim2.new(0.5 - w, 0, 0, 0), Size = UDim2.new(w, 0, 1, 0) })
			self.sanityFill.BackgroundColor3 = C.crimsonHi
		end
		self.sanityLabel.Text = "SANITY " .. Format.color(Format.signed(s), if s >= 0 then C.strange else C.crimsonHi)
		local heads = math.clamp(50 + s, 5, 95)
		self.headsLabel.Text = "HEADS " .. heads .. "%"
	end

	-- the story strip: "YOUR STORY  Collateral · The loan comes due when you turn sixteen."
	local story = life.story
	self:setStory(story)
	local showStory = story ~= nil and story.name ~= nil
	if self.storyStrip.Visible ~= showStory then
		self.storyStrip.Visible = showStory
		self:layout()
	end
	-- NEXT GOAL: one clear thing to do now (a life that's over has none here)
	NextGoalUi.set(self, if life.alive then life.nextGoal else nil)
	AheadUi.set(self, life)

	self.actionsBadge.Text = tostring(life.actionsLeft)
	self.actionsBadge.Visible = life.actionsLeft > 0
	self:setCounters(life)
	self:refreshButtons()
	self.portrait:set(life.appearance)
	self:setCompanions(life.relations or {})
	-- the file card's bracket color (a cosmetic)
	local frameId = life.appearance and life.appearance.look and life.appearance.look.frame
	if frameId ~= self.frameId then
		self.frameId = frameId
		local color = C.accent
		local cos = self.info.avatar and self.info.avatar.cosmetics
		for _, o in (cos and cos.frame and cos.frame.options) or {} do
			if o.id == frameId and o.color then
				color = Color3.fromRGB(o.color[1], o.color[2], o.color[3])
			end
		end
		local brackets = self.header:FindFirstChild("Brackets", true)
		for _, f in (brackets and brackets:GetChildren()) or {} do
			if f:IsA("Frame") then
				f.BackgroundColor3 = color
			end
		end
	end
	local goals = self.navButtons and self.navButtons.goals
	if goals then
		local n = #(life.ambitions or {})
		goals.Text = if n > 0 then "GOALS " .. n else "GOALS"
	end

	-- feedback for the same life (not when a new one starts)
	if aged then
		self:yearPassed(previous, life)
	end
	if sameLife and hunter then
		-- a rank up while living your life (an awakening has a scene of its own)
		local was = Hud.rankOf(previous)
		if rank and was and was >= 1 and rank > was then
			self:playMoment({
				kind = "rank", hold = 5, kicker = "Rank up", title = string.format("%s-rank Hunter", Theme.rankLetters[rank] or "?"),
				sub = Hud.RANK_LINES[rank], color = Theme.rankColor(rank), sound = "rankUp",
				-- (what it opens: Hunter/RankNews)
				gains = Hud.rankNews(rank),
				badge = function(px)
					return HunterUi.rankBadge(rank, px)
				end,
			})
		end
		-- a class of your own: its name comes up in its own colour
		local had = if was then Hud.classOf(previous) else nil
		local def = class and Theme.classes[class]
		if def and not had then
			self:playMoment({
				kind = "class", hold = 6, kicker = if was then "Your class" else "You awakened", title = def.name, sub = def.line .. " Leans on " .. def.stats .. ".",
				color = Theme.classColor(class), sound = "rankUp",
				badge = function(px)
					return HunterUi.classIcon(class, px, Theme.classColor(class))
				end,
			})
		end
	end
	if previous and previous.id == life.id then
		for key, bar in self.statBars do
			popup(bar.anchor, (life.stats[key] or 0) - (previous.stats[key] or 0))
		end
		if self.noSanity then
			local was = type(previous.mp) == "table" and tonumber(previous.mp.max) or 0
			local is = type(life.mp) == "table" and tonumber(life.mp.max) or 0
			popup(self.sanityLabel, is - was, Theme.tint.mana, C.crimsonHi)
		else
			popup(self.headsLabel, (life.sanity or 0) - (previous.sanity or 0), C.strange, C.crimsonHi)
		end
		-- (money: "+12M", "+1.25B" for a Hunter's millions; another game's money as a number)
		local unitIsMillions = string.match(tostring(self.info.meta.currency or ""), "^million%s") ~= nil
		popup(self.moneyLabel, life.money - previous.money, C.money, C.bad, if unitIsMillions then Format.moneyShort else nil)
		local fx = self.ctx.fx
		if fx then
			local vital = (self.info.stats and self.info.stats.vital) or "fortitude"
			local hurt = (previous.stats[vital] or 0) - (life.stats[vital] or 0)
			if hurt >= 5 then
				fx.flash(C.crimson, math.clamp(hurt / 30, 0.15, 0.45))
				Kit.shake(self.root, math.clamp(hurt // 2, 3, 10), 0.25)
			end
			local shaken = (previous.sanity or 0) - (life.sanity or 0)
			if shaken >= 4 or ((life.sanity or 0) <= -25 and shaken > 0) then
				fx.static(math.clamp(shaken / 12, 0.3, 1))
			end
		end
	end
end

-- Stacks the optional strips (companions, world event) above the log.
-- On a wide screen the side panels carry the tabs (and the hub has the activities), so the
-- nav row goes and the year button grows.
-- the stats have a box of their own on a phone; on a wide page they are part of your card
function Hud:boxStats(boxed: boolean)
	local stats = self.statsPanel
	stats.BackgroundTransparency = if boxed then 0 else 1
	local edge, pad = stats:FindFirstChildOfClass("UIStroke"), stats:FindFirstChildOfClass("UIPadding")
	if edge then
		edge.Enabled = boxed
	end
	if pad then
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, if boxed then 14 else 0), UDim.new(0, if boxed then 14 else 0)
	end
end

function Hud:setWide(wide: boolean, leftW: number?)
	self.wide = wide
	-- three panels: the left one takes the figure, the stats and the chips
	local full = wide and leftW ~= nil
	self.full = full
	if self.left then
		self.left.Visible = full
		self.header.Visible = not full
		local stats, grid = self.statsPanel, self.statGridLayout
		local chipList = self.chips:FindFirstChildOfClass("UIListLayout")
		if full then
			self.left.Size = UDim2.new(0, leftW :: number, 1, 0)
			stats.Parent = self.left
			stats.Position = UDim2.new(0, 0, 1, 0)
			stats.Size = UDim2.new(1, 0, 0, self:leftStatsH())
			self:boxStats(self.leftCard == nil)
			grid.CellSize = UDim2.new(1, 0, 0, 26)
			grid.CellPadding = UDim2.new(0, 0, 0, 6)
			self.statGrid.Size = UDim2.new(1, 0, 0, self.statCount * 32 - 6)
			self.sanityRow.AnchorPoint = Vector2.new(0, 0)
			self.sanityRow.Position = UDim2.new(0, 0, 0, self.statCount * 32)
			self.sanityRow.Size = UDim2.new(1, 0, 0, 28)
			self.headsLabel.Visible = true
			self.sanityLabel.Size = UDim2.new(0.55, 0, 0, 15)
			-- the chips wrap instead of scrolling sideways
			self.chips.Visible = self.lifeStrip == nil
			if self.lifeStrip then
				self.lifeStrip:shape(true)
				self.lifeStrip.frame.Position = UDim2.new()
				self.lifeStrip.frame.Parent = self.leftChips
			end
			self.chips.Parent = self.leftChips
			self.chips.Position = UDim2.fromOffset(0, 0)
			self.chips.Size = UDim2.fromScale(1, 1)
			self.chips.AutomaticCanvasSize = Enum.AutomaticSize.Y
			self.chips.ScrollingDirection = Enum.ScrollingDirection.Y
			if chipList then
				chipList.Wraps = true
			end
		else
			local rows = self.statRows
			stats.Parent = self.root
			self:boxStats(true)
			stats.Position = UDim2.new(0, 0, 1, -114 - self.tabsH)
			stats.Size = UDim2.new(1, 0, 0, self.statsH)
			if self.statCols == 4 then
				grid.CellSize = UDim2.new(0.25, -12, 0, 26)
				grid.CellPadding = UDim2.new(0, 16, 0, 8)
				self.statGrid.Size = UDim2.new(1, 0, 0, rows * 34 - 8)
				-- the mana pool takes the last place of the grid
				self.sanityRow.AnchorPoint = Vector2.new(1, 0)
				self.sanityRow.Position = UDim2.new(1, 0, 0, (rows - 1) * 34)
				self.sanityRow.Size = UDim2.new(0.25, -12, 0, 26)
				self.headsLabel.Visible = false
				self.sanityLabel.Size = UDim2.new(1, 0, 0, 15)
			else
				grid.CellSize = UDim2.new(0.5, -8, 0, 26)
				grid.CellPadding = UDim2.new(0, 16, 0, 6)
				self.statGrid.Size = UDim2.new(1, 0, 0, rows * 32 - 6)
				self.sanityRow.Position = UDim2.new(0, 0, 0, rows * 32 + 2)
			end
			if self.lifeStrip then
				self.lifeStrip:shape(false)
				self.lifeStrip.frame.Parent = self.header
				self:placeStrip()
			end
			self.chips.Parent = self.header
			self.chips.Position = UDim2.new(0, 0, 1, -24)
			self.chips.Size = UDim2.new(1, 0, 0, 24)
			self.chips.AutomaticCanvasSize = Enum.AutomaticSize.X
			self.chips.ScrollingDirection = Enum.ScrollingDirection.X
			if chipList then
				chipList.Wraps = false
			end
		end
	end
	if Theme.isHunter() then
		for _, bar in self.statBars or {} do
			if bar.label and bar.def then
				local name = bar.def.name
				bar.label.Text = string.upper(if full or #name <= 5 then name else (bar.def.short or name))
				if bar.tight then
					bar.tight(not full)
				end
			end
		end
	end
	if self.nav then
		self.nav.Visible = not wide
	end
	if self.tabsRule then
		self.tabsRule.Visible = not wide
	end
	-- (the tabs are along the bottom on a phone only: the year button comes down without them)
	local lift = if wide then 0 else self.tabsH
	self.lift = lift
	self.actionBar.Position = UDim2.new(0, 0, 1, -lift)
	self.yearStrip.Position = UDim2.new(0, 0, 1, -lift - (if Theme.flags.graphite then 76 else 86))
	if self.activitiesButton then
		self.activitiesButton.Visible = not wide
	end
	-- (the year button moves with its holder: the aura behind it comes along)
	local age, life = self.ageHolder, self.lifeButton
	if age and life then
		if wide then
			life.AnchorPoint = Vector2.new(0, 0.5)
			life.Position = UDim2.new(0, 0, 0.5, 0)
			life.Size = UDim2.new(0.3, -6, 0, 56)
			age.AnchorPoint = Vector2.new(1, 0.5)
			age.Position = UDim2.new(1, 0, 0.5, 0)
			age.Size = UDim2.new(0.7, -6, 0, 70)
		else
			life.AnchorPoint = Vector2.new(1, 0.5)
			life.Position = UDim2.new(1, 0, 0.5, 0)
			life.Size = UDim2.new(0.3, -6, 0, 56)
			age.AnchorPoint = Vector2.new(0.5, 0.5)
			age.Position = UDim2.new(0.5, 0, 0.5, 0)
			age.Size = UDim2.new(0.4, -4, 0, 70)
			if self.tabsH > 0 then
				-- (the year button is the big one; the city beside it)
				life.Size = UDim2.new(0.3, -4, 0, 60)
				age.AnchorPoint = Vector2.new(0, 0.5)
				age.Position = UDim2.new(0, 0, 0.5, 0)
				age.Size = UDim2.new(0.7, -4, 0, 60)
			end
		end
	end
	-- the walk button says all of it where there's room
	self:sayCity()
	self:layoutStats()
	self:layout()
end

-- the file card grows a row while it has chips to show (the Hunter style), and what's under it
-- moves with it
-- (a phone) the four facts, and what comes first under them, along the header's bottom
function Hud:placeStrip()
	local strip = self.lifeStrip
	if strip and not strip.wide then
		local h = strip:height()
		strip.frame.Position = UDim2.new(0, 0, 1, -h + 4)
		self:setHeaderH(HEAD_H + h + 2)
	end
end

function Hud:setHeaderH(h: number)
	if self.headerH == h then
		return
	end
	self.headerH = h
	self.header.Size = UDim2.new(1, 0, 0, h)
	if self.nav and self.tabsH == 0 then
		self.nav.Position = UDim2.new(0, 0, 0, h + 8)
	end
	self:layout()
end

function Hud:layout()
	local headerH, navH = self.headerH or 112, self.navH or 34
	local top = if self.full then 0 elseif self.wide or navH == 0 then headerH + 8 else headerH + navH + 16
	if self.goalStrip and self.goalStrip.Visible then
		NextGoalUi.refit(self)
		self.goalStrip.Position = UDim2.new(0, 0, 0, top)
		top += NextGoalUi.heightOf(self) + 6
	end
	-- (a notice's own room, while there is one: under NEXT GOAL, never over your name)
	self.alertY = top
	if (self.alertRoom or 0) > 0 then
		top += self.alertRoom + 6
	end
	if self.storyStrip and self.storyStrip.Visible then
		self.storyStrip.Position = UDim2.new(0, 0, 0, top)
		top += 64
	end
	if self.companions and self.companions.Visible then
		self.companions.Position = UDim2.new(0, 0, 0, top)
		top += 52
	end
	if self.worldStrip and self.worldStrip.Visible then
		self.worldStrip.Position = UDim2.new(0, 0, 0, top)
		top += 46
	end
	self.logPanel.Position = UDim2.new(0, 0, 0, top)
	-- under the log: the stats (unless they're in the left panel), this year's counters and
	-- the action bar
	local lift = if Theme.flags.graphite then (self.lift or self.tabsH) - 10 else 0
	local ahead = if self.aheadStrip and self.aheadStrip.Visible then AheadUi.H + 6 else 0
	self.logPanel.Size = UDim2.new(1, 0, 1, -top - lift - ahead - (if self.full then 118 else self.statsH + 122))
	if ahead > 0 then
		self.aheadStrip.Position = UDim2.new(0, 0, 1, -lift - (if self.full then 112 else self.statsH + 120))
	end
	if self.statsPanel and not self.full then
		self.statsPanel.Position = UDim2.new(0, 0, 1, -114 - lift)
	end
end

-- UI/Alerts asks for room for its cards, `h` high, and hears where that room is (nil: this page has
-- none to give; a wide one keeps the strip over its panels). The log steps down and keeps its place.
function Hud:roomForAlert(h: number): number?
	if self.full or not self.root.Visible or not self.life then
		h = 0
	end
	if h ~= (self.alertRoom or 0) then
		self.alertRoom = h
		self:layout()
	end
	return if h > 0 then self.alertY else nil
end

function Hud:setMusicLabel(on: boolean)
	local b = self.navButtons and self.navButtons.music
	if b then
		b.Text = if on then "MUSIC" else "MUTED"
		b.TextColor3 = if on then C.sub else C.faint
	end
end

-- Linked friends (other players) shown in a strip under the file card.
function Hud:setCompanions(relations)
	local friends = {}
	for _, rel in relations do
		if rel.linked and rel.alive then
			table.insert(friends, rel)
		end
	end
	local show = #friends > 0
	self.companions.Visible = show
	self:layout()
	local key = {}
	for _, rel in friends do
		table.insert(key, tostring(rel.userId) .. (if rel.online then "+" else "-") .. rel.name .. Format.number(rel.age))
	end
	local sig = table.concat(key, ";")
	if sig == self.companionSig then
		-- same people: only refresh how they look
		for _, rel in friends do
			local view = self.companionViews[rel.userId or 0]
			if view then
				view:set(rel.appearance)
			end
		end
		return
	end
	self.companionSig = sig
	for _, child in self.companionList:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	self.companionViews = {}
	for i, rel in friends do
		local chip = new("TextButton", {
			Name = "Companion",
			AutoButtonColor = false,
			BackgroundColor3 = C.panelLo,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 0, 0, 34),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = "",
			LayoutOrder = i,
			Parent = self.companionList,
		}, {
			Kit.corner(3),
			Kit.stroke(if rel.online then C.strange else C.stroke, 1, 0.4),
			Kit.padding(0, 10, 0, 2),
			Kit.list(6, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center),
		})
		local view = AvatarView.new(self.ctx, { size = UDim2.fromOffset(30, 30), framing = "portrait", order = 1 })
		view.frame.Parent = chip
		view:set(rel.appearance)
		self.companionViews[rel.userId or 0] = view
		local first = string.match(rel.name, "^(%S+)") or rel.name
		new("TextLabel", {
			BackgroundTransparency = 1,
			Text = string.upper(Format.escape(first)) .. " " .. (if rel.online then Format.color(Format.number(rel.age), C.sub) else Format.color("AWAY", C.faint)),
			RichText = true,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 0, 16),
			FontFace = F.displayMed,
			TextSize = 13,
			TextColor3 = if rel.online then C.text else C.faint,
			LayoutOrder = 2,
			Parent = chip,
		})
		local function pressed()
			self.ctx.actions.openLife("Friends")
		end
		chip.Activated:Connect(pressed)
		Kit.reach(chip, 34, pressed)
	end
end

-- ── the report ──────────────────────────────────────────────────────────────

function Hud:clearLog()
	for _, item in self.items do
		item:Destroy()
	end
	self.items = {}
	self.card = nil
	self.yearCards = {}
end

function Hud:nextOrder()
	self.order += 1
	return self.order
end

-- a new line of the report arrives: it fades in as it slides the last few pixels into place, a
-- beat after the line before it (UI/Motion)
local function fadeIn(inst: Instance, delay: number?)
	Motion.slideIn(inst, delay, 18)
end

-- an entry with a colored rule down its left edge: the frame's own background,
-- cut to a sliver by a hard-edged gradient, so it always spans the entry's height
local RULE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.005, 0),
	NumberSequenceKeypoint.new(0.006, 1),
	NumberSequenceKeypoint.new(1, 1),
})
local function ruled(color: Color3)
	return new("Frame", {
		BackgroundColor3 = color,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, {
		new("UIGradient", { Transparency = RULE }),
		Kit.padding(1, 0, 1, 12),
		Kit.list(3),
	})
end

function Hud:entryView(entry)
	local info = self.info
	local kind = entry.kind
	if kind == "year" then
		-- (each year in its own light: a childhood, a career and an old age, as you scroll)
		local light = if Theme.isHunter() then Theme.lifeLight(tonumber(string.match(tostring(entry.text), "%d+")), tonumber(entry.year), self.lifePlace) else C.accentHi
		local frame = new("Frame", {
			BackgroundColor3 = if Theme.isHunter() then C.panelHi:Lerp(light, 0.16) else C.panelHi,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 24),
		}, { Kit.padding(0, 10, 0, 10) })
		new("Frame", { BackgroundColor3 = if Theme.isHunter() then light else C.crimson, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0), Position = UDim2.new(0, -10, 0, 0), Parent = frame })
		if Theme.isHunter() then
			Kit.corner(5).Parent = frame
		end
		Kit.caps({ Text = entry.text, Size = UDim2.fromScale(0.5, 1), FontFace = F.display, TextSize = 14, TextColor3 = if Theme.isHunter() then light:Lerp(C.text, 0.4) else C.accentHi, Parent = frame })
		if entry.year then
			Kit.caps({
				Text = "Year " .. entry.year,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 0),
				Size = UDim2.fromScale(0.5, 1),
				TextSize = 12,
				TextColor3 = C.faint,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = frame,
			})
		end
		return frame
	end

	if kind == "friend" then
		-- news from a linked friend's life
		local frame = ruled(C.strange)
		Kit.text({
			Text = Format.color(string.upper(Format.escape(entry.name or "A friend")), C.strange) .. " · " .. Format.escape(entry.text or ""),
			FontFace = F.uiMedium,
			TextSize = 13,
			TextColor3 = C.sub,
			LayoutOrder = 1,
			Parent = frame,
		})
		return frame
	end

	-- a hard year begins: a red band across the report, the crisis named and what it means
	if kind == "crisis" then
		local color = if entry.color then Theme.rgb(entry.color) else C.crimsonHi
		local frame = new("Frame", { Name = "Crisis", BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.72), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, { Kit.corner(3), Kit.padding(9, 12, 10, 14), Kit.list(3) })
		Kit.stroke(color, 1, 0.1).Parent = frame
		Kit.edge(frame, color, 4)
		Kit.caps({ Text = "A hard year", FontFace = F.display, TextSize = 12, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3), LayoutOrder = 1, Parent = frame })
		Kit.text({ Text = string.upper(Format.escape(entry.title or "")), FontFace = F.display, TextSize = 17, TextColor3 = C.text, LayoutOrder = 2, Parent = frame })
		if entry.text and entry.text ~= "" then
			Kit.text({ Text = Format.escape(entry.text), FontFace = F.serif, TextSize = 13.5, TextColor3 = C.sub, LayoutOrder = 3, Parent = frame })
		end
		Kit.text({ Text = "All year: every fight is harder, and bad luck comes more often. Get through it and it's yours to tell.", FontFace = F.uiMedium, TextSize = 12, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.2), LayoutOrder = 4, Parent = frame })
		return frame
	end

	-- a Canto or an Intervallo begins: a title line across the report
	if kind == "chapter" or kind == "intervallo" then
		local gold = kind == "intervallo"
		local color = if gold then Theme.tint.gold else C.crimsonHi
		local frame = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, { Kit.list(2), Kit.padding(6, 0, 4, 0) })
		Kit.caps({ Text = string.upper(entry.word or "") .. " " .. tostring(entry.num or ""), FontFace = F.display, TextSize = 12, TextColor3 = color, LayoutOrder = 1, Parent = frame })
		Kit.text({ Text = if gold then Format.escape(entry.title or "") else string.upper(Format.escape(entry.title or "")), FontFace = if gold then F.serifItalic else F.display, TextSize = 17, TextColor3 = C.text, LayoutOrder = 2, Parent = frame })
		new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 3, Parent = frame })
		if entry.text and entry.text ~= "" then
			Kit.text({ Text = Format.escape(entry.text), FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 4, Parent = frame })
		end
		return frame
	end

	-- the main story: its start, and how it ended
	if kind == "story" or kind == "storyEnd" then
		local tone = Theme.tone(entry.tone)
		local frame = ruled(tone)
		Kit.caps({ Text = if kind == "story" then "Your story" else "Your story ends", FontFace = F.display, TextSize = 12, TextColor3 = tone, LayoutOrder = 1, Parent = frame })
		Kit.text({ Text = string.upper(Format.escape(entry.title or "")), FontFace = F.display, TextSize = 17, TextColor3 = C.text, LayoutOrder = 2, Parent = frame })
		if entry.text and entry.text ~= "" then
			Kit.text({ Text = Format.escape(entry.text), FontFace = F.serif, TextSize = 13.5, TextColor3 = C.sub, LayoutOrder = 3, Parent = frame })
		end
		return frame
	end

	-- something about the City you now know (a faction, the Night...)
	if kind == "learned" then
		local frame = new("Frame", { BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, { Kit.corner(3), Kit.padding(7, 10, 8, 44), Kit.list(2) })
		Kit.stroke(C.accentLo, 1, 0.3).Parent = frame
		local icon = Emblem.make(entry.emblem or "tab.lore", 24)
		icon.Position = UDim2.fromOffset(-34, 2)
		icon.Parent = new("Folder", { Parent = frame })
		Kit.caps({ Text = "You now know of", FontFace = F.displayMed, TextSize = 12, TextColor3 = C.accentHi, LayoutOrder = 1, Parent = frame })
		Kit.text({ Text = string.upper(Format.escape(entry.title or "")), FontFace = F.display, TextSize = 14, TextColor3 = C.text, LayoutOrder = 2, Parent = frame })
		if entry.text and entry.text ~= "" then
			Kit.text({ Text = Format.escape(entry.text), FontFace = F.serif, TextSize = 12.5, TextColor3 = C.sub, LayoutOrder = 3, Parent = frame })
		end
		return frame
	end

	-- a way of fighting, and who it belongs to
	if kind == "school" then
		local color = if entry.color then Theme.rgb(entry.color) else C.accentHi
		local frame = new("Frame", { BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, { Kit.corner(3), Kit.padding(7, 10, 8, 14), Kit.list(2) })
		Kit.stroke(color, 1, 0.3).Parent = frame
		Kit.caps({ Text = "You were taught", FontFace = F.displayMed, TextSize = 12, TextColor3 = color, LayoutOrder = 1, Parent = frame })
		Kit.text({
			Text = string.upper(Format.escape(entry.title or "")) .. (if entry.style then " · " .. Format.color(string.upper(Format.escape(entry.style)), color) else ""),
			FontFace = F.display,
			TextSize = 14,
			TextColor3 = C.text,
			LayoutOrder = 2,
			Parent = frame,
		})
		if entry.text and entry.text ~= "" then
			Kit.text({ Text = Format.escape(entry.text), FontFace = F.serif, TextSize = 12.5, TextColor3 = C.sub, LayoutOrder = 3, Parent = frame })
		end
		if entry.org then
			Kit.text({ Text = "It belongs to " .. Format.escape(entry.org) .. ". The rest of it is taught inside.", FontFace = F.ui, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 4, Parent = frame })
		end
		return frame
	end

	-- who you've become (the look back at 18)
	if kind == "recap" then
		local frame = ruled(C.accentHi)
		Kit.caps({ Text = string.upper(Format.escape(entry.title or "")), FontFace = F.display, TextSize = 14, TextColor3 = C.accentHi, LayoutOrder = 1, Parent = frame })
		for i, line in entry.lines or {} do
			Kit.text({ Text = "·  " .. Format.escape(line), FontFace = F.serif, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1 + i, Parent = frame })
		end
		return frame
	end

	-- somebody said something
	if kind == "dialogue" then
		local nameColor = if entry.speaker == "you" then C.good elseif entry.speaker == "foe" then C.crimsonHi else C.accentHi
		local frame = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, { Kit.padding(0, 0, 0, 10) })
		Kit.text({
			Text = Format.color(string.upper(Format.escape(entry.who or "")), nameColor) .. " <i>" .. Format.escape(entry.text or "") .. "</i>",
			FontFace = F.serif,
			TextSize = 13.5,
			TextColor3 = C.text,
			Parent = frame,
		})
		return frame
	end

	if kind == "event" then
		local frame = ruled(if entry.hazard then C.crimson elseif entry.story then C.crimsonHi else C.accent)
		if entry.story then
			Kit.caps({ Text = "Your story", FontFace = F.display, TextSize = 12, TextColor3 = C.crimsonHi, LayoutOrder = 0, Parent = frame })
		end
		Kit.text({
			Text = Format.escape(entry.title),
			FontFace = F.title,
			TextSize = 14,
			TextColor3 = if entry.hazard then C.crimsonHi else C.text,
			LayoutOrder = 1,
			Parent = frame,
		})
		if entry.text and entry.text ~= "" then
			Kit.text({ Text = Format.escape(entry.text), FontFace = F.serif, TextSize = 13.5, TextColor3 = C.sub, LayoutOrder = 2, Parent = frame })
		end
		if entry.choice then
			Kit.text({
				Text = "&gt; " .. string.upper(Format.escape(entry.choice)),
				FontFace = F.displayMed,
				TextSize = 13,
				TextColor3 = C.accent,
				LayoutOrder = 3,
				Parent = frame,
			})
		end
		return frame
	end

	local color = C.text
	local font = F.serif
	local size = 14.5
	local rule = nil
	local text = entry.text and Format.escape(entry.text) or ""
	if kind == "summary" then
		color = C.faint
		font = F.ui
		size = 12.5
	elseif kind == "world" and Theme.isHunter() then
		-- (Hunter style) the news reads like the news: a tag, then the line in plain case
		local headline = string.gsub(text, "^NEWS:%s*", "")
		local isNews = headline ~= text
		local frame = new("Frame", { Name = "News", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, { Kit.padding(0, 0, 0, if isNews then 52 else 0) })
		if isNews then
			local tag = new("TextLabel", {
				Name = "Tag",
				BackgroundColor3 = C.strange,
				BackgroundTransparency = 0.8,
				Position = UDim2.fromOffset(-52, 1),
				Size = UDim2.fromOffset(44, 16),
				Text = "NEWS",
				FontFace = F.display,
				TextSize = 12,
				TextColor3 = C.strange,
			}, { Kit.round() })
			tag.Parent = new("Folder", { Parent = frame })
		end
		Kit.text({ Text = headline, FontFace = F.uiMedium, TextSize = 12.5, TextColor3 = C.strange:Lerp(C.text, 0.45), LayoutOrder = 1, Parent = frame })
		return frame
	elseif kind == "world" then
		color = C.strange
		font = F.displayMed
		size = 13
		text = string.upper(text)
		rule = C.strange
	elseif kind == "clash" then
		color = if entry.won then C.good else C.crimsonHi
		font = F.display
		size = 13
		text = string.upper(text)
		rule = color
	elseif kind == "death" then
		color = C.crimsonHi
		font = F.display
		size = 17
		text = string.upper(text)
		rule = C.crimson
	elseif kind == "system" then
		font = F.displayMed
		size = 13.5
		color = if entry.tone == "good" then C.good elseif entry.tone == "bad" then C.crimsonHi elseif entry.tone == "strange" then C.strange else C.accentHi
		if Theme.isHunter() then
			-- (wide caps shout: the Hunter style says these in plain case, a little bolder)
			font = F.uiBold
			size = 12.5
		else
			text = string.upper(text)
		end
	elseif kind == "rep" then
		-- a faction's regard for you just moved
		color = if (entry.delta or 0) >= 0 then C.good else C.crimsonHi
		font = F.displayMed
		size = 13
		text = string.upper(text)
		rule = color
	end

	local frame = if rule
		then ruled(rule)
		else new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, { Kit.list(3) })
	if text ~= "" then
		Kit.text({ Text = text, FontFace = font, TextSize = size, TextColor3 = color, LayoutOrder = 1, Parent = frame })
	end
	if entry.deltas then
		Kit.text({ Text = Format.deltas(entry.deltas, info), FontFace = F.displayMed, TextSize = 12.5, LayoutOrder = 2, Parent = frame })
	end
	return frame
end

-- animate: false (the log as it was), true, or the delay (seconds) before it arrives: the year's
-- report comes in a line at a time (Hud:appendEntries)
function Hud:addEntry(entry, animate: any)
	-- THE FEED (UI/Feed): a scene, something you did, or a year turning is a card; what followed
	-- from it lands on that card as chips and notes
	local kind = entry.kind
	if kind == "cutscene" then
		return -- played full-screen (UI/Cutscene), not listed
	end
	local delay = if type(animate) == "number" then animate else 0
	if Feed.ATTACH[kind] and self.card and self.card.frame.Parent then
		if not animate then
			self.card:add(entry)
			return
		end
		-- what it added to the card fades in in its turn (chips and notes don't slide: they sit
		-- in rows that would jiggle)
		local seen = {}
		for _, d in self.card.frame:GetDescendants() do
			seen[d] = true
		end
		self.card:add(entry)
		for _, d in self.card.frame:GetDescendants() do
			if not seen[d] and d:IsA("GuiObject") and d.Parent and (seen[d.Parent] or d.Parent == self.card.frame) then
				Motion.slideIn(d, delay, 0)
			end
		end
		return
	end
	local view
	self.yearCards = self.yearCards or {}
	if kind == "event" then
		local thread = entry.thread or (if entry.story then "story" elseif entry.hazard then "danger" else "you")
		self.card = Feed.card(self.info, { title = entry.title, thread = thread, choice = entry.choice, hazard = entry.hazard })
		view = self.card.frame
		table.insert(self.yearCards, self.card)
	elseif kind == "year" then
		-- a new year: last year's cards fold down to their titles and what they gave
		for _, card in self.yearCards do
			if card.frame.Parent then
				card:fold(true)
			end
		end
		self.yearCards = {}
		self.card = Feed.year(self.info, entry, Theme.lifeLight(tonumber(string.match(tostring(entry.text), "%d+")), tonumber(entry.year), self.lifePlace))
		view = self.card.frame
	else
		view = self:entryView(entry)
	end
	view.LayoutOrder = self:nextOrder()
	view.Parent = self.scroll
	table.insert(self.items, view)
	while #self.items > MAX_LOG_ITEMS do
		local oldest = table.remove(self.items, 1)
		if oldest then
			oldest:Destroy()
		end
	end
	if animate then
		fadeIn(view, delay)
	end
end

function Hud:scrollToEnd(smooth: boolean?)
	task.defer(function()
		RunService.Heartbeat:Wait()
		local maxY = math.max(0, self.scroll.AbsoluteCanvasSize.Y - self.scroll.AbsoluteWindowSize.Y)
		if smooth then
			Kit.tween(self.scroll, 0.3, { CanvasPosition = Vector2.new(0, maxY) })
		else
			self.scroll.CanvasPosition = Vector2.new(0, maxY)
		end
	end)
end

function Hud:resetLog(entries)
	self:clearLog()
	for _, e in entries do
		self:addEntry(e, false)
	end
	self:scrollToEnd(false)
end

function Hud:appendEntries(entries)
	-- a line at a time: each a beat after the last (the whole report in under a second)
	local step = if Motion.level == "reduced" then 0 else 0.07
	for i, e in entries do
		self:addEntry(e, math.min(i - 1, 12) * step)
	end
	self:scrollToEnd(true)
end

-- ── the year turning ─────────────────────────────────────────────────────────
-- (the odometers rolled in setLife) a light sweeps the life column, the new age lands with a pop
-- and a sound, and a birthday that matters is celebrated
function Hud:yearPassed(previous: any, life: any)
	local warm = C.accentHi
	if self.logPanel then
		Motion.sweep(self.logPanel, warm)
	end
	if self.full and self.stage then
		Motion.sweep(self.stage, warm, 0.6)
	elseif self.header and self.header.Visible then
		Motion.sweep(self.header, warm, 0.6)
	end
	task.delay(Motion.time(0.3, true), function()
		local dial = if self.full and self.stageDial then self.stageDial else self.subDials.age.frame
		Motion.pop(dial, 1.22)
		Motion.sound("yearLand")
		Motion.haptic("land")
	end)
	-- (a run of years celebrates the birthdays it passes, each in its turn)
	-- (what was put away for today: its own small card, and then nothing else says the birthday)
	local opened = life.birthday and life.birthday.opened
	if opened then
		local gains = {}
		for _, g in opened.gains or {} do
			local def = self.info.stats.defs[g.k]
			table.insert(gains, { text = if g.k == "money" then "+" .. Format.moneyShort(g.n) elseif g.k == "loot" then "A new weapon" else string.format("+%d %s", g.n, if def then def.name else Theme.word(g.k, g.k)), color = if def and def.color then Theme.rgb(def.color) else C.money })
		end
		self:playMoment({
			kind = "gift", hold = 7, kicker = "You put this away", title = opened.title, sub = opened.text, color = C.money or warm, sound = "unlock", gains = gains,
			badge = function(px)
				return Emblem.make("act.gift", px, C.money or warm, C.text)
			end,
		})
	end
	for a = (previous.age or 0) + 1, life.age or 0 do
		local title, sub = milestone(a)
		if opened and a == life.age then
			title = nil
		end
		if title then
			self:celebrate(title, sub, C.money or warm, "unlock")
		end
	end
end

function Hud.rankNews(rank: number): any
	local out: any = nil
	pcall(function()
		local shared = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")
		out = (require(shared:WaitForChild("Hunter"):WaitForChild("RankNews")) :: any).of(rank)
	end)
	return out
end
Hud.RANK_LINES = {
	"Your license is real. The first Gates are open.", "Steady work. Guilds start to look.", "Guilds know your name now.",
	"You lead. Others follow you in.", "One of a few hundred in the country.", "The whole country knows your name tonight.",
}
-- a big moment on the one stage (UI/Moments, through the app); where there is none, the banner
function Hud:playMoment(o: any)
	self.celebrated = self.celebrated or {}
	table.insert(self.celebrated, o.title)
	if self.ctx.moment then
		local ok, err = pcall(self.ctx.moment, o)
		if ok then
			return
		end
		warn("[BitLeveling] a moment failed: " .. tostring(err))
	end
	if self.ctx.celebrate then
		pcall(self.ctx.celebrate, o.kicker or o.title, o.title, o.color, { sound = o.sound })
	end
end

-- a banner over the screen (UI/Celebrate, through the app); sound: the cue it plays
function Hud:celebrate(title: string, sub: string?, color: Color3?, sound: string?)
	local ctx = self.ctx
	self.celebrated = self.celebrated or {}
	table.insert(self.celebrated, title)
	if ctx.celebrate then
		pcall(ctx.celebrate, title, sub, color, { sound = sound })
	end
end

-- ── the phone's tabs: a dot (or a count) on one with something new (UI/SidePanel says what) ──
-- the bottom tab whose page is open (nil: none is) wears the accent
function Hud:litTab(id: string?)
	for tid, b in self.navButtons or {} do
		local word = b:FindFirstChild("Word")
		if word and word:IsA("TextLabel") then
			word.TextColor3 = if tid == id then C.text else C.sub
		end
		local line = b:FindFirstChild("Lit")
		if not line then
			-- (the colour of the tab's own icon: Theme.part)
			local icon = b:FindFirstChild("Icon")
			line = new("Frame", { Name = "Lit", BackgroundColor3 = Theme.part(icon and icon:GetAttribute("EmblemId")) or C.accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1, -24, 0, 2), ZIndex = 3, Parent = b })
		end
		line.Visible = tid == id
	end
end

function Hud:setNavBadge(id: string, count: number?)
	local b = self.navButtons and self.navButtons[id]
	if not b then
		return
	end
	local badge = b:FindFirstChild("NewBadge")
	local n = count or 0
	if n <= 0 then
		if badge then
			badge.Visible = false
		end
		return
	end
	if not badge then
		badge = new("TextLabel", {
			Name = "NewBadge",
			AnchorPoint = if Theme.flags.graphite then Vector2.new(0, 0) else Vector2.new(1, 0),
			Position = if Theme.flags.graphite then UDim2.new(0.5, 8, 0, 3) else UDim2.new(1, 4, 0, -5),
			Size = UDim2.fromOffset(16, 16),
			BackgroundColor3 = if Theme.flags.graphite then C.accent else C.crimson,
			Text = "",
			FontFace = F.display,
			TextSize = 12,
			TextColor3 = if Theme.flags.graphite then C.onAccent else C.text,
			ZIndex = (b.ZIndex or 1) + 3,
			Parent = b,
		}, { Kit.round() })
	end
	local was = if badge.Visible then badge.Text else nil
	badge.Text = if n > 1 then tostring(math.min(n, 99)) else ""
	badge.Size = if n > 1 then UDim2.fromOffset(18, 18) else UDim2.fromOffset(12, 12)
	if not badge.Visible or was ~= badge.Text then
		badge.Visible = true
		Motion.pulse(badge, 3)
	end
end

return Hud
