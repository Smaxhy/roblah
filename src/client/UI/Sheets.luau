--[[
	Bottom sheets: Activities, Ward picker, Ward details, and the Life menu
	(Career / People / Friends / City / Ledger tabs).
]]

local Theme = require(script.Parent.Theme)
local Layers = require(script.Parent:WaitForChild("Layers")) :: any -- (one window at a time)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Keys = require(script.Parent.Keys)
local Format = require(script.Parent.Format)
local EventCard = require(script.Parent.EventCard)
local DoTab = require(script.Parent.DoTab)
local Emblem = require(script.Parent.Emblem)
local AvatarView = require(script.Parent.AvatarView)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local Sheets = {}

local function screenGuiOf(inst: Instance): ScreenGui?
	local p = inst.Parent
	while p and not p:IsA("ScreenGui") do
		p = p.Parent
	end
	return p :: any
end

-- Open sheets, newest last (a gamepad's B button closes the top one).
Sheets.stack = {}
-- Set by the app on a console: moves the gamepad selection into a newly opened sheet.
Sheets.focus = nil :: ((Instance) -> ())?

-- a job's own sign on its card
local JOB_SIGN: { [string]: string } = {
	collection_crew = "act.stall", freelance_hunter = "misc.fight", guild_hunter = "act.flag", elite_guild = "act.medal", assoc_surveillance = "act.shield",
	assoc_staff = "tab.ranks", police = "act.key", paramedic = "act.heal", office = "act.pen", construction = "tab.work", reporter = "act.camera",
	researcher = "act.stetho", shop = "act.shop",
}

-- one line under a page's name: what it is for
local ABOUT: { [string]: string } = {
	Job = "Work pays you once a year.", Gear = "What you wear and carry.", Quests = "What people have asked you to do.",
	Friends = "Players who share your life.", Records = "What all your lives have done.", Team = "Go into Gates with other players.",
	["Do this year"] = "Each one costs an action.", Goals = "What to aim for, and what it gives.", Rankings = "The best lives and Hunters.",
	Shop = "Weapons, armor and more.", Jeweller = "Rings, necklaces and earrings.", Jeweler = "Rings, necklaces and earrings.", ["Your family"] = "The people at home, and what home does for you.", Duels = "Fight another player.",
	Ambitions = "What you want from this life.", ["Your life"] = "Who you are, and what you have done.", ["How to play"] = "Six pictures.", Guide = "What everything does.", Guidebook = "What everything does.",
}

-- Generic sheet. Returns { content = ScrollingFrame, close = fn, header = Frame, panel = Frame }
-- opts.tall: nearly the full height. opts.wide: wider than the column where the screen allows.
function Sheets.open(layer: Instance, title: string, onClosed, opts: { tall: boolean?, wide: boolean?, center: boolean?, maxWidth: number?, tabs: boolean? }?)
	local scrim = Kit.scrim(layer, 1)
	Kit.tween(scrim, Theme.motion.panel, { BackgroundTransparency = Kit.back(not (opts and (opts.wide or opts.center or opts.tall))) })
	local tapOut = new("TextButton", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		Parent = scrim,
	})

	-- (docs/GUI.md) a page or a card in the middle of the screen, like every other; on a phone it
	-- comes up from the bottom edge and takes the width
	local page = opts ~= nil and (opts.wide or opts.center or opts.tall) == true
	local gui = screenGuiOf(layer)
	local panel = new("Frame", {
		Name = "Sheet",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 2, 0),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = layer,
	}, {
		Kit.corner(12),
		Kit.depth(nil :: any),
	})
	Kit.pane(panel)
	local low = false
	local rest = UDim2.fromScale(0.5, 1)
	local frame = if page then Kit.FRAME.page else Kit.FRAME.card
	if opts and opts.maxWidth then
		frame = Vector2.new(math.min(frame.X, opts.maxWidth), frame.Y) -- (a page of short lines: they don't run apart)
	end
	local inner: number? = nil -- (hug: what the page holds, in its own pixels)
	local full = 600 -- (how tall it could be, in its own pixels)
	local function fit(soft: boolean?)
		local function size(to: UDim2)
			if soft then
				Kit.tween(panel, 0.16, { Size = to })
			else
				panel.Size = to
			end
		end
		local all = if gui then gui.AbsoluteSize else (layer :: any).AbsoluteSize
		if all.X <= 0 then
			return
		end
		local most = frame
		-- (the same size and the same middle as Kit.window: its layer is scaled and starts under
		-- Roblox's own bar, so both are taken out here)
		local scaler = layer:FindFirstChildOfClass("UIScale") :: any
		local k = if scaler and scaler.Scale > 0.1 then scaler.Scale else 1
		local bar = 0
		pcall(function()
			bar = if gui and not (gui :: any).IgnoreGuiInset then game:GetService("GuiService"):GetGuiInset().Y else 0
		end)
		low = all.X < 700
		if low then
			local share = if page then 0.89 else 0.75
			full = all.Y * share / k
			size(if inner and inner * k < all.Y * share then UDim2.new(1, 0, 0, math.max(all.Y * 0.4 / k, inner)) else UDim2.new(1, 0, share, 0))
			rest = UDim2.fromScale(0.5, 1)
		else
			local w, h = math.min(most.X, all.X * 0.94) / k, math.min(most.Y, (all.Y + bar) * 0.88) / k
			full = h
			if inner then
				h = math.min(h, math.max(all.Y * 0.4 / k, inner))
			end
			size(UDim2.fromOffset(math.floor(w), math.floor(h)))
			rest = UDim2.new(0.5, 0, 0.5, math.floor(h / 2 - bar / 2 / k))
		end
	end
	-- (a family's page is named after the family)
	local topic = if string.match(title, "^The .+ family$") then "Your family" else title
	-- (its own place in the head: Kit.PLACE, by the word over it; what it is for under that word)
	local about = Theme.isHunter() and ABOUT[topic]
	-- (opts.tabs: the page's parts stand in the head, under its line, as in every other window)
	local tabbed = opts ~= nil and opts.tabs == true and Theme.isHunter()
	local HEAD = if Theme.isHunter() and Kit.PLACE[topic] then (if tabbed then 120 elseif about then 78 else 62) else 58
	local hero: any = nil
	local function setPlace(name: string)
		if hero then
			hero:Destroy()
		end
		hero = Kit.headScene(panel, name, HEAD, 1)
	end
	fit()
	if gui then
		local conn
		conn = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if panel.Parent then
				fit()
				panel.Position = rest
			else
				conn:Disconnect()
			end
		end)
	end
	Kit.brackets(panel, C.accent, 12, 2, -1)
	-- grab handle
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(40, 4),
		BackgroundColor3 = C.stroke,
		BorderSizePixel = 0,
		Visible = low,
		ZIndex = 2,
		Parent = panel,
	}, { Kit.round() })

	-- the head: your class's colour, softly (Kit.wash), and a rule under it
	if HEAD > 58 then
		setPlace(topic)
	else
		Kit.wash(panel, { zIndex = 2 })
	end
	new("Frame", {
		Name = "HeadRule",
		BackgroundColor3 = C.strokeHi,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		Visible = HEAD <= 58,
		Position = UDim2.fromOffset(0, HEAD - 1),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 2,
		Parent = panel,
	}, { new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0.6) }) }) })
	local header = new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 6),
		Size = UDim2.new(1, 0, 0, 52),
		ZIndex = 2,
		Parent = panel,
	}, { Kit.padding(0, 16, 0, 18) })
	-- a tick of brass before the title
	new("Frame", {
		BackgroundColor3 = C.accentHi,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(4, 22),
		Visible = not Theme.flags.graphite,
		ZIndex = 2,
		Parent = header,
	})
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(if Theme.flags.graphite then 0 else 14, 0),
		Size = UDim2.new(1, -64, 1, 0),
		Text = if Theme.flags.graphite then title else string.upper(title),
		FontFace = F.display,
		TextSize = 22,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
		Parent = header,
	})

	local aboutLine = nil
	if about then
		aboutLine = new("TextLabel", {
			Name = "About",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(18, 48),
			Size = UDim2.new(1, -40, 0, 18),
			Text = about,
			FontFace = F.uiMedium,
			TextSize = 13,
			TextColor3 = C.sub,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2,
			Parent = panel,
		})
	end

	local closed = false
	local held: any = nil -- (UI/Layers)
	local function close()
		if closed then
			return
		end
		closed = true
		if held then
			held.drop()
		end
		local at = table.find(Sheets.stack, close)
		if at then
			table.remove(Sheets.stack, at)
		end
		if not panel.Parent or not scrim.Parent then
			-- (one of the two is gone: the other goes too. A page whose dark went first stayed for good)
			pcall(scrim.Destroy, scrim)
			pcall(panel.Destroy, panel)
			if onClosed then
				onClosed() -- (its screen was cleared away under it)
			end
			return
		end
		Kit.tween(scrim, Theme.motion.close, { BackgroundTransparency = 1 })
		-- (UI/Motion) out the way it came: a phone's drops away, a computer's goes at once
		Motion.exit(panel, if low then 0.96 else 0.98)
		if low then
			Kit.tween(panel, 0.2, { Position = UDim2.new(0.5, 0, 2, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		task.delay(if low then 0.22 else Theme.motion.close, function()
			pcall(function()
				scrim:Destroy()
				panel:Destroy()
			end)
			if onClosed then
				onClosed()
			end
		end)
	end

	local closeButton = Kit.closeButton(header, close, 2)
	closeButton.AnchorPoint = Vector2.new(1, 0.5)
	closeButton.Position = UDim2.new(1, 6, 0.5, 0)
	-- (a computer) Backspace closes it too (client/App): the key cap says so, beside the X.
	-- Not Esc: Roblox opens its own menu on Esc, so that key stays the menu's
	if Keys.shown() then
		Keys.cap("BKSP", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0.5, 0), ZIndex = 2, Parent = header })
		local title = header:FindFirstChildOfClass("TextLabel")
		if title then
			title.Size = UDim2.new(1, -118, 1, 0)
		end
	end
	Kit.tapOut(tapOut, close)
	held = Layers.open(panel, { scrim = scrim, close = close, name = title })

	local content = new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, HEAD + 2),
		Size = UDim2.new(1, 0, 1, -HEAD - 2),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = C.strokeHi,
		ZIndex = 2,
		Parent = panel,
	}, {
		Kit.padding(8, 16, 24, 16),
		Kit.list(10),
	})
	Kit.foot(content)

	if low then
		Kit.tween(panel, 0.26, { Position = rest }, Enum.EasingStyle.Quint)
	else
		panel.Position = rest
	end
	Motion.enter(panel, if low then 0.96 else 0.98)
	table.insert(Sheets.stack, close)
	local guard = Kit.guard(content, { frame = panel, close = function()
		close()
	end })
	-- with a gamepad, put the selection inside the new sheet
	if Sheets.focus then
		task.delay(0.35, function()
			if not closed then
				Sheets.focus(panel)
			end
		end)
	end
	-- A PAGE IS AS TALL AS WHAT IT HOLDS (the owner: "dont have empty uis"), up to the frame above
	local list = content:FindFirstChildOfClass("UIListLayout")
	panel:SetAttribute("Hug", 0.4)
	content:SetAttribute("HugBody", true)
	content:SetAttribute("Full", full - HEAD - 2)
	local function measure()
		if closed then
			return
		end
		-- (the panel's own scale too: it comes in a hair smaller, and its measure with it. Without this
		-- a page moved up and down by a few pixels as it opened)
		local h = 0
		pcall(function()
			h = (list :: any).AbsoluteContentSize.Y / Kit.zoomOf(panel)
		end)
		if h <= 4 then
			return
		end
		h += HEAD + 2 + 32 -- (the head, and the page's own edges)
		local own = panel:FindFirstChildOfClass("UIScale") :: any
		if inner == nil or math.abs(h - inner) > (if own and math.abs(own.Scale - 1) > 0.002 then 10 else 1) then
			local first = inner == nil
			inner = h
			fit(not first)
			content:SetAttribute("Full", full - HEAD - 2)
			if not low then
				if first then
					panel.Position = rest
				else
					Kit.tween(panel, 0.16, { Position = rest })
				end
			end
		end
	end
	Kit.onChange(list :: any, "AbsoluteContentSize", measure)
	local tabRow = nil
	if tabbed then
		tabRow = new("Frame", { Name = "TabRow", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, HEAD - 45), Size = UDim2.new(1, -16, 0, 44), ZIndex = 3, Parent = panel })
	end
	return { content = content, close = close, header = header, panel = panel, guard = guard, tabRow = tabRow, isClosed = function()
		return closed
	end, place = function(name: string)
		-- (a page with tabs: each has its own place and its own line)
		if HEAD > 58 and Theme.isHunter() and Kit.PLACE[name] and not closed then
			setPlace(name)
			if aboutLine then
				aboutLine.Text = ABOUT[name] or ""
			end
		end
	end, hug = function(narrow: boolean?)
		-- (narrow: a card's width)
		if closed then
			return
		end
		frame = if narrow then Kit.FRAME.card elseif page then Kit.FRAME.page else Kit.FRAME.card
		fit()
		measure()
	end }
end

local function clear(frame: Instance)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end
Sheets.clear = clear

-- A tappable row with a title, a description and a meta line.
local function row(parent, order: number, opts)
	local enabled = opts.enabled ~= false
	local base = if opts.highlight then C.panelHi:Lerp(C.accent, 0.12) else C.panelHi
	local btn = new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = base,
		BackgroundTransparency = if enabled then 0 else 0.4,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = "",
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, {
		Kit.corner(8),
	})
	-- (its sign at the left, its words, and the arrow at the right that says it can be pressed:
	-- the arrow and the sign stand beside the words, so they are not in the words' list)
	local press = enabled and opts.onClick ~= nil
	local left = 14
	if opts.icon then
		local sign = if enabled then Emblem.life(opts.icon, 20) else Emblem.make(opts.icon, 20, C.faint)
		sign.Position = UDim2.fromOffset(14, 13)
		sign.Parent = btn
		Kit.raise(sign, 3)
		left = 46
	end
	local words = new("Frame", {
		Name = "Words",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 2,
		Parent = btn,
	}, {
		Kit.padding(12, if press then 38 else 14, 12, left),
		Kit.list(4),
	})
	if press then
		local more = Kit.chevron(btn, 14, C.sub, "right", 3)
		more.AnchorPoint = Vector2.new(1, 0.5)
		more.Position = UDim2.new(1, -12, 0.5, 0)
	end
	-- (a row stands on its own tone; an edge only for the one that matters or the way out)
	local rowStroke = Kit.stroke(if opts.highlight then C.accent else C.strokeHi, 1, if opts.highlight then 0.35 else 1)
	rowStroke.Parent = btn
	if enabled and opts.onClick then
		-- it can be pressed: it answers the pointer
		btn.MouseEnter:Connect(function()
			btn.BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.06)
			rowStroke.Transparency = if opts.highlight then 0.2 else 0.6
		end)
		btn.MouseLeave:Connect(function()
			btn.BackgroundColor3 = base
			rowStroke.Transparency = if opts.highlight then 0.35 else 1
		end)
	end
	local dim = if enabled then 0 else 0.45
	Kit.text({
		Text = opts.title,
		FontFace = F.displayMed,
		TextSize = 17,
		TextColor3 = C.text,
		TextTransparency = dim,
		LayoutOrder = 1,
		ZIndex = 2,
		Parent = words,
	})
	if opts.desc and opts.desc ~= "" then
		Kit.text({
			Text = opts.desc,
			FontFace = F.serif,
			TextSize = 13,
			LineHeight = 1.15,
			TextColor3 = C.sub,
			TextTransparency = dim,
			LayoutOrder = 2,
			ZIndex = 2,
			Parent = words,
		})
	end
	if opts.meta and opts.meta ~= "" then
		Kit.text({
			Text = opts.meta,
			FontFace = F.uiMedium,
			TextSize = 12,
			TextColor3 = opts.metaColor or C.accent,
			TextTransparency = dim * 0.6,
			LayoutOrder = 3,
			ZIndex = 2,
			Parent = words,
		})
	end
	if opts.extra then
		opts.extra(words)
	end
	-- (UI/Motion) a row you can press lifts a touch, gives under a press with a ripple, and runs
	-- once per press (no double submit)
	if enabled and opts.onClick then
		Motion.attach(btn, { press = 0.98 })
	end
	btn.Activated:Connect(function()
		if enabled and opts.onClick then
			Motion.run(btn, opts.onClick)
		end
	end)
	return btn
