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
		{ gateWait = true | false }     the Gate is opening for you (its halls take a moment to stand), then you're in
		{ arcCall = { title, line, how } }, { arcEnd = { title, outcome, ranking, loot? } }
		{ cityMark = { text, district, wrecks, won } }

	ONE WINDOW (UI/Kit), five tabs: JOBS (missions, exams, sponsors, hire a Hunter), HUNT (the Big
	Hunt: sign up, squads, Gates, the ranking), TRAVEL (cities by country: Go, or "Not open yet"),
	FRIENDS (where they are: Join), CRYSTALS (what mana crystals are and where to use them). Each
	asks the server itself (Kit.ask): shapes while it comes, a line when it is slow, TRY AGAIN.
	And a CRYSTAL CHIP at the top of the screen with the Forge-crystal count (the character's
	"Crystals" attribute); tapping it opens the CRYSTALS tab.

		WorkBoards.on(message, call)    call(action, payload) -> the server's answer
		WorkBoards.open(call, tab?)
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local Notices = require(script.Parent:WaitForChild("Notices")) :: any
local Alerts = require(script.Parent:WaitForChild("UI"):WaitForChild("Alerts"))
local Kit = require(script.Parent:WaitForChild("UI"):WaitForChild("Kit")) :: any
local Format = require(script.Parent:WaitForChild("UI"):WaitForChild("Format")) :: any
local C, F = Theme.colors, Theme.fonts

-- (money in words: "12 million won", "1.25 billion won")
local Money = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Engine"):WaitForChild("Money"))
local WorkBoards = {}

