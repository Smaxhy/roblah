--[[
	HUNTER WORK ON SCREEN (BitLeveling, client): the boards and menus of the walked city's Hunter
	work. client/HunterLive.luau hands it every message on Remotes.HunterLive (one line) and adds
	one dock button (WORK / TRAVEL); this module takes the messages that are its own:

		{ workBoard = view, open? }     the missions board (server/HunterLive/Missions)
		{ work = tracker | false }      the job you're on: a small card at the left
		{ bigHunt = view, open? }       the Big Hunt board (server/HunterLive/Hunts)
		{ bigHuntEnd = { outcome, ranking, loot? } }
		{ worldTravel = view, open? }   the travel desk (server/HunterLive/WorldTravel)
		{ redGate = { title, rules, hoard } }     the rules of a Red Gate, on the way in
		{ arcCall = { title, line, how } }, { arcEnd = { title, outcome, ranking, loot? } }
		{ cityMark = { text, district, wrecks, won } }

	ONE PANEL, five tabs: JOBS (missions, exams, sponsors, hire a Hunter), HUNT (the Big Hunt:
	sign up, squads, Gates, the ranking), TRAVEL (cities by country: GO, or "not open yet"),
	FRIENDS (where they are: JOIN), CRYSTALS (what mana crystals are and where to use them).
	And a CRYSTAL CHIP at the top of the screen with the Forge-crystal count (the character's
	"Crystals" attribute); tapping it opens the CRYSTALS tab.

		WorkBoards.on(message, call)    call(action, payload) -> the server's answer
		WorkBoards.open(call, tab?)
]]

local Players = game:GetService("Players")

local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local Alerts = require(script.Parent:WaitForChild("UI"):WaitForChild("Alerts"))
local Kit = require(script.Parent:WaitForChild("UI"):WaitForChild("Kit")) :: any
local Motion = require(script.Parent:WaitForChild("UI"):WaitForChild("Motion")) :: any
local C, F = Theme.colors, Theme.fonts

-- (money in words: "12 million won", "1.25 billion won")
local Money = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Engine"):WaitForChild("Money"))
local WorkBoards = {}

local TABS = { "JOBS", "HUNT", "TRAVEL", "FRIENDS", "CRYSTALS" }
local GREEN, BLUE, RED, GOLD = C.good, Theme.tint.blue, C.crimsonHi, Theme.tint.gold
local LETTERS = { "E", "D", "C", "B", "A", "S" }

local st: any = { call = nil, gui = nil, tab = "JOBS", data = {}, tracker = nil }

local function make(className: string, props: any, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local function say(text: any, level: string?)
	pcall(Alerts.push, tostring(text), { level = level or "info" })
end
local function label(parent: Instance, text: string, size: number, color: Color3?, order: number?, bold: boolean?): TextLabel
	-- (a word where a button would be stands in the middle of its place)
	local mid = parent.Name == "Side"
	return make("TextLabel", {
		AnchorPoint = if mid then Vector2.new(0, 0.5) else Vector2.zero, Position = if mid then UDim2.fromScale(0, 0.5) else UDim2.new(),
		BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = text, TextWrapped = true,
		TextXAlignment = if mid then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left, TextColor3 = color or C.text, TextSize = size, FontFace = if bold then (if size >= 15 then F.title else F.uiBold) else F.uiMedium, LayoutOrder = order or 0,
	}, parent)
end
local function button(parent: Instance, text: string, color: Color3, onClick: () -> ()): TextButton
	local b = make("TextButton", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, AutoButtonColor = false, Text = text, TextSize = 14, FontFace = F.uiBold }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	-- (what gets you going in your own colour, the rest plain; a way out says so in its words)
	local main = color == GREEN or color == BLUE
	b.TextColor3 = if main then C.onAccent elseif color == RED then C.crimsonHi else C.text
	b.BackgroundColor3 = if main then C.accent else C.panelHi:Lerp(C.strokeHi, 0.12)
	Motion.attach(b)
	local busy = false
	b.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		local ok, err = pcall(onClick)
		busy = false
		if not ok then
			warn("[WorkBoards] " .. text .. ": " .. tostring(err))
		end
	end)
	return b