end
Sheets.row = row

-- (a list's heading: the one quiet label every screen has, Kit.section's words without its frame,
-- so a caller can still change its text)
local function sectionTitle(parent, text: string, order: number)
	local t = Kit.text({
		Name = "Section",
		Text = string.upper(text),
		FontFace = F.display,
		TextSize = 12,
		TextColor3 = C.sub,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	})
	Kit.padding(10, 0, 0, 2).Parent = t
	return t
end
Sheets.sectionTitle = sectionTitle

-- A person with their portrait on the left: People, Friends.
-- opts: { appearance, title (rich text), lines = { rich text... }, accent, dim, onClick, extra(textColumn) }
local function personCard(ctx, parent, order: number, opts)
	local card = new("TextButton", {
		Name = "Person",
		AutoButtonColor = false,
		BackgroundColor3 = C.panelLo,
		BackgroundTransparency = if opts.dim then 0.5 else 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = "",
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, { Kit.corner(3), Kit.padding(8, 12, 8, 8) })
	Kit.stroke(opts.accent or C.stroke, 1, if opts.accent then 0.35 else 0.45).Parent = card
	local view = AvatarView.new(ctx, { size = UDim2.fromOffset(50, 54), framing = "portrait", zIndex = 2, chart = true })
	view.frame.Parent = card
	view:set(opts.appearance)
	local column = new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 62, 0, 0),
		Size = UDim2.new(1, -62, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 2,
		Parent = card,
	}, { Kit.list(3) })
	Kit.text({
		Text = opts.title,
		FontFace = F.displayMed,
		TextSize = 17,
		TextColor3 = if opts.dim then C.faint else C.text,
		LayoutOrder = 1,
		ZIndex = 2,
		Parent = column,
	})
	for i, line in opts.lines or {} do
		Kit.text({ Text = line, FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 1 + i, ZIndex = 2, Parent = column })
	end
	if opts.extra then
		opts.extra(column)
	end
	if opts.onClick then
		card.Activated:Connect(opts.onClick)
	end
	return card