local Emblem = require(script.Parent:WaitForChild("UI"):WaitForChild("Emblem")) :: any
local TABS = { { id = "JOBS", text = "JOBS" }, { id = "HUNT", text = "BIG HUNT" }, { id = "TRAVEL", text = "TRAVEL" }, { id = "FRIENDS", text = "FRIENDS" }, { id = "CRYSTALS", text = "CRYSTALS" } }
local RED, GOLD = C.crimsonHi, Theme.tint.gold
local LETTERS = { "E", "D", "C", "B", "A", "S" }
-- (a job's sign, by what it is)
local JOB = { bounty = "misc.skull", inspection = "act.gate", collection = "cur.lunacy", escort = "act.shield", mining = "tab.work", contract = "act.pen" }

-- (w: the open window, asking: its page's question to the server)
local st: any = { call = nil, gui = nil, w = nil, asking = nil, tab = "JOBS", tracker = nil }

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
	return make("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = text, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color or C.text, TextSize = size, FontFace = if bold then (if size >= 15 then F.title else F.uiBold) else F.uiMedium, LayoutOrder = order or 0,
	}, parent)
end

local function ensure(): any
	if st.gui and st.gui.Parent then
		return st.gui
	end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = make("ScreenGui", { Name = "WorkBoardsGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 39, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	st.gui = gui
	-- the crystal chip (top middle, under Roblox's bar)
	local chip = make("TextButton", { Name = "CrystalChip", Visible = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(132, 26), BackgroundColor3 = C.panel, BackgroundTransparency = 0.2, Text = "CRYSTALS  0", TextColor3 = C.text, TextSize = 12, FontFace = F.display }, gui)
	make("UICorner", { CornerRadius = Theme.round(8) }, chip)
	make("UIStroke", { Color = C.strokeHi, Transparency = 0.8, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)
	local function openCrystals()
		WorkBoards.open(st.call, "CRYSTALS")
	end
	chip.Activated:Connect(openCrystals)
	Kit.reach(chip, 26, openCrystals)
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
	make("UICorner", { CornerRadius = Theme.round(12) }, card)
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

-- NEVER OVER A FIGHT: a card stands where the foe does. While blows fall or a scene plays it steps aside, its
-- clock waits, and it comes back after; an offer waits outside a Gate too. After WAITS seconds it's old news
WorkBoards.WAITS = 90
local function aside(offer: boolean): boolean
	local ch = Players.LocalPlayer.Character
	if ch and ((tonumber(ch:GetAttribute("CombatUntil")) or 0) > Workspace:GetServerTimeNow() or offer and ch:GetAttribute("Dungeon") ~= nil) then
		return true
	end
	return Notices.occupied("cutscene")
end
function WorkBoards.cardUp(): boolean
	return st.card ~= nil and st.card.Visible == true
end
Notices.busyWhen("card", WorkBoards.cardUp) -- (the game's small cards come down at the same place: one, then the other)

-- a card at the top middle. `buttons` (optional): { yes = "TAKE THE BOAT", no = "NOT NOW", onYes }
-- makes it an offer: it waits for an answer (or its time), and never acts by itself. `over` (in it): true once
-- it's no use any more, and it goes.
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
		local function button(name: string, text: string, style: string, order: number, fn: (() -> ())?)
			Kit.button({ name = name, text = text, style = style, size = UDim2.new(0.5, -4, 0, 44), textSize = 14, order = order, zIndex = card.ZIndex + 1, parent = row, onClick = function()
				if st.cardSerial == mine then
					card.Visible, st.answered = false, mine
				end
				if fn then
					task.spawn(fn)
				end
			end })
		end
		button("No", tostring(buttons.no or "NOT NOW"), if buttons.even then "primary" else "ghost", 1, buttons.onNo) -- (even: two real choices, not an offer and a no)
		if buttons.yes then
			button("Yes", tostring(buttons.yes), "primary", 2, buttons.onYes)
		end
	end
	-- (a tall phone: under your bars and the Gate's plate, whose clock is what it talks about)
	local view = st.gui.AbsoluteSize
	card.Position = if view.X > 0 and view.X < 700 then UDim2.new(0.5, 0, 0, math.max(188, view.Y * 0.2)) else UDim2.new(0.5, 0, 0.16, 0)
	card.Visible = not aside(buttons ~= nil)
	st.answered = nil
	task.spawn(function()
		local left, old = seconds, WorkBoards.WAITS
		while left > 0 and old > 0 and st.cardSerial == mine and st.answered ~= mine and not (buttons and buttons.over and buttons.over()) do
			local d = task.wait(0.25)
			old -= d
			if st.cardSerial == mine and st.answered ~= mine then
				card.Visible = not aside(buttons ~= nil)
				left -= if card.Visible then d else 0
			end
		end
		if st.cardSerial == mine then
			card.Visible = false
		end
	end)
end

-- ── the pages ──
-- (what a page shows is kept, UI/Kit's `kept`: the last good answer is there at once the next time)
local PAGE: { [string]: any } = {}

-- a press that asks the server for something: its words, and the page's newest view with it
local function act(action: string, payload: any, key: string?): any
	if not st.call then
		return nil
	end
	local res, why = Kit.good(st.call(action, payload))
	if not res then
		say(why or "That didn't go through. Try again.", "warning")
		return nil
	end
	if res.toast then
		say(res.toast, "good")
	end
	local p = PAGE[st.tab]
	if key and res[key] ~= nil and p and p.field == key and st.asking and st.w and st.w.frame.Parent then
		st.asking.set(res[key])
	end
	return res
end
-- (after a "no" the page may be out of date: it asks again)
local function press(action: string, payload: any, key: string?, after: ((any) -> ())?)
	return function()
		local res = act(action, payload, key)
		if res and after then
			after(res)
		elseif not res and st.asking and st.w and st.w.frame.Parent then
			st.asking.go()
		end
	end
end
local function shut()
	if st.w then
		st.w.close()
	end
end
local function plain(text: any): string
	local s = tostring(text or "")
	return if s == string.upper(s) then string.upper(string.sub(s, 1, 1)) .. string.lower(string.sub(s, 2)) else s
end
local function counter(): () -> number
	local n = 0
	return function()
		n += 1
		return n
	end
end
local function points(e: any): string
	return string.format("%s %s", Format.number(tonumber(e.pts) or 0), if e.pts == 1 then "point" else "points")
end
local function ranking(list: any, at: () -> number, rows: any)
	for i, e in rows or {} do
		Kit.row({ parent = list, name = "Place_" .. i, order = at(), title = string.format("%d.  %s", e.place or i, tostring(e.name)), sub = if e.squad then "A squad" else nil, value = points(e), valueWidth = 100, valueColor = if e.me then C.accentHi else nil, selected = e.me })
	end
end

PAGE.JOBS = { field = "workBoard", shape = "cards", ask = function()
	local res, why = Kit.good(st.call("hwWork", { op = "view" }))
	return res and res.workBoard, why
end, draw = function(list: any, v: any)
	local at = counter()
	local mine = type(v.active) == "table" and v.active or nil
	-- who you are to the Association, and how far the next name is
	Kit.deals(list, at(), { {
		id = "Standing", icon = "act.medal", tint = C.money, title = tostring(v.licence),
		line = if v.nextAt then string.format("%s. %d more reputation makes you %s.", tostring(v.tier), math.max(1, v.nextAt - (v.rep or 0)), tostring(v.nextName)) else string.format("%s. There is no higher name.", tostring(v.tier)),
		bar = { if v.nextAt then math.clamp((v.rep or 0) / math.max(1, v.nextAt), 0, 1) else 1, if v.nextAt then string.format("%d of %d", v.rep or 0, v.nextAt) else tostring(v.rep or 0), C.money },
	} }, { cols = 1 })
	if mine then
		Kit.section(list, "Your job", at())
		Kit.deals(list, at(), { {
			id = "Mine", icon = JOB[mine.kind] or "tab.work", tint = Theme.rankColor(mine.rank), ring = C.accent, title = plain(mine.title), line = tostring(mine.note or mine.line),
			bar = { (mine.progress or 0) / math.max(1, mine.of or 1), string.format("%d of %d", mine.progress or 0, mine.of or 1) },
			buttons = { { "Drop it", press("hwWork", { op = "drop" }, "workBoard"), "ghost", nil, "Drop" } },
		} }, { cols = 1 })
	end
	Kit.section(list, "Jobs", at(), string.format("New ones in %d min", math.max(1, math.ceil((v.refresh or 0) / 60))))
	local jobs, first = {}, mine == nil
	for i, m in v.missions or {} do
		local able = not m.done and not m.locked
		table.insert(jobs, {
			id = "Job" .. i, icon = JOB[m.kind] or "tab.work", tint = Theme.rankColor(m.rank), title = tostring(m.name), line = tostring(m.line), dim = m.done or m.locked,
			tag = { (LETTERS[m.rank] or "?") .. "-rank", Theme.rankColor(m.rank) },
			facts = { { Money.say(m.pay or 0), C.money }, { string.format("+%d reputation", m.rep or 0) } },
			buttons = if able then { { "Take it", press("hwWork", { op = "take", id = m.id }, "workBoard"), if first then "primary" else "secondary", nil, "Take" } } else nil,
			state = if m.done then "Done" elseif m.locked then tostring(m.why or "Locked") else nil,
		})
		if able then
			first = false
		end
	end
	if #jobs > 0 then
		Kit.deals(list, at(), jobs)
	else
		Kit.empty(list, "New jobs are put up here every hour: monsters to beat, crystals to carry, people to guard. Until then, a Gate pays too.", at(), "gate")
	end
	Kit.section(list, "License exams", at())
	local exams = {}
	for i, e in v.exams or {} do
		table.insert(exams, {
			id = "Exam" .. i, icon = "act.book", title = tostring(e.name), line = tostring(e.line), tag = if e.held then { "Yours", C.good } else nil,
			facts = if e.held then nil else { { Money.say(e.fee or 0), C.money }, { string.format("%d reputation", e.rep or 0) } },
			buttons = if e.ok and not e.held then { { "Take the exam", press("hwWork", { op = "exam", id = e.id }, "workBoard", shut), "secondary", nil, "Exam" } } else nil,
			state = if e.held or e.ok then nil else tostring(e.why or "Not yet"), dim = not e.held and not e.ok,
		})
	end
	Kit.deals(list, at(), exams)
	Kit.section(list, "Sponsors", at(), "One at a time")
	local brands = {}
	local SIGN = { brightcup = "act.coffee", ironlace = "act.run", skyline = "act.map", beacon = "act.tv", auric = "act.tool" }
	for i, sp in v.sponsors or {} do
		table.insert(brands, {
			id = "Sponsor" .. i, icon = SIGN[sp.id] or "tab.store", title = tostring(sp.name), line = tostring(sp.line), tag = if sp.mine then { "Yours", C.good } else nil,
			facts = { { string.format("+%d%% on every job", sp.stipend or 0), C.money } },
			buttons = if sp.ok and not sp.mine then { { "Sign", press("hwWork", { op = "sponsor", id = sp.id }, "workBoard"), "secondary", nil, "Sign" } } else nil,
			state = if sp.mine or sp.ok then nil else tostring(sp.why or "Not yet"), dim = not sp.mine and not sp.ok,
		})
	end
	Kit.deals(list, at(), brands)
	local h = v.hire or {}
	Kit.section(list, "Help", at())
	Kit.deals(list, at(), { {
		id = "Hire", icon = "tab.crew", title = "Hire a Hunter", line = "A Hunter of your rank fights beside you for 8 minutes.", tag = if h.on then { "With you", C.good } else nil,
		facts = if h.on then nil else { { Money.say(h.cost or 0), C.money } },
		buttons = if h.ok and not h.on then { { "Hire", press("hwWork", { op = "hire" }, "workBoard"), "secondary", nil, "Hire" } } else nil,
		state = if h.on or h.ok then nil else tostring(h.why or "Not yet"), dim = not h.on and not h.ok,
	} }, { cols = 1 })
end }

PAGE.HUNT = { field = "hunt", shape = "rows", ask = function()
	local res, why = Kit.good(st.call("hwHunt", { op = "view" }))
	return res and res.hunt, why
end, draw = function(list: any, v: any)
	local at = counter()
	if not v.posted then
		local left = if v.nextIn then string.format(" The next one is about %d min away.", math.max(1, math.ceil(v.nextIn / 60))) else ""
		Kit.empty(list, "Many Gates open at once, and the whole city fights." .. left, at(), "gate", "hunt")
		if type(v.last) == "table" then
			Kit.section(list, "The last hunt", at(), if v.last.outcome == "won" then "Won" else "Called off")
			ranking(list, at, v.last.ranking)
		end
		return
	end
	local waits = v.state == "posted"
	local facts = { { string.format("%d %s", v.signed or 0, if v.signed == 1 then "Hunter" else "Hunters") }, { string.format("%d %s", #(v.squads or {}), if #(v.squads or {}) == 1 then "squad" else "squads") } }
	if waits then
		table.insert(facts, 1, { string.format("Starts in %d s", v.startsIn or 0), C.money })
	end
	local _, hand = Kit.deals(list, at(), { {
		id = "Hunt", icon = "misc.skull", tint = Theme.rankColor(v.rank), ring = if v.mine then C.accent else nil, title = "The Big Hunt", tag = { (LETTERS[v.rank] or "?") .. "-rank", Theme.rankColor(v.rank) },
		line = tostring(if waits then v.line else v.goal or v.line), facts = facts,
		buttons = { if v.mine then { "Leave", press("hwHunt", { op = "leave" }, "hunt"), "ghost", nil, "Leave" } else { "Sign up", press("hwHunt", { op = "join" }, "hunt"), "primary", nil, "SignUp" } },
	} }, { cols = 1 })
	-- (the seconds till it starts run down)
	local card = hand.Hunt and hand.Hunt.frame
	local strip = waits and card and card:FindFirstChild("Facts")
	local clock = strip and strip:FindFirstChild("Fact1")
	if clock then
		local by = os.clock() + (v.startsIn or 0)
		task.spawn(function()
			while clock.Parent do
				clock.Text = string.upper(string.format("Starts in %d s", math.max(0, math.ceil(by - os.clock()))))
				task.wait(0.5)
			end
		end)
	end
	Kit.note(list, if v.mine then "You are signed up. Be in the city when it starts. " .. tostring(v.loot or "") else "Sign up and you are on the list at every hunt Gate. " .. tostring(v.loot or ""), at())
	if #(v.gates or {}) > 0 then
		Kit.section(list, "Its Gates", at())
		for i, g in v.gates do
			Kit.row({ parent = list, name = "Gate_" .. i, order = at(), title = tostring(g.label), sub = if g.cleared then "Cleared by " .. tostring(g.by) else nil, value = if g.cleared then "Cleared" else "Open", valueColor = if g.cleared then C.good else C.accentHi })
		end
	end
	if #(v.squads or {}) > 0 then
		Kit.section(list, "Squads", at())
		for i, sq in v.squads do
			Kit.row({ parent = list, name = "Squad_" .. i, order = at(), title = tostring(sq.name), sub = string.format("%d Hunters", sq.n or 0), value = (LETTERS[sq.rank] or "?") .. "-rank", valueColor = Theme.rankColor(sq.rank) })
		end
	end
	if #(v.ranking or {}) > 0 then
		Kit.section(list, "Ranking", at())
		ranking(list, at, v.ranking)
	end
end }

PAGE.TRAVEL = { field = "travel", shape = "cards", ask = function()
	local res, why = Kit.good(st.call("hwWorldTravel", { list = true }))
	return res and res.travel, why
end, draw = function(list: any, v: any)
	local at = counter()
	Kit.note(list, string.format("You are in %s.%s", tostring(v.where), if (v.wait or 0) > 0 then string.format(" The next departure is in %d seconds.", v.wait) else ""), at())
	-- (where you can go first, each a card; then what isn't open, one card a country. It was forty
	-- cards that all said "Not open yet", with the one you could take somewhere among them)
	local go, later, countries = {}, {}, {}
	for i, c in v.cities or {} do
		local open = c.mode == "local" or c.mode == "place"
		if open or c.mode == "here" or c.special then
			table.insert(go, {
				id = "City" .. i, icon = if c.special then "act.flag" else "act.map", tint = if c.special then RED else C.accent, title = tostring(c.name), line = if c.line and c.line ~= "" then tostring(c.line) else tostring(c.countryName),
				tag = if c.mode == "here" then { "You are here", C.good } else nil, dim = not open and c.mode ~= "here",
				facts = if open then { { if (c.fare or 0) > 0 then Money.say(c.fare) else "Free", C.money } } else nil,
				buttons = if open then { { "Go", press("hwWorldTravel", { to = c.id }, nil, shut), "secondary", nil, "Go" } } else nil,
				state = if open or c.mode == "here" then nil else "Not open yet",
			})
		else
			local k = tostring(c.countryName)
			if not countries[k] then
				countries[k] = {}
				table.insert(later, { id = k, icon = "act.map", title = k, names = countries[k] })
			end
			table.insert(countries[k], tostring(c.name))
		end
	end
	-- (open before closed, the server's own order within each)
	local rank = {}
	for i, it in go do
		rank[it] = i + (if it.buttons then 0 elseif it.tag then 1000 else 2000)
	end
	table.sort(go, function(a, b)
		return rank[a] < rank[b]
	end)
	if #go > 0 then
		Kit.section(list, "Where you can go", at())
		Kit.deals(list, at(), go)
	end
	if #later > 0 then
		for _, it in later do
			it.line = table.concat(it.names, ", ")
		end
		Kit.section(list, "Not open yet", at(), "More cities are coming")
		Kit.deals(list, at(), later, { quiet = true })
	end
end }

PAGE.FRIENDS = { field = "friends", shape = "rows", ask = function()
	local ids, names = {}, {}
	pcall(function()
		for _, f in Players.LocalPlayer:GetFriendsOnline(50) do
			table.insert(ids, f.VisitorId)
			names[f.VisitorId] = f.DisplayName or f.UserName
		end
	end)
	local res, why = Kit.good(st.call("hwFriends", { ids = ids }))
	if not res then
		return nil, why
	end
	for _, f in res.friends or {} do
		f.name = f.name or names[f.userId]
	end
	return res.friends or {}
end, draw = function(list: any, v: any)
	local at = counter()
	for i, f in v do
		local name = tostring(f.name or "A friend")
		Kit.row({ parent = list, name = "Friend_" .. i, order = at(), height = 60, icon = Kit.who({ id = f.userId, name = name, size = 40, ring = if f.here then C.good else nil }), title = name, sub = tostring(f.note or ""), value = if f.canJoin then "Join" else nil, valueColor = C.accentHi, onClick = if f.canJoin then press("hwJoinFriend", { userId = f.userId }, nil, shut) else nil })
	end
	if #v == 0 then
		Kit.empty(list, "Friends and teammates who are playing show here, with a way to them.", at(), "invite", "online")
	end
end }

PAGE.CRYSTALS = { field = "workBoard", shape = "tiles", ask = PAGE.JOBS.ask, draw = function(list: any, v: any)
	local at = counter()
	local ch = Players.LocalPlayer.Character
	local n = tonumber(ch and ch:GetAttribute("Crystals")) or tonumber(v.crystals) or 0
	Kit.tiles(list, at(), { { "cur.lunacy", Format.number(n), if n == 1 then "Forge crystal in your bag" else "Forge crystals in your bag", Theme.tint.blue } }, 1)
	Kit.section(list, "What they are", at())
	for i, l in v.crystalHelp or {} do
		Kit.row({ parent = list, name = "Help_" .. i, order = at(), plain = true, icon = Emblem.make(({ "misc.skull", "cur.ahn", "slot.weapon", "act.key" })[i] or "misc.star", 20, C.sub), title = tostring(l) })
	end
	Kit.section(list, "Where to use them", at())
	Kit.note(list, "At the weaponsmith's Forge on Market Street, or at the forge bench in your home. Mining runs give the most.", at())
	Kit.button({ name = "ToForge", text = "Show me the Forge", plain = true, style = "primary", size = UDim2.new(1, 0, 0, 44), textSize = 14, order = at(), zIndex = list.ZIndex + 1, parent = list, onClick = function()
		local ok, way = pcall(function()
			return (require(script.Parent:WaitForChild("HunterLive")) :: any).route
		end)
		if ok and way then
			shut()
			way("Forge")
		end
	end })
end }

local function window(): any
	ensure()
	if st.w and st.w.frame.Parent then
		return st.w
	end
	local w: any
	w = Kit.window({ parent = st.gui, name = "WorkBoards", title = "Hunter work", page = true, zIndex = 40, onClose = function()
		if st.w == w then
			st.w, st.asking = nil, nil
		end
	end })
	st.w = w
	st.setTab = w.tabs(TABS, function(id)
		WorkBoards.show(id, true)
	end, st.tab)
	return w
end

-- a tab: what is known at once, the newest right after it. fetch = false: only what is known
-- (nothing is: it asks)
function WorkBoards.show(tab: string, fetch: boolean?)
	local p = PAGE[tab]
	if not p then
		return
	end
	local w = window()
	st.tab = tab
	st.setTab(tab)
	w.clear()
	local asking: any
	asking = Kit.ask({
		parent = w.body, shape = p.shape, key = "work/" .. p.field, go = false,
		closed = function()
			return st.asking ~= asking or not w.frame.Parent
		end,
		ask = p.ask,
		show = function(data)
			local was = w.body.CanvasPosition
			w.clear()
			p.draw(w.body, data)
			w.body.CanvasPosition = was -- (the page stays where it was when its newest comes)
		end,
	})
	st.asking = asking
	local known = if fetch == false then Kit.recall("work/" .. p.field) else nil
	if known ~= nil then
		asking.set(known)
	else
		asking.go()
	end
end

function WorkBoards.open(call: any, tab: string?)
	st.call = call or st.call
	if st.w and st.w.frame.Parent and (tab == nil or tab == st.tab) then
		st.w.close()
		return
	end
	WorkBoards.show(tab or st.tab or "JOBS", true)
end

-- (the server sent a page's newest: it is kept, and shown if that page is the open one or it says so)
local function came(tab: string, view: any, open: boolean?)
	local data = Kit.good(view)
	if not data then
		return
	end
	Kit.keep("work/" .. PAGE[tab].field, data)
	local up = st.w ~= nil and st.w.frame.Parent ~= nil
	if open and not (up and st.tab == tab) then
		WorkBoards.show(tab, false)
	elseif up and st.asking and PAGE[st.tab].field == PAGE[tab].field then
		st.asking.set(data)
	end
end

local function rankingLines(rows: any): { string }
	local out = {}
	for i, e in rows or {} do
		if i <= 5 then
			table.insert(out, string.format("%d.  %s, %s", e.place or i, tostring(e.name), points(e)))
		end
	end
	return out
end

-- THE WAY THROUGH A GATE: dark, one line, a light that breathes, till the other side is there (server/HunterLive/
-- Dungeon's D.slow). It goes by itself should the word that it's over never come
local function gateWait(on: boolean)
	st.waitTurn = (st.waitTurn or 0) + 1
	local turn = st.waitTurn
	local Tween = game:GetService("TweenService")
	local function to(o: any, time: number, goal: any, again: boolean?)
		Tween:Create(o, if again then TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) else TweenInfo.new(time), goal):Play()
	end
	local w = st.wait
	if on then
		if not (w and w.cover.Parent) then
			w = {}
			w.cover = make("Frame", { Name = "GateWait", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(5, 7, 16), BackgroundTransparency = 1, ZIndex = 40 }, ensure())
			w.line = make("TextLabel", { Name = "Words", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.72, -10), Size = UDim2.new(1, -40, 0, 30), BackgroundTransparency = 1, Text = "STEPPING THROUGH THE GATE", TextColor3 = C.text, TextTransparency = 1, TextSize = 20, FontFace = F.display, ZIndex = 41 }, w.cover)
			w.glow = make("Frame", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromOffset(60, 2), BackgroundColor3 = Color3.fromRGB(110, 170, 255), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 41 }, w.cover)
			-- (the Gate itself: rings of light that turn against each other round a dark heart)
			w.rings = {}
			for i, ring in { { 230, 5, 7, 0 }, { 176, 3, -5, 130 }, { 128, 2, 3.4, 250 } } do
				local f = make("Frame", { Name = "Ring" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(ring[1], ring[1]), BackgroundColor3 = Color3.fromRGB(16, 34, 84), BackgroundTransparency = 1, ZIndex = 41 }, w.cover)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
				local s = make("UIStroke", { Thickness = ring[2], Color = Color3.new(1, 1, 1), Transparency = 1 }, f)
				local g = make("UIGradient", {
					Color = ColorSequence.new(Color3.fromRGB(205, 232, 255), Color3.fromRGB(52, 112, 255)),
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.35), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 1) }),
					Rotation = ring[4],
				}, s)
				w.rings[i] = { f = f, s = s, g = g, turn = ring[3], from = ring[4], size = ring[1] }
			end
			st.wait = w
		end
		w.cover.Visible = true
		to(w.cover, 0.35, { BackgroundTransparency = 0.06 })
		to(w.line, 0.35, { TextTransparency = 0 })
		w.glow.BackgroundTransparency = 0.1
		w.glow.Size = UDim2.fromOffset(60, 2)
		to(w.glow, 0.9, { Size = UDim2.fromOffset(240, 2) }, true)
		for i, o in w.rings do
			o.f.Size = UDim2.fromOffset(o.size, o.size)
			o.g.Rotation = o.from
			to(o.s, 0.35, { Transparency = 0 })
			to(o.f, 0.35, { BackgroundTransparency = 0.82 - i * 0.06 })
			Tween:Create(o.g, TweenInfo.new(math.abs(o.turn), Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = o.from + (if o.turn > 0 then 360 else -360) }):Play()
		end
		task.delay(45, function()
			if st.waitTurn == turn then
				gateWait(false)
			end
		end)
	elseif w and w.cover.Parent then
		to(w.cover, 0.5, { BackgroundTransparency = 1 })
		to(w.line, 0.25, { TextTransparency = 1 })
		to(w.glow, 0.25, { BackgroundTransparency = 1, Size = UDim2.fromOffset(240, 2) })
		for _, o in w.rings do -- (it opens over you as you come through)
			to(o.f, 0.45, { Size = UDim2.fromOffset(o.size * 3.2, o.size * 3.2), BackgroundTransparency = 1 })
			to(o.s, 0.45, { Transparency = 1 })
			to(o.g, 0.5, { Rotation = o.g.Rotation })
		end
		task.delay(0.5, function()
			if st.waitTurn == turn then
				w.cover.Visible = false
			end
		end)
	end
end

function WorkBoards.on(d: any, call: any)
	if type(d) ~= "table" then
		return
	end
	st.call = call or st.call
	if d.workBoard ~= nil then
		came("JOBS", d.workBoard, d.open)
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
		local was, h = st.hunt, d.bigHunt
		st.hunt = h
		came("HUNT", h, d.open)
		if not d.open and not (st.w and st.w.frame.Parent and st.tab == "HUNT") and type(h) == "table" and h.posted and h.state == "posted" and not (type(was) == "table" and was.id == h.id) then
			showCard("A Big Hunt is called", { tostring(h.line), "Everyone can come." }, RED, 14, { yes = "SEE IT", no = "NOT NOW", onYes = function()
				WorkBoards.show("HUNT", true)
			end })
		end
	end
	if type(d.bigHuntEnd) == "table" then
		local e = d.bigHuntEnd
		local lines = rankingLines(e.ranking)
		table.insert(lines, 1, if e.outcome == "won" then "The Hunt boss fell. The ranking:" else "The hunt was called off. The ranking:")
		if e.loot then
			table.insert(lines, (if e.outcome == "won" then "Your top loot: " else "You brought home: ") .. tostring(e.loot))
		end
		showCard("The Big Hunt is over", lines, if e.outcome == "won" then GOLD else RED, 12)
	end
	if d.worldTravel ~= nil then
		came("TRAVEL", d.worldTravel, d.open)
	end
	if d.gateWait ~= nil then
		gateWait(d.gateWait == true)
	end
	if type(d.redGate) == "table" then
		local lines = {}
		for _, r in d.redGate.rules or {} do
			table.insert(lines, tostring(r))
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
			-- (on an island already, by the ferry or with the crew: "TAKE THE BOAT" hung over the queen's fight)
			over = function()
				local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				return root ~= nil and root.Position.X < -2750 and root.Position.Z > 1100
			end,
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
	-- (on the way to an island: where to land. Two places, two buttons)
	if type(d.arcPick) == "table" and type(d.arcPick.of) == "table" and #d.arcPick.of >= 2 then
		local a = d.arcPick
		local function pick(o: any)
			return function()
				local res = act("hwArcPick", { id = o.id }, "arc")
				if type(res) == "table" and res.ok == false and res.error then
					say(tostring(res.error), "warning")
				end
			end
		end
		local one, two = a.of[1], a.of[2]
		showCard(tostring(a.title), { string.format("%s: %s", tostring(one.name), tostring(one.line)), string.format("%s: %s", tostring(two.name), tostring(two.line)) }, C.text, math.max(5, tonumber(a.left) or 30), {
			even = true, no = tostring(one.name), yes = tostring(two.name), onNo = pick(one), onYes = pick(two),
		})
		st.picking = st.cardSerial
	elseif d.arcPick == false and st.picking ~= nil and st.picking == st.cardSerial then
		st.card.Visible, st.answered = false, st.cardSerial -- (she has landed)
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
			table.insert(lines, "Your top loot: " .. tostring(e.loot))
		end
		showCard(tostring(e.title) .. ": OVER", lines, if e.outcome == "won" then GOLD else RED, 12)
	end
	if type(d.cityMark) == "table" then
		local m = d.cityMark
		say(string.format("%s  A marker stands there now. %d street%s wrecked in %s.", string.gsub(tostring(m.text), "\n", " "), m.wrecks or 0, if m.wrecks == 1 then "" else "s", tostring(m.district)), if m.won then "good" else "warning")
	end
end

return WorkBoards