end
-- a row: words on the left, a button (or a note) on the right
local function row(parent: Instance, order: number, title: string, line: string?, titleColor: Color3?): (Frame, Frame)
	local f = make("Frame", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, LayoutOrder = order }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, f)
	make("UIStroke", { Color = C.strokeHi, Transparency = 0.88 }, f)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.panelHi:Lerp(titleColor or C.panelHi, 0.06), C.panelHi:Lerp(C.panel, 0.35)) }, f)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, f)
	local words = make("Frame", { Size = UDim2.new(1, -118, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, f)
	make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, words)
	label(words, title, 17, titleColor or C.text, 1, true)
	if line and line ~= "" then
		label(words, line, 13, C.sub, 2)
	end
	local side = make("Frame", { Name = "Side", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(108, 38), BackgroundTransparency = 1 }, f)
	return words, side
end

local function ensure(): any
	if st.gui and st.gui.Parent then
		return st.gui
	end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = make("ScreenGui", { Name = "WorkBoardsGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 39, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	st.gui = gui
	-- the panel
	local panel = make("Frame", { Name = "Panel", Visible = false, Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = Kit.MIDDLE, Size = UDim2.new(1, -16, 1, -116), BackgroundColor3 = C.panel, BorderSizePixel = 0, ZIndex = 20 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(680, 700) }, panel)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, panel)
	make("UIStroke", { Color = C.strokeHi, Transparency = 0.72 }, panel)
	st.panel = panel
	make("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -78, 0, 32), Text = "Hunter work", FontFace = F.title, TextSize = 28, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 }, panel)
	Kit.closeButton(panel, function()
		panel.Visible = false
	end, 23).Position = UDim2.new(1, -10, 0, 12)
	local tabs = make("Frame", { Name = "Tabs", Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -24, 0, 40), BackgroundTransparency = 1, ZIndex = 22 }, panel)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
	st.tabButtons = {}
	for i, name in TABS do
		local b = make("TextButton", { Name = name, LayoutOrder = i, Size = UDim2.new(1 / #TABS, -4, 1, 0), BackgroundTransparency = 1, AutoButtonColor = false, Text = name, TextColor3 = C.sub, TextSize = 13, FontFace = F.display, ZIndex = 22 }, tabs)
		make("Frame", { Name = "Line", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(0.6, 0, 0, 2), BackgroundColor3 = C.accent, BorderSizePixel = 0, Visible = false, ZIndex = 23 }, b)
		Motion.attach(b)
		st.tabButtons[name] = b
		b.Activated:Connect(function()
			WorkBoards.show(name, true)
		end)
	end
	st.list = make("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(16, 104), Size = UDim2.new(1, -24, 1, -114), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = C.strokeHi, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 22 }, panel)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, st.list)
	make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 1) }, st.list)
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible and not st.head then
			st.head = Kit.headScene(panel, "WorkBoards", 96, 21)
		end
	end)
	-- (UI/Layers: the only window while it is open; its pills lie under every other window)
	;(require(script.Parent:WaitForChild("UI"):WaitForChild("Layers")) :: any).toggle(panel, { name = "WorkBoards", shade = C.shade, see = 0.34 })
	-- the crystal chip (top middle, under Roblox's bar)
	local chip = make("TextButton", { Name = "CrystalChip", Visible = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(132, 26), BackgroundColor3 = C.panel, BackgroundTransparency = 0.2, Text = "CRYSTALS  0", TextColor3 = C.text, TextSize = 12, FontFace = F.display }, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, chip)
	make("UIStroke", { Color = C.strokeHi, Transparency = 0.8, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)
	chip.Activated:Connect(function()
		WorkBoards.open(st.call, "CRYSTALS")
	end)
	st.chip = chip
	-- the job you took: one line (client/HudSlots places it); a press opens the board
	st.job = (require(script.Parent:WaitForChild("UI"):WaitForChild("Kit")) :: any).cityLine({ parent = gui, name = "JobTracker", onClick = function()
		WorkBoards.open(st.call, "JOBS")
	end })
	local tr = st.job.frame
	tr.Visible = false
	st.tracker = tr
	-- a card for the rules of a Red Gate, and for an arc's call
	local card = make("Frame", { Name = "RulesCard", Visible = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.16, 0), Size = UDim2.new(1, -40, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.panel, BackgroundTransparency = 0.04 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(420, 400) }, card)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, card)
	st.cardStroke = make("UIStroke", { Color = RED, Transparency = 0.55, Thickness = 1 }, card)
	make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14) }, card)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, card)
	st.card = card
	-- the chip follows the character's count
	task.spawn(function()
		while gui.Parent do
			local ch = Players.LocalPlayer.Character
			local n = ch and ch:GetAttribute("Crystals")
			local walking = ch ~= nil and ch:GetAttribute("HunterLive") == true
			chip.Visible = walking and n ~= nil
			if n ~= nil then
				-- (a phone's row of pills is short: client/HudSlots)
				local short = false
				pcall(function()
					short = (require(script.Parent:WaitForChild("HudSlots")) :: any).compact()
				end)
				chip.Text = (if short then "◆ " else "CRYSTALS  ") .. tostring(n)
				chip.Size = UDim2.fromOffset(if short then 76 else 132, 26)
			end
			if not walking then
				tr.Visible = false
			end
			task.wait(1)
		end
	end)
	return gui
end

-- a card at the top middle. `buttons` (optional): { yes = "TAKE THE BOAT", no = "NOT NOW", onYes }
-- makes it an offer: it waits for an answer (or its time), and never acts by itself.
local function showCard(title: string, lines: { string }, color: Color3, seconds: number, buttons: any?)
	ensure()
	local card = st.card
	for _, c in card:GetChildren() do
		if c:IsA("TextLabel") or c.Name == "Buttons" then
			c:Destroy()
		end
	end
	st.cardStroke.Color = color
	label(card, title, 22, color, 1, true)
	for i, l in lines do
		label(card, l, 13, C.text, 1 + i)
	end
	st.cardSerial = (st.cardSerial or 0) + 1
	local mine = st.cardSerial
	if buttons then
		local row = make("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 99 }, card)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, row)
		local function button(name: string, text: string, back: Color3, order: number, fn: (() -> ())?)
			local b = make("TextButton", { Name = name, LayoutOrder = order, Size = UDim2.new(0.5, -4, 0, 44), BorderSizePixel = 0, BackgroundColor3 = back, Text = text, TextColor3 = if name == "Yes" then C.onAccent else C.text, TextSize = 14, FontFace = F.uiBold, AutoButtonColor = false }, row)
			make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
			Motion.attach(b)
			make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, b)
			b.Activated:Connect(function()
				if st.cardSerial == mine then
					card.Visible = false
				end
				if fn then
					task.spawn(fn)
				end
			end)
			return b
		end
		button("No", tostring(buttons.no or "NOT NOW"), C.panelHi, 1, buttons.onNo)
		if buttons.yes then
			button("Yes", tostring(buttons.yes), C.accent, 2, buttons.onYes)
		end
	end
	card.Visible = true
	task.delay(seconds, function()
		if st.cardSerial == mine then
			card.Visible = false
		end
	end)
end

local function clear()
	for _, c in st.list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end
local function act(action: string, payload: any, key: string?): any
	if not st.call then
		return nil
	end
	local res = st.call(action, payload)
	if type(res) == "table" then
		if res.ok == false and res.error then
			say(res.error, "warning")
		elseif res.toast then
			say(res.toast, "good")
		end
		if key and res[key] ~= nil then
			st.data[key] = res[key]
		end
	end
	return res
end

local FILL: { [string]: () -> () } = {}

function FILL.JOBS()
	local v = st.data.workBoard
	if type(v) ~= "table" or v.ok == false then
		label(st.list, "The missions board is at the Association. Walk the city to use it.", 13, C.text, 1)
		return
	end
	label(st.list, string.format("%s  ·  %s  ·  %d reputation%s", tostring(v.licence), tostring(v.tier), v.rep or 0, if v.nextAt then string.format(" (%s at %d)", tostring(v.nextName), v.nextAt) else ""), 13, GOLD, 1, true)
	if type(v.active) == "table" then
		local _, side = row(st.list, 2, "YOUR JOB: " .. tostring(v.active.title), tostring(v.active.line), GREEN)
		button(side, "DROP", RED, function()
			act("hwWork", { op = "drop" }, "workBoard")
			WorkBoards.show("JOBS")
		end)
	end
	label(st.list, string.format("JOBS  (new ones in %d min)", math.ceil((v.refresh or 0) / 60)), 12, C.sub or C.text, 3, true)
	for i, m in v.missions or {} do
		local words, side = row(st.list, 3 + i, string.format("%s  ·  %s-rank", tostring(m.name), LETTERS[m.rank] or "?"), string.format("%s\nPays %s, +%d reputation.%s", tostring(m.line), Money.say(m.pay or 0), m.rep or 0, if m.locked then ("  " .. tostring(m.why)) else ""))
		local _ = words
		if m.done then
			label(side, "DONE", 12, C.sub or C.text)
		elseif m.locked then
			label(side, "LOCKED", 12, C.sub)
		else
			button(side, "TAKE", GREEN, function()
				act("hwWork", { op = "take", id = m.id }, "workBoard")
				WorkBoards.show("JOBS")
			end)
		end
	end
	label(st.list, "LICENCE EXAMS", 12, C.sub or C.text, 20, true)
	for i, e in v.exams or {} do
		local _, side = row(st.list, 20 + i, tostring(e.name), string.format("%s\nFee %s. Needs %d reputation.%s", tostring(e.line), Money.say(e.fee or 0), e.rep or 0, if e.why and not e.held then ("  " .. tostring(e.why)) else ""))
		if e.held then
			label(side, "HELD", 12, GREEN)
		elseif e.ok then
			button(side, "TAKE EXAM", GOLD, function()
				local r = act("hwWork", { op = "exam", id = e.id }, "workBoard")
				if r and r.ok then
					st.panel.Visible = false
				else
					WorkBoards.show("JOBS")
				end
			end)
		end
	end
	label(st.list, "SPONSORS  (one at a time)", 12, C.sub or C.text, 30, true)
	for i, sp in v.sponsors or {} do
		local _, side = row(st.list, 30 + i, tostring(sp.name) .. string.format("  ·  +%d%% on every job", sp.stipend or 0), tostring(sp.line) .. (if sp.why then ("  " .. tostring(sp.why)) else ""))
		if sp.mine then
			label(side, "YOURS", 12, GREEN)
		elseif sp.ok then
			button(side, "SIGN", GOLD, function()
				act("hwWork", { op = "sponsor", id = sp.id }, "workBoard")
				WorkBoards.show("JOBS")
			end)
		end
	end
	local h = v.hire or {}
	local _, side = row(st.list, 40, "HIRE A HUNTER", string.format("An NPC Hunter of your rank fights beside you for a while. %s.%s", Money.say(h.cost or 0), if h.why then ("  " .. tostring(h.why)) else ""))
	if h.on then
		label(side, "WITH YOU", 12, GREEN)
	elseif h.ok then
		button(side, "HIRE", BLUE, function()
			act("hwWork", { op = "hire" }, "workBoard")
			WorkBoards.show("JOBS")
		end)
	end
end

function FILL.HUNT()
	local v = st.data.bigHunt
	if type(v) ~= "table" or not v.posted then
		label(st.list, "THE BIG HUNT", 18, RED, 1, true)
		label(st.list, "No Big Hunt is posted right now. The Association posts one every so often: watch the news, or the board at the Association." .. (if type(v) == "table" and v.nextIn then string.format("\nThe next one is about %d minutes away.", math.ceil(v.nextIn / 60)) else ""), 13, C.text, 2)
		local last = type(v) == "table" and v.last
		if type(last) == "table" then
			label(st.list, "THE LAST HUNT  (" .. (if last.outcome == "won" then "won" else "called off") .. ")", 12, C.sub or C.text, 3, true)
			for i, e in last.ranking or {} do
				label(st.list, string.format("#%d  %s  ·  %s points%s", e.place or i, tostring(e.name), tostring(e.pts), if e.squad then "  (squad)" else ""), 13, C.text, 3 + i)
			end
		end
		return
	end
	label(st.list, string.format("THE BIG HUNT  ·  %s-RANK", LETTERS[v.rank] or "?"), 18, RED, 1, true)
	label(st.list, tostring(v.line), 13, C.text, 2)
	if v.state == "posted" then
		local _, side = row(st.list, 3, string.format("Starts in %d seconds", v.startsIn or 0), string.format("%d Hunters and %d squads signed up. %s", v.signed or 0, #(v.squads or {}), tostring(v.loot)))
		if v.mine then
			button(side, "LEAVE", RED, function()
				act("hwHunt", { op = "leave" }, "hunt")
				st.data.bigHunt = st.data.hunt or st.data.bigHunt
				WorkBoards.show("HUNT")
			end)
		else
			button(side, "SIGN UP", GREEN, function()
				act("hwHunt", { op = "join" }, "hunt")
				st.data.bigHunt = st.data.hunt or st.data.bigHunt
				WorkBoards.show("HUNT")
			end)
		end
	else
		label(st.list, tostring(v.goal or ""), 13, GOLD, 3, true)
		if not v.mine then
			local _, side = row(st.list, 4, "You aren't signed up", "Sign up now and you're on the list at every hunt Gate.")
			button(side, "SIGN UP", GREEN, function()
				act("hwHunt", { op = "join" }, "hunt")
				st.data.bigHunt = st.data.hunt or st.data.bigHunt
				WorkBoards.show("HUNT")
			end)
		end
	end
	for i, sq in v.squads or {} do
		label(st.list, string.format("%s  ·  %d Hunters  ·  %s-rank", tostring(sq.name), sq.n or 0, LETTERS[sq.rank] or "?"), 12, BLUE, 10 + i)
	end
	for i, g in v.gates or {} do
		label(st.list, string.format("Gate at %s: %s", tostring(g.label), if g.cleared then ("cleared by " .. tostring(g.by)) else "open"), 13, if g.cleared then GREEN else C.text, 20 + i)
	end
	if #(v.ranking or {}) > 0 then
		label(st.list, "RANKING", 12, C.sub or C.text, 30, true)
		for i, e in v.ranking do
			label(st.list, string.format("#%d  %s  ·  %s points%s", e.place or i, tostring(e.name), tostring(e.pts), if e.squad then "  (squad)" else ""), 13, if e.me then GOLD else C.text, 30 + i)
		end
	end
end

function FILL.TRAVEL()
	local v = st.data.travel
	if type(v) ~= "table" then
		label(st.list, "Loading the departures...", 13, C.text, 1)
		return
	end
	label(st.list, "YOU ARE IN " .. string.upper(tostring(v.where)), 16, BLUE, 1, true)
	if (v.wait or 0) > 0 then
		label(st.list, string.format("The next departure is in %d seconds.", v.wait), 12, GOLD, 2)
	end
	local lastCountry = nil
	for i, c in v.cities or {} do
		if c.countryName ~= lastCountry then
			lastCountry = c.countryName
			label(st.list, string.upper(tostring(c.countryName)), 12, C.sub or C.text, i * 2 + 1, true)
		end
		local how = if c.mode == "here" then "You are here." elseif c.mode == "closed" then "Not open yet." elseif (c.fare or 0) > 0 then string.format("Fare: %s.", Money.say(c.fare)) else "Free."
		local _, side = row(st.list, i * 2 + 2, tostring(c.name), (if c.line and c.line ~= "" then (tostring(c.line) .. "\n") else "") .. how, if c.special then RED else nil)
		if c.mode == "local" or c.mode == "place" then
			button(side, "GO", BLUE, function()
				local r = act("hwWorldTravel", { to = c.id }, "travel")
				if r and r.ok then
					st.panel.Visible = false
				else
					WorkBoards.show("TRAVEL")
				end
			end)
		elseif c.mode == "here" then
			label(side, "HERE", 12, GREEN)
		else
			label(side, "SOON", 12, C.sub or C.text)
		end
	end
end

function FILL.FRIENDS()
	local list = st.data.friends
	label(st.list, "WHERE ARE MY FRIENDS", 16, BLUE, 1, true)
	if type(list) ~= "table" then
		label(st.list, "Looking for your friends and teammates...", 13, C.text, 2)
		return
	end
	if #list == 0 then
		label(st.list, "None of your friends or teammates are playing right now. Invite them from Roblox's menu, or make a team in the PARTY menu.", 13, C.text, 2)
		return
	end
	for i, f in list do
		local _, side = row(st.list, 2 + i, tostring(f.name or ("Friend " .. tostring(f.userId))), tostring(f.note or ""), if f.here then GREEN else C.text)
		if f.canJoin then
			button(side, "JOIN", BLUE, function()
				local r = act("hwJoinFriend", { userId = f.userId })
				if r and r.ok then
					st.panel.Visible = false
				end
			end)
		end
	end
end

function FILL.CRYSTALS()
	local v = st.data.workBoard
	local ch = Players.LocalPlayer.Character
	local n = (ch and ch:GetAttribute("Crystals")) or (type(v) == "table" and v.crystals) or 0
	label(st.list, "MANA CRYSTALS", 18, BLUE, 1, true)
	label(st.list, string.format("You have %s Forge crystals.", tostring(n)), 14, GOLD, 2, true)
	local lines = (type(v) == "table" and v.crystalHelp) or {
		"Monsters drop them. Walk over one to pick it up.",
		"Each one is sold for you at once (won), and you keep a Forge crystal.",
		"Forge crystals make weapons stronger at any Forge (city or home).",
		"A dark box next to one is a weapon cache: hold to open it.",
	}
	for i, l in lines do
		label(st.list, "•  " .. tostring(l), 13, C.text, 2 + i)
	end
	label(st.list, "WHERE TO USE THEM", 12, C.sub or C.text, 20, true)
	label(st.list, "The weaponsmith's Forge on Market Street (the TAXI goes there), or the forge bench in your home. Mining runs on the JOBS tab give the most.", 13, C.text, 21)
end

function WorkBoards.show(tab: string, fetch: boolean?)
	ensure()
	st.tab = tab
	for name, b in st.tabButtons do
		b.Line.Visible = name == tab
		b.TextColor3 = if name == tab then C.text else C.sub
	end
	clear()
	local fn = FILL[tab]
	if fn then
		local ok, err = pcall(fn)
		if not ok then
			warn("[WorkBoards] " .. tab .. ": " .. tostring(err))
		end
	end
	if not fetch or not st.call then
		return
	end
	-- fresh from the server (the tab is drawn again when it answers)
	task.spawn(function()
		if tab == "JOBS" or tab == "CRYSTALS" then
			local r = st.call("hwWork", { op = "view" })
			st.data.workBoard = type(r) == "table" and r.workBoard or st.data.workBoard
		elseif tab == "HUNT" then
			local r = st.call("hwHunt", { op = "view" })
			st.data.bigHunt = type(r) == "table" and r.hunt or st.data.bigHunt
		elseif tab == "TRAVEL" then
			local r = st.call("hwWorldTravel", { list = true })
			st.data.travel = type(r) == "table" and r.travel or st.data.travel
		elseif tab == "FRIENDS" then
			local ids = {}
			pcall(function()
				for _, f in Players.LocalPlayer:GetFriendsOnline(50) do
					table.insert(ids, f.VisitorId)
				end
			end)
			local r = st.call("hwFriends", { ids = ids })
			st.data.friends = type(r) == "table" and r.friends or {}
		end
		if st.tab == tab and st.panel.Visible then
			WorkBoards.show(tab, false)
		end
	end)
end

function WorkBoards.open(call: any, tab: string?)
	st.call = call or st.call
	ensure()
	if st.panel.Visible and (tab == nil or tab == st.tab) then
		st.panel.Visible = false
		return
	end
	st.panel.Visible = true
	WorkBoards.show(tab or st.tab or "JOBS", true)
end

local function rankingLines(rows: any): { string }
	local out = {}
	for i, e in rows or {} do
		if i <= 5 then
			table.insert(out, string.format("#%d  %s  ·  %s points%s", e.place or i, tostring(e.name), tostring(e.pts), if e.squad then "  (squad)" else ""))
		end
	end
	return out
end

function WorkBoards.on(d: any, call: any)
	if type(d) ~= "table" then
		return
	end
	st.call = call or st.call
	if d.workBoard ~= nil then
		st.data.workBoard = d.workBoard
		if d.open then
			ensure()
			st.panel.Visible = true
			WorkBoards.show("JOBS", false)
		elseif st.panel and st.panel.Visible and st.tab == "JOBS" then
			WorkBoards.show("JOBS", false)
		end
	end
	if d.work ~= nil then
		ensure()
		local w = d.work
		if type(w) == "table" then
			st.tracker.Visible = true
			-- (a note, "Follow the light" or "They went north", is what to do now: it takes the name's place)
			st.job.set(tostring(w.note or w.title), string.format("%d/%d%s", w.progress or 0, w.of or 1, if w.left then string.format("  %d s", w.left) else ""), Theme.colors.good)
		else
			st.tracker.Visible = false
		end
	end
	if d.bigHunt ~= nil then
		local was = st.data.bigHunt
		st.data.bigHunt = d.bigHunt
		ensure()
		if d.open then
			st.panel.Visible = true
			WorkBoards.show("HUNT", false)
		elseif st.panel.Visible and st.tab == "HUNT" then
			WorkBoards.show("HUNT", false)
		elseif type(d.bigHunt) == "table" and d.bigHunt.posted and d.bigHunt.state == "posted" and not (type(was) == "table" and was.id == d.bigHunt.id) then
			showCard("BIG HUNT POSTED", { tostring(d.bigHunt.line), "Sign up: the WORK / TRAVEL button, HUNT tab, or the board at the Association." }, RED, 9)
		end
	end
	if type(d.bigHuntEnd) == "table" then
		local e = d.bigHuntEnd
		local lines = rankingLines(e.ranking)
		table.insert(lines, 1, if e.outcome == "won" then "The Hunt boss fell. The ranking:" else "The hunt was called off. The ranking:")
		if e.loot then
			table.insert(lines, (if e.outcome == "won" then "YOUR TOP LOOT: " else "YOU BROUGHT HOME: ") .. tostring(e.loot))
		end
		showCard("THE BIG HUNT IS OVER", lines, if e.outcome == "won" then GOLD else RED, 12)
	end
	if d.worldTravel ~= nil then
		st.data.travel = d.worldTravel
		if d.open then
			ensure()
			st.panel.Visible = true
			WorkBoards.show("TRAVEL", false)
		end
	end
	if type(d.redGate) == "table" then
		local lines = {}
		for i, r in d.redGate.rules or {} do
			table.insert(lines, string.format("%d.  %s", i, tostring(r)))
		end
		showCard(tostring(d.redGate.title or "RED GATE"), lines, Color3.fromRGB(255, 60, 60), 10)
	end
	if type(d.redBack) == "table" then
		-- (a connection that dropped inside a Red Gate: their seat is on the server they left)
		showCard("RED GATE", { "Your Red Gate is still standing, on another server. You have a little time to walk back in." }, Color3.fromRGB(255, 60, 60), math.max(5, tonumber(d.redBack.left) or 30), {
			yes = "GO BACK IN",
			no = "LET IT GO",
			onYes = function()
				local res = act("hwRedBack", {}, "red")
				if type(res) == "table" and res.ok == false and res.error then
					say(tostring(res.error), "warning")
				end
			end,
		})
	end
	if type(d.arcCall) == "table" then
		-- (a call is an offer: YES takes you, NO puts it away; nothing happens by itself)
		local a = d.arcCall
		showCard(tostring(a.title), { tostring(a.line), tostring(a.how) }, RED, if a.join then 30 else 12, {
			yes = a.join and (a.yes or "JOIN") or nil,
			no = a.no or "NOT NOW",
			-- (a no stands for the whole arc: its line leaves the screen too)
			onNo = function()
				(require(script.Parent:WaitForChild("ArcCalendar")) :: any).decline()
			end,
			onYes = function()
				local res = act("hwArcJoin", { arc = a.join }, "arc")
				if type(res) == "table" and res.ok == false and res.error then
					say(tostring(res.error), "warning")
				end
			end,
		})
	end
	if type(d.arcEnd) == "table" then
		local e = d.arcEnd
		local lines = rankingLines(e.ranking)
		local head = if e.outcome == "won" then "Won." else "It didn't hold."
		if e.held ~= nil then
			head ..= string.format("  %d of %d districts held, %d people sent to the shelters.", e.held, e.of or 0, e.saved or 0)
		end
		if e.result then
			head ..= "  " .. tostring(e.result) -- (an island: how far the crew got)
		end
		table.insert(lines, 1, head)
		if e.loot then
			table.insert(lines, "YOUR TOP LOOT: " .. tostring(e.loot))
		end
		showCard(tostring(e.title) .. ": OVER", lines, if e.outcome == "won" then GOLD else RED, 12)
	end
	if type(d.cityMark) == "table" then
		local m = d.cityMark
		say(string.format("%s  A marker stands there now. %d street%s wrecked in %s.", string.gsub(tostring(m.text), "\n", " "), m.wrecks or 0, if m.wrecks == 1 then "" else "s", tostring(m.district)), if m.won then "good" else "warning")
	end
end

return WorkBoards