end
Sheets.personCard = personCard

-- three little bars: pay, danger, rent
local function wardBars(parent, d, order: number?)
	local holder = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 14),
		LayoutOrder = order or 9,
		ZIndex = 2,
		Parent = parent,
	}, { Kit.list(10, Enum.FillDirection.Horizontal) })
	local function bar(label: string, value: number, color: Color3, idx: number)
		local cell = new("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1 / 3, -7, 1, 0),
			LayoutOrder = idx,
			ZIndex = 2,
			Parent = holder,
		})
		new("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 44, 1, 0),
			Text = label,
			FontFace = F.uiMedium,
			TextSize = 12,
			TextColor3 = C.faint,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
			Parent = cell,
		})
		local track = new("Frame", {
			BackgroundColor3 = C.panel,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 46, 0.5, 0),
			Size = UDim2.new(1, -46, 0, 5),
			ZIndex = 2,
			Parent = cell,
		}, { Kit.corner(3) })
		new("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Size = UDim2.new(math.clamp(value, 0.05, 1), 0, 1, 0),
			ZIndex = 2,
			Parent = track,
		}, { Kit.corner(3) })
	end
	bar("Pay", (d.wealth or 1) / 1.7, C.money, 1)
	bar("Danger", (d.danger or 1) / 1.8, C.bad, 2)
	bar("Rent", (d.cost or 0) / 90, C.sub, 3)
	return holder
end
Sheets.wardBars = wardBars

-- ── Ward picker / City ──────────────────────────────────────────────────────

-- opts: { title, includeRandom, currentId, excludeCurrent, onPick(id | nil) }
function Sheets.wardPicker(ctx, layer: Instance, opts)
	local city = ctx.info.city
	local sheet = Sheets.open(layer, opts.title or ("Choose a " .. city.word))
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	if opts.note then
		Kit.text({
			Text = Format.escape(opts.note),
			FontFace = F.serifItalic,
			TextSize = 13,
			TextColor3 = C.sub,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = sheet.content,
		})
	end
	if opts.includeRandom then
		row(sheet.content, nextOrder(), {
			title = "Random " .. city.word,
			desc = "Let the dice decide where you're born, like everyone else.",
			onClick = function()
				sheet.close()
				opts.onPick(nil)
			end,
		})
	end
	for _, d in city.districts do
		local isCurrent = d.id == opts.currentId
		if not (isCurrent and opts.excludeCurrent) then
			row(sheet.content, nextOrder(), {
				title = string.format("%s %d · %s", city.word, d.number, Format.escape(d.name)) .. (if isCurrent then Format.color("  ·  you live here", C.good) else ""),
				desc = Format.escape(d.desc),
				meta = (if d.corp then Format.escape(d.corp) .. " · " .. Format.escape(d.trade) else "No company · " .. Format.escape(d.trade))
					.. string.format("  ·  rent %d+/yr", math.floor(d.cost * 0.6 + 0.5)),
				metaColor = Theme.rgb(d.color or { 200, 200, 200 }),
				highlight = isCurrent,
				extra = function(btn)
					wardBars(btn, d, 4)
				end,
				onClick = if opts.onPick then function()
					sheet.close()
					opts.onPick(d.id)
				end else nil,
			})
		end
	end
	return sheet
end

-- Details about where you live right now.
function Sheets.district(ctx, layer: Instance)
	local life = ctx.state.life
	local city = ctx.info.city
	local d = nil
	for _, x in city.districts do
		if x.id == life.district.id then
			d = x
		end
	end
	local s = nil
	for _, x in city.sides do
		if x.id == life.side.id then
			s = x
		end
	end
	local sheet = Sheets.open(layer, string.format("%s %d · %s", city.word, life.district.number, life.district.name))
	local content = sheet.content
	if d then
		Kit.text({ Text = Format.escape(d.desc), FontFace = F.serif, TextSize = 14, LayoutOrder = 1, ZIndex = 2, Parent = content })
		Kit.text({
			Text = if d.corp then string.format(ctx.info.meta.heldBy or "Chartered to %s: %s.", Format.escape(d.corp), Format.escape(d.trade or "")) else (ctx.info.meta.unheld or "No company holds this Ward anymore."),
			FontFace = F.uiMedium,
			TextSize = 13,
			TextColor3 = Theme.rgb(d.color or { 200, 200, 200 }),
			LayoutOrder = 2,
			ZIndex = 2,
			Parent = content,
		})
		wardBars(content, d, 3)
	end
	if s then
		sectionTitle(content, "You live in " .. s.name, 4)
		Kit.text({ Text = Format.escape(s.desc), FontFace = F.serif, TextSize = 14, TextColor3 = C.sub, LayoutOrder = 5, ZIndex = 2, Parent = content })
	end
	sectionTitle(content, "What it costs you", 6)
	Kit.text({
		Text = string.format(
			"Rent: %s %s a year (adults)\nPay here: x%.2f of the city rate%s",
			Format.number(life.livingCost),
			ctx.info.meta.currency,
			life.wageMult,
			if d and not life.side.rich then string.format("\nBuying into %s: %s %s", (ctx.info.city.sides[1] and ctx.info.city.sides[1].name) or "the rich side", Format.number(d.charterCost), ctx.info.meta.currency) else ""
		),
		FontFace = F.ui,
		TextSize = 14,
		LayoutOrder = 7,
		ZIndex = 2,
		Parent = content,
	})
	local cityButton = Kit.button({
		text = "See every " .. city.word,
		style = "secondary",
		size = UDim2.new(1, 0, 0, 42),
		order = 8,
		zIndex = 2,
		onClick = function()
			sheet.close()
			task.delay(0.25, function()
				Sheets.wardPicker(ctx, layer, { title = if Theme.isHunter() then "Where to live" else "The City", currentId = life.district.id })
			end)
		end,
	})
	cityButton.Parent = content
	return sheet
end

-- ── Activities ──────────────────────────────────────────────────────────────

function Sheets.activities(ctx, layer: Instance)
	local sheet = Sheets.open(layer, if Theme.isHunter() then "Do this year" else "Activities")
	Sheets.activitiesContent(ctx, sheet.content, layer, sheet.close)
	return sheet
end

-- The activities list in any container (the sheet on a phone, the hub panel on a PC).
-- `leave` closes whatever holds it before an activity opens something else.
function Sheets.activitiesContent(ctx, content: Instance, layer: Instance, leave: (() -> ())?)
	local life = ctx.state.life
	if not life then
		return
	end
	local sheet = { content = content, close = leave or function() end }

	-- the year's actions, as pips: how many are left is the first thing you see
	local head = new("Frame", { Name = "ActionsLeft", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 0, ZIndex = 2, Parent = sheet.content })
	local per = life.actionsPerYear or 3
	for i = 1, per do
		local on = i <= life.actionsLeft
		new("Frame", {
			BackgroundColor3 = if on then C.accentHi else C.panelLo,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset((i - 1) * 20, 4),
			Size = UDim2.fromOffset(14, 14),
			ZIndex = 2,
			Parent = head,
		}, { Kit.corner(8), Kit.stroke(if on then C.accentHi else C.stroke, 1, if on then 0 else 0.3) })
	end
	new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(per * 20 + 6, 0),
		Size = UDim2.new(1, -(per * 20 + 6), 1, 0),
		Text = string.upper(if Theme.isHunter()
			then (if life.actionsLeft > 0 then string.format("%d action%s left", life.actionsLeft, if life.actionsLeft == 1 then "" else "s") else "No actions left")
			elseif life.actionsLeft > 0
			then string.format("%d of %d actions left", life.actionsLeft, per)
			else "No actions left: age up"),
		FontFace = F.display,
		TextSize = 13,
		TextColor3 = if life.actionsLeft > 0 then C.text else C.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
		Parent = head,
	})

	local function run(act)
		sheet.close()
		if act.shop then
			task.delay(0.25, function()
				Sheets.shop(ctx, layer)
			end)
			return
		end
		if act.market then
			task.delay(0.25, function()
				Sheets.market(ctx, layer, act.market)
			end)
			return
		end
		if act.clash and act.clash.approaches and #act.clash.approaches > 0 then
			-- a fight: which stat do you fight with?
			task.delay(0.25, function()
				DoTab.pickStance(ctx, act.name, act.clash, function(approach)
					ctx.actions.doActivity(act.id, nil, approach)
				end, act.stakes)
			end)
			return
		end
		if act.move == "district" then
			task.delay(0.25, function()
				Sheets.wardPicker(ctx, layer, {
					title = "Move to which " .. ctx.info.city.word .. "?",
					note = "You'll arrive in " .. (ctx.info.meta.arrivalName or "the Gutters") .. ". Moving costs " .. Format.money(act.cost or 0, ctx.info) .. " and an action.",
					currentId = life.district.id,
					excludeCurrent = true,
					onPick = function(id)
						if id then
							ctx.actions.doActivity(act.id, id)
						end
					end,
				})
			end)
		else
			ctx.actions.doActivity(act.id)
		end
	end

	-- the tiles: work first, then every kind of thing to do (UI/DoTab)
	local wideContent = Kit.sizeOf(content).X >= 520
	DoTab.fill(ctx, sheet.content, life, run, sheet.close, if wideContent then 3 else 2)
end


-- ── Gear ────────────────────────────────────────────────────────────────────

function Sheets.gearContent(ctx, content, refresh, layer)
	-- (BitLeveling) the character in the middle, what it wears around it: UI/GearPage
	if Theme.isHunter() and ctx.state.life.wearables then
		local okG, GearPage = pcall(function()
			return require(script.Parent.GearPage) :: any
		end)
		if okG and GearPage then
			GearPage.page(ctx, content, refresh, layer)
			return
		end
	end
	-- (v0.13) the gear page is the Arsenal now: framed tiles, sets, the stash
	local okA, Arsenal = pcall(function()
		return require(script.Parent.Arsenal) :: any
	end)
	if okA and Arsenal then
		Arsenal.gear(ctx, content, refresh, layer)
		return
	end
	clear(content)
	local life = ctx.state.life
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	-- you, wearing what you carry
	local figure = AvatarView.new(ctx, { size = UDim2.new(1, 0, 0, 220), framing = "full", chart = true, order = nextOrder(), zIndex = 2 })
	figure.frame.Parent = content
	Kit.stroke(C.stroke, 1, 0.3).Parent = figure.frame
	figure:set(life.appearance)
	Kit.text({
		Text = "What you carry changes your odds, and shows on you. One item per slot: a tool, a coat and a charm.",
		FontFace = F.serif,
		TextSize = 13,
		TextColor3 = C.sub,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
		Parent = content,
	})
	local bySlot = {}
	for _, g in life.gear or {} do
		bySlot[g.slot] = g
	end
	for _, slot in { "tool", "coat", "charm", "arm" } do
		sectionTitle(content, if slot == "arm" then "augment arm" else slot, nextOrder())
		local g = bySlot[slot]
		if g then
			local info = nil
			for _, item in life.shop or {} do
				if item.id == g.id then
					info = item
				end
			end
			row(content, nextOrder(), {
				title = Format.escape(g.name),
				desc = Format.escape(g.desc or ""),
				meta = if info then Format.escape(info.effect or "") else "",
				highlight = true,
				extra = function(btn)
					local drop = Kit.button({ text = "Drop", style = "ghost", size = UDim2.new(0, 90, 0, 30), order = 9, zIndex = 2, textSize = 13, onClick = function()
						ctx.actions.dropGear(slot, refresh)
					end })
					drop.Parent = btn
				end,
			})
		else
			Kit.text({ Text = "Empty.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.faint, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
		end
	end
	if Theme.isHunter() and ctx.actions.openWardrobe then
		-- (the clothes and gear your character wears: what you own, what's locked, the rank sets)
		local wardrobe = Kit.button({
			name = "Wardrobe",
			text = "Wardrobe",
			style = "secondary",
			size = UDim2.new(1, 0, 0, 44),
			order = nextOrder(),
			zIndex = 2,
			onClick = function()
				ctx.actions.openWardrobe("sets")
			end,
		})
		wardrobe.Parent = content
	end
	local shopButton = Kit.button({
		text = if Theme.isHunter() then "Visit a shop" else "Visit a workshop",
		style = "primary",
		size = UDim2.new(1, 0, 0, 44),
		order = nextOrder(),
		zIndex = 2,
		onClick = function()
			Sheets.shop(ctx, layer)
		end,
	})
	shopButton.Parent = content
end

function Sheets.shop(ctx, layer: Instance)
	local okA, Arsenal = pcall(function()
		return require(script.Parent.Arsenal) :: any
	end)
	if okA and Arsenal then
		return Arsenal.shop(ctx, layer)
	end
	local sheet = Sheets.open(layer, if Theme.isHunter() then "Shop" else "Workshop")
	local function fill()
		clear(sheet.content)
		local life = ctx.state.life
		local order = 0
		local function nextOrder()
			order += 1
			return order
		end
		Kit.text({
			Text = Format.color(Format.money(life.money, ctx.info), C.money) .. Format.color("  ·  buying doesn't use an action", C.faint),
			FontFace = F.displayMed,
			TextSize = 14,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = sheet.content,
		})
		local current = nil
		for _, slot in { "tool", "coat", "charm", "arm" } do
			for _, item in life.shop or {} do
				if item.slot == slot then
					if current ~= slot then
						current = slot
						sectionTitle(sheet.content, if slot == "arm" then "augment arms" else slot .. "s", nextOrder())
					end
					local meta = item.effect or ""
					if item.owned then
						meta = "Carrying  ·  " .. meta
					elseif not item.enabled and item.reason then
						meta = item.reason .. "  ·  " .. meta
					else
						meta = string.format("%s  ·  %s", Format.money(item.price, ctx.info), meta)
					end
					row(sheet.content, nextOrder(), {
						title = Format.escape(item.name),
						desc = Format.escape(item.desc),
						meta = Format.escape(meta),
						metaColor = if item.owned then C.good elseif item.enabled then C.accent else C.faint,
						enabled = item.enabled and not item.owned,
						highlight = item.owned,
						onClick = function()
							ctx.actions.buyGear(item.id, fill)
						end,
					})
				end
			end
		end
	end
	fill()
	return sheet
end

-- ── Markets (v0.12): stock and prices that change with the City ────────────

function Sheets.market(ctx, layer: Instance, marketId: string)
	local function find()
		for _, m in (ctx.state.life and ctx.state.life.markets) or {} do
			if m.id == marketId then
				return m
			end
		end
		return nil
	end
	local first = find()
	local sheet = Sheets.open(layer, if first then first.name else "Market")
	local function fill()
		clear(sheet.content)
		local life = ctx.state.life
		local m = find()
		local order = 0
		local function nextOrder()
			order += 1
			return order
		end
		if not m then
			Kit.text({ Text = "It's shut to you right now.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = sheet.content })
			return
		end
		Kit.text({
			Text = Format.color(Format.money(life.money, ctx.info), C.money) .. Format.color("  ·  buying doesn't use an action", C.faint),
			FontFace = F.displayMed,
			TextSize = 14,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = sheet.content,
		})
		Kit.text({
			Text = (if m.keeper then Format.color(string.upper(Format.escape(m.keeper)), C.faint) .. "\n" else "") .. Format.escape(m.desc or ""),
			FontFace = F.serif,
			TextSize = 13,
			TextColor3 = C.sub,
			LayoutOrder = nextOrder(),
			ZIndex = 2,
			Parent = sheet.content,
		})
		if m.markup then
			local up = m.markup.mult > 1
			Kit.text({
				Text = string.format("%s %d%%  ·  %s", if up then "PRICES UP" else "PRICES DOWN", math.floor(math.abs(m.markup.mult - 1) * 100 + 0.5), Format.escape(m.markup.why or "")),
				FontFace = F.displayMed,
				TextSize = 12,
				TextColor3 = if up then C.crimsonHi else C.good,
				LayoutOrder = nextOrder(),
				ZIndex = 2,
				Parent = sheet.content,
			})
		end
		if #m.goods == 0 then
			Kit.empty(sheet.content, "The tables are bare this year. They fill again next year.", nextOrder(), nil, "shop")
		end
		for _, g in m.goods do
			local gives = {}
			for _, s in g.gains or {} do
				local text = Format.stakeChip(ctx.info, s)
				table.insert(gives, text)
			end
			local price = if g.price > 0 then Format.money(g.price, ctx.info) else "Free"
			local meta = if g.enabled then price else ((g.reason or "") .. "  ·  " .. price)
			if #gives > 0 then
				meta ..= "  ·  " .. table.concat(gives, " ")
			end
			row(sheet.content, nextOrder(), {
				title = Format.escape(g.name),
				desc = Format.escape(g.desc or ""),
				meta = Format.escape(meta),
				metaColor = if g.enabled then C.accent else C.faint,
				enabled = g.enabled,
				highlight = g.reason == "You live here" or g.reason == "Already yours",
				onClick = function()
					ctx.actions.buyMarket(marketId, g.id, fill)
				end,
			})
		end
		if (m.unseen or 0) > 0 then
			Kit.text({
				Text = string.format("%d more thing%s turn up here in other years, or when the " .. (if Theme.isHunter() then "world" else "City") .. " is going through something.", m.unseen, if m.unseen == 1 then "" else "s"),
				FontFace = F.serifItalic,
				TextSize = 12,
				TextColor3 = C.faint,
				LayoutOrder = nextOrder(),
				ZIndex = 2,
				Parent = sheet.content,
			})
		end
	end
	fill()
	return sheet
end

-- ── Life menu tabs ──────────────────────────────────────────────────────────

local function careerTab(ctx, content, sheet)
	local life = ctx.state.life
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	if life.career then
		local c = life.career
		sectionTitle(content, "Your work", nextOrder())
		local progress = if c.rankIndex >= c.rankCount
			then "Top rank."
			elseif c.nextAt and c.promoteStat then string.format(
				"Next rank needs %s %d and time in the job.",
				(ctx.info.stats.defs[c.promoteStat] or {}).name or c.promoteStat,
				c.nextAt
			)
			else ""
		row(content, nextOrder(), {
			title = Format.escape(c.rank .. " · " .. c.name),
			desc = string.format("Rank %d of %d  ·  %s a year  ·  %d year%s in", c.rankIndex, c.rankCount, Format.money(c.salary, ctx.info), c.years, if c.years == 1 then "" else "s"),
			meta = progress,
			highlight = true,
		})
		local quit = Kit.button({
			text = "Quit this job",
			style = "danger",
			size = UDim2.new(1, 0, 0, 40),
			order = nextOrder(),
			zIndex = 2,
			onClick = function()
				sheet.close()
				ctx.actions.leaveCareer()
			end,
		})
		quit.Parent = content
	end
	-- (the ones you can take, the best paid first; the closed ones under them, each with what it asks)
	local open, shut = {}, {}
	for _, job in life.careers do
		if not job.current then
			table.insert(if job.enabled then open else shut, job)
		end
	end
	local function byPay(a, b)
		return (a.salary or 0) > (b.salary or 0)
	end
	table.sort(open, byPay)
	if #open > 0 then
		sectionTitle(content, "Find work (costs an action)", nextOrder())
	end
	for _, job in open do
		row(content, nextOrder(), {
			title = Format.escape(job.name),
			desc = Format.escape(EventCard.shorten(job.desc or "", 200)),
			meta = string.format("Start as %s  ·  %s a year", job.firstRank, Format.money(job.salary, ctx.info)),
			metaColor = C.money,
			icon = JOB_SIGN[job.id] or "tab.work",
			onClick = function()
				sheet.close()
				ctx.actions.joinCareer(job.id)
			end,
		})
	end
	if #open == 0 then
		Kit.note(content, "No job is open to you yet. Each one says what it asks for, and what it pays a year.", nextOrder(), C.sub)
	end
	if #shut > 0 then
		-- (the easiest first: they are the ones that open next)
		table.sort(shut, function(a, b)
			return (a.salary or 0) < (b.salary or 0)
		end)
		sectionTitle(content, "Jobs for later", nextOrder())
		local list = {}
		for _, job in shut do
			table.insert(list, { id = job.id, title = job.name, line = job.reason or "Not open to you yet", value = Format.money(job.salary, ctx.info), icon = JOB_SIGN[job.id] or "tab.work" })
		end
		Kit.later(content, nextOrder(), list)
	end
end

local function peopleTab(ctx, content, sheet)
	local life = ctx.state.life
	if #life.relations == 0 then
		Kit.empty(content, "The people you meet go here.", 1, nil, "people")
		return
	end
	for i, rel in life.relations do
		local kindText = rel.kindName
		if rel.linked and rel.player then
			kindText ..= " (" .. rel.player .. (if rel.online then ", online" else ", away") .. ")"
		elseif rel.role then
			kindText ..= ": " .. rel.role
		end
		local lines = {
			Format.color(Format.escape(kindText), if rel.linked then C.strange else C.sub)
				.. (if rel.alive then "  ·  age " .. rel.age else "  ·  died at " .. rel.age),
		}
		personCard(ctx, content, (if rel.alive then 0 else 1000) + i, {
			appearance = rel.appearance,
			title = Format.escape(rel.name),
			lines = lines,
			accent = if rel.linked then C.strange else nil,
			dim = not rel.alive,
			onClick = if rel.alive then function()
				if sheet then
					sheet.close()
				end
				ctx.actions.openPerson(rel)
			end else nil,
			extra = function(column)
				-- bond meter
				local bar = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 9, ZIndex = 2, Parent = column })
				new("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(0, 56, 1, 0),
					Text = "BOND " .. rel.bond,
					FontFace = F.displayMed,
					TextSize = 12,
					TextColor3 = C.faint,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 2,
					Parent = bar,
				})
				local track = new("Frame", {
					BackgroundColor3 = C.panel,
					BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 58, 0.5, 0),
					Size = UDim2.new(1, -58, 0, 5),
					ZIndex = 2,
					Parent = bar,
				}, { Kit.corner(3) })
				new("Frame", {
					BackgroundColor3 = if rel.alive then C.good else C.faint,
					BorderSizePixel = 0,
					Size = UDim2.new(math.clamp(rel.bond / 100, 0, 1), 0, 1, 0),
					ZIndex = 2,
					Parent = track,
				}, { Kit.corner(3) })
			end,
		})
	end
end

-- One person: how they look, your bond, and what you can do together.
function Sheets.person(ctx, layer: Instance, rel)
	local sheet = Sheets.open(layer, rel.name)
	local content = sheet.content
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	local figure = AvatarView.new(ctx, { size = UDim2.new(1, 0, 0, 190), framing = "full", chart = true, order = nextOrder(), zIndex = 2 })
	figure.frame.Parent = content
	Kit.stroke(if rel.linked then C.strange else C.stroke, 1, 0.3).Parent = figure.frame
	figure:set(rel.appearance)
	Kit.text({
		Text = Format.color(string.upper(Format.escape(rel.kindName)), if rel.linked then C.strange else C.accent)
			.. Format.color(string.format("  ·  AGE %d  ·  BOND %d", rel.age, rel.bond), C.sub),
		FontFace = F.displayMed,
		TextSize = 14,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
		Parent = content,
	})
	if rel.job then
		Kit.text({ Name = "Job", Text = Format.escape(rel.first .. " " .. rel.job .. "."), FontFace = F.serif, TextSize = 14, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
	end
	if rel.role then
		Kit.text({ Name = "Role", Text = Format.escape("You met " .. rel.name .. ": " .. rel.role .. "."), FontFace = F.serif, TextSize = 14, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
	end
	-- (v0.12) a linked friend's life right now: how strong they are, what they've made of it
	local sh = rel.sheet
	if sh then
		sectionTitle(content, "How " .. (rel.name or "they") .. " is doing", nextOrder())
		local bits = {}
		for _, key in (ctx.info.stats and ctx.info.stats.order) or {} do
			local def = ctx.info.stats.defs and ctx.info.stats.defs[key]
			local v = sh.stats and sh.stats[key]
			if v then
				local shown = if key == ctx.info.stats.vital and sh.maxHealth then tostring(v) .. "/" .. tostring(sh.maxHealth) else tostring(v)
				table.insert(bits, Format.color(string.upper((def and def.short) or (def and def.name) or key), C.faint) .. " " .. shown)
			end
		end
		if #bits > 0 then
			Kit.text({ Name = "FriendStats", Text = table.concat(bits, "  ·  "), RichText = true, FontFace = F.mono, TextSize = 12, TextColor3 = C.text, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
		end
		local more = {}
		if sh.job then
			table.insert(more, sh.job)
		end
		if sh.renown then
			table.insert(more, "Renown: " .. sh.renown)
		end
		if sh.form then
			table.insert(more, sh.form)
		end
		if sh.office then
			table.insert(more, "runs the " .. sh.office .. " Office")
		end
		if sh.home then
			table.insert(more, "lives in " .. sh.home)
		end
		if #more > 0 then
			Kit.text({ Name = "FriendLife", Text = Format.escape(table.concat(more, "  ·  ")), FontFace = F.serif, TextSize = 13, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
		end
		Kit.text({ Text = if rel.online then "As of now. It updates whenever you do something." else "As of the last time you were both here.", FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.faint, LayoutOrder = nextOrder(), ZIndex = 2, Parent = content })
	end
	sectionTitle(content, "Do something together", nextOrder())
	local list = rel.interactions or {}
	if #list == 0 then
		Kit.empty(content, "What you can do with " .. Format.escape(rel.name) .. " goes here. Try again next year.", nextOrder(), nil, "visit")
	end
	for _, act in list do
		local meta = {}
		if act.cost and act.cost > 0 then
			table.insert(meta, Format.money(act.cost, ctx.info))
		end
		if act.clash then
			table.insert(meta, EventCard.oddsLine(act.clash))
		elseif act.enabled then
			table.insert(meta, "Uses an action")
		end
		if not act.enabled and act.reason then
			table.insert(meta, act.reason)
		end
		-- what it gives, in the numbers this life would really get
		local gives = ""
		if act.scene then
			gives = Format.color("A SCENE", C.accentHi) .. Format.color(": what you choose there decides what it gives", C.sub)
		elseif act.stakes then
			local w, l = DoTab.stakeText(ctx, act.stakes.win), DoTab.stakeText(ctx, act.stakes.lose)
			gives = (if w ~= "" then Format.color("WIN: ", C.sub) .. w else "") .. (if w ~= "" and l ~= "" then "  ·  " else "") .. (if l ~= "" then Format.color("LOSE: ", C.sub) .. l else "")
		elseif act.gains then
			local g = DoTab.stakeText(ctx, act.gains)
			gives = if g ~= "" then Format.color("GIVES ", C.sub) .. g else ""
		end
		row(content, nextOrder(), {
			title = Format.escape(act.name),
			desc = Format.escape(act.desc) .. (if gives ~= "" then "\n" .. gives else ""),
			meta = Format.escape(table.concat(meta, "  ·  ")),
			metaColor = if act.enabled then C.accent else C.faint,
			enabled = act.enabled,
			onClick = function()
				sheet.close()
				if act.clash and act.clash.approaches and #act.clash.approaches > 0 then
					task.delay(0.25, function()
						DoTab.pickStance(ctx, act.name, act.clash, function(approach)
							ctx.actions.interact(rel.id, act.id, approach)
						end, act.stakes)
					end)
				else
					ctx.actions.interact(rel.id, act.id)
				end
			end,
		})
	end
	return sheet
end

-- Friends tab: linked lives with other players in the server.
function Sheets.friendsContent(ctx, content, friends, refresh)
	clear(content)
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	if not friends then
		return
	end
	Kit.text({
		Text = "Tie your life to a friend's: you turn up in each other's lives, and you can help each other.",
		FontFace = F.serif,
		TextSize = 13,
		TextColor3 = C.sub,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
		Parent = content,
	})

	if #friends.invites > 0 then
		sectionTitle(content, "Invites", nextOrder())
		for _, inv in friends.invites do
			row(content, nextOrder(), {
				title = Format.escape(inv.name) .. " wants to link lives",
				accent = C.strange,
				extra = function(btn)
					local bar = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 5, ZIndex = 2, Parent = btn }, {
						Kit.list(8, Enum.FillDirection.Horizontal),
					})
					local yes = Kit.button({ text = "Accept", style = "primary", size = UDim2.new(0.5, -4, 1, 0), order = 1, zIndex = 2, textSize = 14, onClick = function()
						ctx.actions.linkRespond(inv.userId, true, refresh)
					end })
					yes.Parent = bar
					local no = Kit.button({ text = "Decline", style = "ghost", size = UDim2.new(0.5, -4, 1, 0), order = 2, zIndex = 2, textSize = 14, onClick = function()
						ctx.actions.linkRespond(inv.userId, false, refresh)
					end })
					no.Parent = bar
				end,
			})
		end
	end

	sectionTitle(content, string.format("Linked lives (%d of %d)", #friends.links, friends.max or 8), nextOrder())
	if #friends.links == 0 then
		Kit.empty(content, if #friends.players > 0 then "Friends whose life is tied to yours go here. Ask someone below." else "Friends whose life is tied to yours go here.", nextOrder(), "invite", "linked")
	end
	for _, link in friends.links do
		local who = Format.escape(link.name)
		local status
		if not link.online then
			status = "Not in this server"
		elseif link.character and link.character.alive then
			status = string.format("Playing %s %s, %d  ·  %s", link.character.first, link.character.last, link.character.age, link.character.zone)
		else
			status = "Between lives"
		end
		local lines = { Format.escape(status) }
		if link.online and link.character and link.character.alive and link.character.career then
			table.insert(lines, Format.escape(link.character.career))
		end
		personCard(ctx, content, nextOrder(), {
			appearance = link.character and link.character.appearance,
			title = who .. (if link.online then Format.color(" online", C.good) else Format.color(" away", C.faint)),
			lines = lines,
			accent = C.strange,
		})
	end

	sectionTitle(content, "In this server", nextOrder())
	if #friends.players == 0 then
		-- (the way to bring somebody is right above, under the lives tied to yours)
		if #friends.links == 0 then
			Kit.note(content, "Nobody else is on this server right now.", nextOrder())
		else
			Kit.empty(content, "The other players here go here. You have the server to yourself.", nextOrder(), "invite")
		end
	end
	for _, p in friends.players do
		row(content, nextOrder(), {
			title = Format.escape(p.name),
			meta = "Tap to invite them to link lives",
			onClick = function()
				ctx.actions.linkRequest(p.userId, refresh)
			end,
		})
	end

	sectionTitle(content, "Settings", nextOrder())
	row(content, nextOrder(), {
		title = "Rough Play: " .. (if friends.rough then Format.color("ON", C.bad) else Format.color("OFF", C.good)),
		desc = "When both of you turn this on, linked friends' events can hurt you: theft, betrayal, bad debts.",
		meta = "Tap to turn " .. (if friends.rough then "off" else "on"),
		onClick = function()
			ctx.actions.setRough(not friends.rough, refresh)
		end,
	})
	-- (with nobody tied to you yet the page's main button is this one, above)
	if #friends.links == 0 then
		return
	end
	local invite = Kit.button({
		text = "Invite Roblox friends to this game",
		style = "secondary",
		size = UDim2.new(1, 0, 0, 42),
		order = nextOrder(),
		zIndex = 2,
		onClick = function()
			ctx.actions.inviteFriends()
		end,
	})
	invite.Parent = content
end

local function cityTab(ctx, content)
	local life = ctx.state.life
	local city = ctx.info.city
	for i, d in city.districts do
		local isHere = life and d.id == life.district.id
		row(content, i, {
			title = string.format("%s %d · %s", city.word, d.number, Format.escape(d.name)) .. (if isHere then Format.color("  ·  you live here", C.good) else ""),
			desc = Format.escape(d.desc),
			meta = if d.corp then (Format.escape(d.corp) .. " · " .. Format.escape(d.trade)) else ("No company · " .. Format.escape(d.trade)),
			metaColor = Theme.rgb(d.color or { 200, 200, 200 }),
			highlight = isHere,
			extra = function(btn)
				wardBars(btn, d, 4)
			end,
		})
	end
end

function Sheets.ledgerContent(ctx, content, onChanged)
	local meta = ctx.state.meta
	local info = ctx.info
	clear(content)
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	Kit.text({
		Text = Format.color(tostring(meta.glow), C.accentHi) .. "  " .. info.meta.glowName
			.. Format.color(string.format("  ·  %d %s%s", meta.livesPlayed or 0, if meta.livesPlayed == 1 then "life" else "lives", if (meta.bestAge or 0) > 0 then "  ·  oldest " .. meta.bestAge else ""), C.faint),
		FontFace = F.title,
		TextSize = 22,
		LayoutOrder = nextOrder(),
		ZIndex = 2,
		Parent = content,
	})

	sectionTitle(content, "Origins", nextOrder())
	for _, o in meta.origins do
		local canAfford = meta.glow >= o.cost
		row(content, nextOrder(), {
			title = Format.escape(o.name) .. (if o.side then Format.color("  · " .. o.side, C.faint) else ""),
			desc = Format.escape(o.desc),
			meta = if o.unlocked then "Unlocked" else string.format("Unlock for %d %s", o.cost, info.meta.glowName),
			metaColor = if o.unlocked then C.good elseif canAfford then C.accent else C.faint,
			enabled = o.unlocked or canAfford,
			onClick = if o.unlocked then nil else function()
				ctx.actions.unlockOrigin(o.id, onChanged)
			end,
		})
	end

	if meta.records and #meta.records > 0 then
		local got = 0
		for _, r in meta.records do
			if r.unlocked then
				got += 1
			end
		end
		sectionTitle(content, string.format("Records %d / %d (each one is worth 1 %s)", got, #meta.records, info.meta.glowName), nextOrder())
		for _, r in meta.records do
			row(content, nextOrder(), {
				title = Format.escape(r.name) .. (if r.unlocked then Format.color("  ·  EARNED", C.accent) else ""),
				desc = Format.escape(r.desc),
				enabled = r.unlocked,
			})
		end
	end

	sectionTitle(content, info.meta.ledgerName, nextOrder())
	if #meta.lanterns == 0 then
		Kit.empty(content, ctx.info.meta.emptyLedger or "No lanterns yet. Every life that ends will float here.", nextOrder(), nil, "records")
	end
	for _, l in meta.lanterns do
		local lines = {
			string.format("Year %d to %d  ·  %d years  ·  %s", l.born, l.died, l.age, l.zone),
		}
		if l.career then
			table.insert(lines, l.career)
		end
		table.insert(lines, l.cause)
		row(content, nextOrder(), {
			title = Format.escape(l.name),
			desc = Format.escape(table.concat(lines, "\n")) .. "\n" .. Format.color("\"" .. Format.escape(l.epitaph) .. "\"", C.sub),
			meta = if l.released then "Released" else string.format("Release for +%d %s", l.glow, info.meta.glowName),
			metaColor = if l.released then C.faint else C.accent,
			enabled = not l.released,
			onClick = if l.released then nil else function()
				ctx.actions.releaseLantern(l.id, onChanged)
			end,
		})
	end
end

local TABS = { "Career", "People", "Gear", "Quests", "Friends", "City", "Ledger" }
-- (the Hunter style: people are the PEOPLE tab and the city is walked, so the sheet keeps five)
local HUNTER_TABS = { "Career", "Gear", "Quests", "Friends", "Ledger" }

-- (the Hunter game's quests are the Journal's, UI/Journal: the ones you're on, what each wants and
-- what it pays, and the way to the book itself, where you take what a finished one gives)
local function journalQuests(ctx, content)
	local Journal = require(script.Parent:WaitForChild("Journal") :: any) :: any
	local wait = Kit.note(content, "Opening your Journal...", 1)
	task.spawn(function()
		local ok, res = pcall(function()
			return Journal.call("jnOpen", {})
		end)
		if not Kit.alive(content) or not Kit.alive(wait) then
			return
		end
		wait:Destroy()
		local j = if ok and type(res) == "table" then res.journal else nil
		if not j then
			Kit.again(content, "Your Journal didn't open.", 1, function()
				clear(content)
				journalQuests(ctx, content)
			end)
			return
		end
		-- the ones you're on (a finished one first), else the first that will come
		local rows = {}
		for _, state in { "ready", "active", "locked" } do
			for _, kind in { "main", "side" } do
				for _, r in j[kind] or {} do
					if r.state == state and #rows < (if state == "locked" then 2 else 4) then
						table.insert(rows, r)
					end
				end
			end
		end
		local ready = j.counts and j.counts.ready or 0
		local items = {}
		for _, r in rows do
			local goal = r.goals[1]
			for _, g in r.goals do
				if not g.met then
					goal = g
					break
				end
			end
			-- (what it pays, in as many words as a card has room for)
			local pays = {}
			for _, l in r.reward or {} do
				if #pays < 2 and #(l.text or "") <= 26 then
					table.insert(pays, { l.text, if l.kind == "money" then C.money elseif l.kind == "stats" then C.good else C.accentHi })
				end
			end
			local shut = r.state == "locked"
			table.insert(items, {
				id = r.id, icon = if r.kind == "main" then "tab.story" else "tab.goals", tint = if shut then nil elseif r.state == "ready" then C.money else C.accent, dim = shut, ring = if r.state == "ready" then C.money else nil,
				title = Format.escape(r.title), line = if r.state == "ready" then "Done. Take what it pays in the Journal." elseif shut then r.why or r.text else (goal and goal.label) or r.text,
				tag = if r.state == "ready" then { "Ready", C.money } else nil,
				bar = if goal and r.state == "active" then { goal.have / math.max(1, goal.need), string.format("%d of %d", goal.have, goal.need) } else nil,
				facts = if #pays > 0 then pays else nil,
			})
		end
		Kit.section(content, if ready > 0 then "Take what they pay" else "Your quests", 2, string.format("%d done", j.counts and j.counts.done or 0))
		Kit.deals(content, 3, items, { least = 360 })
		if (j.counts and j.counts.done or 0) == 0 then
			Kit.section(content, "How they work", 4)
			Kit.later(content, 5, (require(script.Parent:WaitForChild("Soon") :: any) :: any).quests)
		end
		Kit.button({ name = "OpenJournal", text = if ready > 0 then string.format("Take %d in the Journal", ready) else "Open the Journal", plain = true, textSize = 14, style = if ready > 0 then "primary" else "secondary", size = UDim2.new(1, 0, 0, 44), order = 6, zIndex = 2, parent = content, onClick = function()
			ctx.actions.openJournal(if ready > 0 then nil else "main")
		end })
	end)
end

-- The quest log: what each side quest wants from you next.
function Sheets.questsContent(ctx, content)
	if Theme.isHunter() and ctx.actions.openJournal then
		journalQuests(ctx, content)
		return
	end
	local life = ctx.state.life
	local quests = (life and life.quests) or {}
	Kit.text({
		Text = "Side quests come from people and places around the city. Each one has a few steps. Do what the step asks and the story moves on.",
		FontFace = F.serif,
		TextSize = 13,
		TextColor3 = C.sub,
		LayoutOrder = 0,
		ZIndex = 2,
		Parent = content,
	})
	local active, done = 0, 0
	for i, q in quests do
		if q.active then
			active += 1
			local card = Kit.panel({ Name = "Quest", LayoutOrder = i, BackgroundColor3 = C.panelLo, ZIndex = 2, Parent = content }, nil, C.strange)
			Kit.padding(12, 14, 12, 14).Parent = card
			Kit.list(4).Parent = card
			Kit.text({ Text = string.upper(Format.escape(q.name)) .. Format.color(string.format("  ·  STEP %d OF %d", q.step, q.steps), C.strange), FontFace = F.display, TextSize = 17, LayoutOrder = 1, ZIndex = 2, Parent = card })
			Kit.text({ Text = Format.escape(q.stepText or ""), FontFace = F.serif, TextSize = 14, LayoutOrder = 2, ZIndex = 2, Parent = card })
			if q.hint then
				Kit.text({ Text = Format.escape(q.hint), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.accent, LayoutOrder = 3, ZIndex = 2, Parent = card })
			end
		else
			done += 1
			row(content, 500 + i, {
				title = Format.escape(q.name) .. Format.color("  ·  DONE", C.good),
				desc = Format.escape(q.desc or ""),
				meta = if q.doneAge then "Finished at age " .. q.doneAge else "",
				enabled = false,
			})
		end
	end
	if active == 0 then
		Kit.text({ Text = "No quests on right now. Keep living; someone will need you.", FontFace = F.serifItalic, TextSize = 14, TextColor3 = C.faint, LayoutOrder = 400, ZIndex = 2, Parent = content })
	end
	if done > 0 then
		sectionTitle(content, "Finished", 499)
	end
end

function Sheets.life(ctx, layer: Instance, startTab: string?)
	local TABS = if Theme.isHunter() then HUNTER_TABS else TABS
	if startTab and not table.find(TABS, startTab) then
		startTab = nil
	end
	-- (a laptop or a tablet: a window in the middle, wide enough for the gear page; a phone: a
	-- tall sheet)
	local gui = screenGuiOf(layer)
	local roomy = Theme.isHunter() and gui ~= nil and Kit.sizeOf(gui).X >= 760
	local sheet = Sheets.open(layer, if Theme.isHunter() then "Job" else "Life", nil, if roomy then { wide = true, center = true, maxWidth = 980, tabs = true } elseif Theme.isHunter() then { tall = true, tabs = true } else nil)
	-- one row of words, the one you're on underlined; the sheet is named after it
	local select: (string) -> ()
	local TITLE = if Theme.isHunter() then { Career = "Job", Ledger = "Records" } else {}
	local heading = sheet.header:FindFirstChildOfClass("TextLabel")
	local tabs = Kit.tabs({ parent = sheet.tabRow or sheet.content, name = "LifeTabs", order = 0, zIndex = 3, onPick = function(name)
		select(name)
	end })
	local body = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
		ZIndex = 2,
		Parent = sheet.content,
	}, { Kit.list(10) })

	local current = startTab or "Career"
	local shownOnce = false
	select = function(name: string)
		local from = table.find(TABS, current) or 1
		local to = table.find(TABS, name) or 1
		current = name
		tabs.set(name)
		if heading and Theme.isHunter() then
			heading.Text = TITLE[name] or name
		end
		sheet.place(TITLE[name] or name)
		clear(body)
		if name == "Career" then
			careerTab(ctx, body, sheet)
		elseif name == "People" then
			peopleTab(ctx, body, sheet)
		elseif name == "Quests" then
			Sheets.questsContent(ctx, body)
		elseif name == "Gear" then
			Sheets.gearContent(ctx, body, function()
				if not sheet.isClosed() and current == "Gear" then
					select("Gear")
				end
			end, layer)
		elseif name == "Friends" then
			local page: any = nil
			local function refresh()
				if page then
					page.go()
				end
			end
			page = Kit.ask({ parent = body, shape = "rows", key = "friends", closed = function()
				return sheet.isClosed() or current ~= "Friends"
			end, ask = function()
				return Kit.answer(function(done)
					ctx.actions.loadFriends(done)
				end)
			end, show = function(friends)
				Sheets.friendsContent(ctx, body, friends, refresh)
			end })
		elseif name == "City" then
			cityTab(ctx, body)
		else
			Sheets.ledgerContent(ctx, body, function()
				select("Ledger")
			end)
		end
		if shownOnce and to ~= from then
			Motion.slideIn(body, 0, if to > from then 20 else -20, { fade = false })
		end
		shownOnce = true
	end
	for _, name in TABS do
		tabs.add(name, string.upper(TITLE[name] or name), select)
	end
	select(current)
	return sheet
end

return Sheets
