--[[
	THE GUILD SHEET (BitLeveling): your guild, and every guild there is. The rules are
	Games/BitLeveling/Guilds.luau's; server/HunterLive/GateAccess answers (gdView, gdApply,
	gdLeave).

		GuildSheet.open(gui, call, { tab? = "mine" | "directory" | "own", apply, toast, openAlerts,
		                             openAuction, crest })
		GuildSheet.close()

	MY GUILD: its crest, name, tier and words; the five ranks inside it (Recruit, Member, Strike
	Team, Officer, Vice Master) with yours lit and your career title; favour and loyalty; your
	pay; whether you're on the strike list; the Gates it holds near you this year and how each
	went; the members you've met; its master, its officers, its headquarters and its history;
	LEAVE (pressed twice). Not in one: what's open to you, and the directory.
	DIRECTORY: a wall of crests, every guild there is (about 120), laid out as the pyramid it
	is: a handful of TOP guilds (the only ones with S-rank Hunters on their books, and none of
	those in Korea), the MAJOR ones, the MID-SIZE, and the many SMALL ones. Filters by tier and by
	where (your city, the country, abroad). Each crest carries its grade (its strongest Hunter's
	rank), its tier's colour, YOURS, and how many of its people you know. A crest opens the
	guild's PAGE: its crest large, its master (their R6 figure) and officers, the people you know
	there, its Gates you've seen, its rivals (their crests: open them), its reputation over the
	years, its story and hall, what it takes to get in, and APPLY (a test Gate or an interview
	card comes up), or why you can't yet.
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local GuildUi = require(script.Parent:WaitForChild("GuildUi"))
local GuildPage = require(script.Parent:WaitForChild("GuildPage"))
local GuildFound = require(script.Parent:WaitForChild("GuildFound"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Format = require(script.Parent:WaitForChild("Format"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local GuildSheet = {}

local open: Frame? = nil
local TIER_COLORS = {
	small = Theme.tint.green,
	mid = Theme.tint.blue,
	major = Theme.tint.violet,
	top = Theme.tint.gold,
}
local TIERS = { { "top", "TOP GUILDS" }, { "major", "MAJOR GUILDS" }, { "mid", "MID-SIZE GUILDS" }, { "small", "SMALL GUILDS" } }
local WHERE = { { "all", "EVERYWHERE" }, { "here", "YOUR CITY" }, { "country", "THE COUNTRY" }, { "abroad", "ABROAD" } }
local OUTCOMES = {
	cleared = "cleared", break_contained = "broke, contained", break_spread = "broke and spread", zone_lost = "the area was lost",
	red_survivors = "turned red, survivors", red_lost = "turned red, nobody came out", double_survivors = "a Double Dungeon, survivors",
	double_lost = "a Double Dungeon",
}

local function capital(text: any): string
	local s = tostring(text)
	return string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
end

function GuildSheet.close()
	if open then
		open:Destroy()
		open = nil
	end
end

function GuildSheet.isOpen(): boolean
	return open ~= nil
end

function GuildSheet.open(gui: Instance, call: (string, any?) -> any, opts: any?)
	GuildSheet.close()
	opts = opts or {}
	local m = HunterUi.modal(gui, { name = "GuildSheet", title = "Guilds", color = Theme.tint.silver, maxSize = Vector2.new(980, 760), zIndex = 20, onClose = GuildSheet.close })
	local frame, sub, body = m.frame, m.sub, m.body
	open = frame
	local narrow = false
	pcall(function()
		narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
	end)
	local filter = { tier = "all", where = "all", ready = false, open = false }
	local paged: string? = nil -- the guild whose PAGE is open (from the directory)
	local view: any = opts.view
	local current: () -> () = function() end
	local asking: any = nil
	local leaveArmed = false

	local function clear()
		for _, c in body:GetChildren() do
			if not (c:IsA("UIListLayout") or c:IsA("UIPadding")) then
				c:Destroy()
			end
		end
	end
	local function note(text: string, order: number?)
		Kit.text({ Name = "Note", Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = order or 1, Parent = body })
	end
	local function header()
		if not view then
			sub.Text = "Start a life to see the guilds."
			return
		end
		local g = view.guild
		if g then
			sub.Text = string.format('<font color="#%s"><b>%s</b></font> · %s · %s', GuildUi.rgb(g.color, C.accent):ToHex(), capital(g.name), g.tierName, g.rankName)
		else
			sub.Text = (if view.rank then string.format("%s-rank Hunter · no guild", view.rank) else "Not a Hunter") .. (if view.applying then " · applying to " .. view.applying else "")
		end
	end
	local function apply(res: any)
		if not res then
			return
		end
		if opts.apply then
			opts.apply(res)
		end
		if res.guilds then
			view = res.guilds
			header()
		end
	end

	-- a section title
	local function section(text: string, order: number)
		Kit.caps({ Name = "Section", Text = text, TextSize = 12, FontFace = F.display, TextColor3 = C.sub, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 22), Parent = body })
	end

	local function byId(id: string): any?
		for _, g in (view and view.directory) or {} do
			if g.id == id then
				return g
			end
		end
		return nil
	end
	-- (where its hall is, and the streets it looks after)
	local function where(def: any): string
		local P = GuildPage.People()
		local d = P and P.byId[def.id]
		local turf = d and P.turf(d)
		return "Its hall: " .. tostring(def.hq) .. (if turf then "\nIts streets: " .. P.STREET_NAMES[turf] else "")
	end
	-- (in the city: the line on the ground to its door)
	local function way(parent: Instance, page: any, order: number)
		if opts.route and page and page.hall then
			local b = Kit.button({ text = "SHOW ME ITS HALL", style = "secondary", size = UDim2.new(1, 0, 0, 44), order = order, parent = parent, onClick = function()
				GuildSheet.close()
				opts.route(page.hall)
			end })
			b.Name = "HallWay"
		end
	end
	local showPage: (id: string) -> ()
	local showMine: () -> ()
	showMine = function()
		clear()
		leaveArmed = false
		if not view then
			return
		end
		local g = view.guild
		if not g then
			Kit.empty(body, if view.applying then "You applied to " .. tostring(view.applying) .. ". Watch for a test or an interview." elseif view.rank then "A guild is a team of Hunters. Pick a logo to see what it pays and what it asks." else "A guild is a team of Hunters. You can look around now, and join with a license.", 1, { "Look at guilds", function()
				m.setTab("directory")
				current = GuildSheet._dir
				current()
			end }, "guild")
			return
		end
		local color = GuildUi.rgb(g.color, C.accent)
		-- the guild
		local _, words = GuildUi.entry(body, 1, color, 64, function(slot)
			GuildUi.crest(g, 64).Parent = slot
		end)
		Kit.text({ Text = capital(g.name), FontFace = F.title, TextSize = 22, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.25), LayoutOrder = 1, Parent = words })
		local tags = GuildUi.buttonRow(words, 2)
		GuildUi.pill(tags, g.tierName, TIER_COLORS[g.tier] or C.accent, 1)
		GuildUi.pill(tags, GuildPage.city(g), C.sub, 2)
		GuildUi.pill(tags, string.format("%d members", g.members or 0), C.sub, 3)
		Kit.text({ Text = '"' .. tostring(g.motto) .. '"', FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, Parent = words })
		-- your place in it
		section("Its people", 1.1)
		GuildPage.people(body, GuildUi.static(g.id), 1.2, { narrow = narrow, known = g.people })
		section("Your place in it", 2)
		GuildPage.steps(body, g, 3, { narrow = narrow, color = color, ask = function()
			local ok, res = pcall(call, "gdRise")
			if not ok or not res or not res.ok then
				if opts.toast then
					opts.toast((ok and res and res.error) or "That didn't work. Try again.")
				end
				return
			end
			apply(res)
			if open == frame then
				showMine()
			end
		end })
		local info = HunterUi.row(body, 4, nil)
		Kit.padding(10, 12, 10, 12).Parent = info
		Kit.list(6).Parent = info
		Kit.text({ Text = string.format("Your title: <b>%s</b> · pay %s a year · joined in Gate Year %s", tostring(g.title or g.rankName), Format.money(g.salary or 0), tostring(g.joined or "?")), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, Parent = info })
		Kit.text({ Text = if g.strike then "You are on the raid team. Check Alerts for Gates your guild can enter." else "Want to raid? Reach Strike Team rank, or earn favor and ask for a spot.", FontFace = F.uiMedium, TextSize = 12, TextColor3 = if g.strike then GuildUi.GREEN else GuildUi.AMBER, LayoutOrder = 2, Parent = info })
		for i, b in { { "FAVOUR", g.favour or 0, color }, { "LOYALTY", g.loyalty or 0, Theme.tint.green } } do
			local line = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 2 + i, Parent = info })
			Kit.caps({ Text = b[1], Size = UDim2.new(0, 70, 1, 0), TextSize = 12, Parent = line })
			HunterUi.bar(line, { value = b[2] / 100, color = b[3], height = 8, size = UDim2.new(1, -110, 0, 8), position = UDim2.new(0, 72, 0.5, -4) })
			new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 34, 1, 0), Text = tostring(b[2]), TextXAlignment = Enum.TextXAlignment.Right, FontFace = F.display, TextSize = 12, TextColor3 = C.text, Parent = line })
		end
		-- its Gates near you
		section("Its Gates near you this year", 5)
		if #(g.gates or {}) == 0 then
			note("The Gates it buys near you go here. You get an alert when it does.", 6)
		else
			for i, gt in g.gates do
				local _, w = GuildUi.entry(body, 5 + i / 100, nil, 30, function(slot)
					HunterUi.gateBadge(gt.rank or 1, if gt.kind == "red" or gt.kind == "double" then gt.kind else nil, 30).Parent = slot
				end)
				Kit.text({ Text = string.format("%s, %s", tostring(gt.place), tostring(gt.city)), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, Parent = w })
				Kit.text({ Text = "Raided by " .. g.short .. ": " .. (OUTCOMES[gt.outcome or ""] or tostring(gt.outcome or "?")), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, Parent = w })
			end
		end
		section("What it has done", 7.2)
		if g.page then
			GuildPage.record(body, g.page, 7.3, color, narrow)
			way(body, g.page, 7.4)
			GuildPage.ties(body, g.page, 8, byId, function(id)
				m.setTab("directory")
				showPage(id)
			end)
		end
		-- its story
		section("Its story", 9)
		local story = HunterUi.row(body, 10, nil)
		Kit.padding(10, 12, 10, 12).Parent = story
		Kit.list(6).Parent = story
		Kit.text({ Text = tostring(g.history), FontFace = F.ui, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, Parent = story })
		Kit.text({ Text = where(g), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, Parent = story })
		Kit.text({ Text = "Good at: " .. table.concat(g.specialty or {}, ", "), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, Parent = story })
		local row = GuildUi.buttonRow(body, 11)
		if opts.openAlerts then
			GuildUi.button(row, "Hunter app", "secondary", 1, function()
				GuildSheet.close()
				opts.openAlerts()
			end)
		end
		if opts.openAuction then
			GuildUi.button(row, "Auction board", "secondary", 2, function()
				GuildSheet.close()
				opts.openAuction("city")
			end)
		end
		if opts.route then
			-- (its wars are fought in the city)
			GuildUi.button(row, "Guild war", "secondary", 3, function()
				GuildSheet.close();
				(require(script.Parent:WaitForChild("GuildWar")) :: any).open(gui, call, opts.toast or function() end)
			end)
		end
		local leave
		leave = GuildUi.button(row, "Leave the guild", "ghost", 4, function()
			if not leaveArmed then
				leaveArmed = true
				leave.Text = "PRESS AGAIN TO LEAVE"
				return
			end
			task.spawn(function()
				local res = call("gdLeave")
				if res then
					apply(res)
					showMine()
				end
			end)
		end)
	end

	-- YOUR OWN: what founding one asks for, how far you are, and the button (UI/GuildFound)
	local function showOwn()
		clear()
		if not view then
			return
		end
		GuildFound.draw(body, 1, view.own, {
			call = call, apply = apply, toast = opts.toast, gui = gui, close = GuildSheet.close, inCity = opts.route ~= nil, goCity = opts.goCity, house = opts.house,
			done = function()
				GuildSheet.open(gui, call, opts)
			end,
		})
	end
	-- (the way there, at the top of the pages of everybody else's)
	local function ownRow(order: number)
		if view and view.own and not view.own.on then
			local row = Kit.row({ parent = body, order = order, height = 56, icon = "act.flag", title = "Make your own guild", sub = GuildFound.line(view.own), open = true, selected = GuildFound.ready(view.own), onClick = function()
				m.setTab("own")
				current = showOwn
				showOwn()
			end })
			row.Name = "OwnRow"
		end
	end

	local function chip(parent: Instance, name: string, text: string, on: boolean, color: Color3, order: number, onClick: () -> ())
		local b = new("TextButton", {
			Name = name,
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, if Kit.thumb() >= 44 then 44 else 28),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = (Kit.pickFace(on)),
			Text = text,
			TextColor3 = select(2, Kit.pickFace(on)),
			FontFace = F.display,
			TextSize = 12,
			LayoutOrder = order,
			Parent = parent,
		}, { Kit.round(), Kit.padding(0, 10, 0, 10), Kit.stroke(C.accent, 1, if on then 0.3 else 1) })
		Motion.attach(b, { sound = "confirm" })
		b.Activated:Connect(function()
			Motion.run(b, onClick)
		end)
		return b
	end
	local function chipRow(order: number): Frame
		local row = new("Frame", { Name = "Chips", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = body })
		local l = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = row })
		pcall(function()
			(l :: any).Wraps = true
		end)
		return row
	end
	-- a crest on the wall: the crest, its short name, its grade, its tier's colour
	local function tile(parent: Instance, g: any, order: number)
		local color = GuildUi.rgb(g.color, C.accent)
		local tierC = TIER_COLORS[g.tier] or C.sub
		local t = new("TextButton", {
			Name = "Guild_" .. tostring(g.id),
			AutoButtonColor = false,
			Text = "",
			BackgroundColor3 = if g.mine then color:Lerp(C.panel, 0.7) else C.panelHi,
			LayoutOrder = order,
			Parent = parent,
		}, {
			Kit.corner(10),
			Kit.stroke(if g.mine then color else tierC, if g.tier == "top" or g.mine then 1.5 else 1, if g.tier == "top" or g.mine then 0.1 else 0.6),
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Theme.tint.sub) }),
		})
		Motion.attach(t :: any, { sound = "confirm" })
		t.Activated:Connect(function()
			Motion.run(t, function()
				showPage(g.id)
			end)
		end)
		local cs = if narrow then 46 else 58
		local cr = GuildUi.crest(g, cs)
		cr.AnchorPoint = Vector2.new(0.5, 0)
		cr.Position = UDim2.new(0.5, 0, 0, 10)
		cr.Parent = t
		local badge = HunterUi.rankBadge(g.grade or 1, if narrow then 20 else 24)
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, -4, 0, 4)
		badge.Parent = t
		new("TextLabel", { Name = "Short", BackgroundTransparency = 1, Position = UDim2.new(0, 4, 0, cs + 14), Size = UDim2.new(1, -8, 0, 16), Text = tostring(g.short or g.name), TextScaled = true, FontFace = F.uiBold, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.45), Parent = t }, { new("UITextSizeConstraint", { MaxTextSize = 13 }) })
		-- (its place in the world and where it is: the streets it looks after, or its city)
		local at = GuildPage.streets(g) or GuildPage.city(g)
		new("TextLabel", { Name = "Line", BackgroundTransparency = 1, Position = UDim2.new(0, 4, 0, cs + 31), Size = UDim2.new(1, -8, 0, 28), Text = (if g.place then "No. " .. g.place .. " · " else "") .. string.gsub(string.gsub(at, "^[Tt]he ", ""), "^%l", string.upper), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, Parent = t })
		-- (what it is to you, in a word: only when there is one)
		local word, tone = nil, C.faint
		if g.mine then
			word, tone = "Yours", color
		elseif g.tie == "rival" then
			word, tone = "Rival", Theme.tint.red
		elseif g.tie == "friend" then
			word, tone = "Friend", GuildUi.GREEN
		elseif g.canApply then
			word, tone = "Can apply", C.accentHi
		elseif g.known and #g.known > 0 then
			word, tone = string.format("%d you know", #g.known), GuildUi.GREEN
		elseif (g.sRanks or 0) > 0 then
			-- (how strong it is, in words: a red "2×S" in the corner said nothing to anybody)
			word, tone = string.format("%d S-rank%s", g.sRanks, if narrow then "" elseif g.sRanks == 1 then " Hunter" else " Hunters"), Theme.rankColor(6)
		elseif view and not view.guild and (g.entry or "") ~= "" then
			-- (what it asks of you, so the foot of its card isn't bare)
			word = "Needs " .. (string.match(g.entry, "^[^·]+") or g.entry)
		end
		if word then
			new("TextLabel", { Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -6), Size = UDim2.new(1, -8, 0, 16), Text = string.upper(word), FontFace = F.display, TextSize = 12, TextColor3 = tone, Parent = t })
		end
		return t
	end

	local function showDirectory()
		clear()
		paged = nil
		if not view then
			return
		end
		local dir = view.directory or {}
		-- the pyramid, counted
		local counts = { top = 0, major = 0, mid = 0, small = 0 }
		for _, g in dir do
			counts[g.tier] = (counts[g.tier] or 0) + 1
		end
		local ready = 0
		for _, team in dir do
			if team.canApply then
				ready += 1
			end
		end
		ownRow(0)
		note(if view.guild then "Yours is marked. Tap a crest to see its people." elseif ready > 0 then "Tap a crest to see the guild, and to apply." else "Tap a crest to see what a guild asks of you.", 1)
		-- ONE ROW: the ones that would take you, everyone, and the rest behind FILTERS
		local picked = (if filter.tier ~= "all" then 1 else 0) + (if filter.where ~= "all" then 1 else 0)
		local top = chipRow(2)
		chip(top, "Eligible", string.format("CAN APPLY  %d", ready), filter.ready, C.accent, 1, function()
			filter.ready = not filter.ready
			showDirectory()
		end)
		chip(top, "Reset", string.format("ALL  %d", #dir), not filter.ready and picked == 0, C.sub, 2, function()
			filter.ready, filter.tier, filter.where = false, "all", "all"
			showDirectory()
		end)
		chip(top, "Filters", if picked > 0 then string.format("FILTERS  %d", picked) else "FILTERS", filter.open or picked > 0, C.sub, 3, function()
			filter.open = not filter.open
			showDirectory()
		end)
		if filter.open then
			local tiers = chipRow(3)
			chip(tiers, "Tier_all", "ANY SIZE", filter.tier == "all", C.accent, 0, function()
				filter.tier = "all"
				showDirectory()
			end)
			for i, t in TIERS do
				chip(tiers, "Tier_" .. t[1], string.format("%s  %d", string.gsub(t[2], " GUILDS", ""), counts[t[1]] or 0), filter.tier == t[1], TIER_COLORS[t[1]], i, function()
					filter.tier = t[1]
					showDirectory()
				end)
			end
			local where = chipRow(4)
			for i, w in WHERE do
				chip(where, "Where_" .. w[1], w[2], filter.where == w[1], C.sub, i, function()
					filter.where = w[1]
					showDirectory()
				end)
			end
		end
		-- (the modal's width: 94% of the screen, at most 980, less its padding and scroll bar)
		local guiW = 1280
		pcall(function()
			if (gui :: any).AbsoluteSize.X > 1 then
				guiW = (gui :: any).AbsoluteSize.X
			end
		end)
		local W = math.min(guiW * 0.94, 980) - 48
		-- (six top guilds: five across left the sixth alone beside a hole)
		local cols = if narrow then 2 elseif W >= 860 then 6 else 4
		local cellW = math.floor((W - (cols - 1) * 8) / cols)
		local cellH = if narrow then 134 else 146
		local order = 10
		local shown = 0
		for _, t in TIERS do
			if filter.tier == "all" or filter.tier == t[1] then
				local list = {}
				for _, g in dir do
					local fits = g.tier == t[1] and (not filter.ready or g.canApply)
					if fits and filter.where == "here" then
						fits = g.here == true
					elseif fits and filter.where == "country" then
						fits = g.local_ == true
					elseif fits and filter.where == "abroad" then
						fits = not g.local_
					end
					if fits then
						table.insert(list, g)
					end
				end
				-- (No. 1 stands first: they came by city and name, "No. 3, No. 1, No. 5")
				table.sort(list, function(x, y)
					local a, b = tonumber(x.place) or 1e6, tonumber(y.place) or 1e6
					return if a ~= b then a < b else tostring(x.name) < tostring(y.name)
				end)
				if #list > 0 then
					order += 1
					section(string.format("%s · %d", t[2], #list), order)
					order += 1
					local grid = new("Frame", { Name = "Wall_" .. t[1], BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = body }, {
						new("UIGridLayout", { CellSize = UDim2.fromOffset(cellW, cellH), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = cols }),
					})
					for i, g in list do
						tile(grid, g, i)
						shown += 1
					end
				end
			end
		end
		if shown == 0 then
			Kit.empty(body, "No guild fits all of that.", order + 1, { "Show every guild", function()
				filter.tier, filter.where, filter.ready = "all", "all", false
				showDirectory()
			end })
		end
	end

	-- a guild's PAGE
	showPage = function(id: string)
		local g = byId(id)
		if not g then
			return
		end
		clear()
		paged = id
		-- (the page's rows in the order they're written)
		local n = 0
		local function po(): number
			n += 1
			return n
		end
		local st = GuildUi.static(id) or {}
		local color = GuildUi.rgb(g.color, C.accent)
		local back = chipRow(po())
		chip(back, "PageBack", "< ALL GUILDS", false, C.sub, 1, function()
			showDirectory()
		end)
		-- the crest large, the name, the tags
		local headH = if narrow then 104 else 128
		local head = new("Frame", { Name = "PageHead", BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, headH), LayoutOrder = po(), Parent = body }, {
			Kit.corner(12),
			new("UIGradient", { Rotation = 0, Color = ColorSequence.new(GuildUi.deep(color), GuildUi.rgb(g.color2, C.panelLo):Lerp(Color3.new(0, 0, 0), 0.6)) }),
		})
		local cs = headH - 24
		local cr = GuildUi.crest(g, cs)
		cr.Position = UDim2.fromOffset(12, 12)
		cr.Parent = head
		local hw = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(cs + 26, 10), Size = UDim2.new(1, -(cs + 36), 1, -20), Parent = head }, {
			new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
		})
		new("TextLabel", { Name = "GuildName", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 22 else 28), Text = capital(g.name), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, FontFace = F.title, TextColor3 = Color3.new(1, 1, 1), LayoutOrder = 1, Parent = hw }, { new("UITextSizeConstraint", { MaxTextSize = if narrow then 22 else 28 }) })
		local tags = new("Frame", { Name = "Tags", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 2, Parent = hw }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
		})
		local badge = HunterUi.rankBadge(g.grade or 1, 24)
		badge.LayoutOrder = 0
		badge.Parent = tags
		GuildUi.pill(tags, tostring(g.tierName), TIER_COLORS[g.tier] or C.accent, 1)
		-- (a phone's head has room for the city, not its district: SEOUL, not SEOUL · GANGNAM)
		local city = GuildPage.city(g)
		GuildUi.pill(tags, if narrow then (string.match(city, "^(.-)%s*·") or city) else city, Color3.new(1, 1, 1), 2)
		if not narrow then
			GuildUi.pill(tags, string.format("%s members", tostring(g.members or 0)), Color3.new(1, 1, 1), 3)
		end
		local mottoLine = string.format("Since Gate Year %s", tostring(g.founded or "?"))
		if st.motto then
			mottoLine = string.format('<i>"%s"</i>', st.motto) .. (if narrow then "" else " · since Gate Year " .. tostring(g.founded or "?"))
		end
		new("TextLabel", { Name = "Motto", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), RichText = true, Text = mottoLine, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.serif or F.uiMedium, TextSize = 13, TextColor3 = Theme.tint.text, LayoutOrder = 3, Parent = hw })
		if (g.sRanks or 0) > 0 then
			new("TextLabel", { Name = "SRanks", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Text = if g.sRanks == 1 then "ONE OF THE FEW GUILDS WITH AN S-RANK HUNTER" else string.format("%d S-RANK HUNTERS ON ITS BOOKS", g.sRanks), TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.display, TextSize = 12, TextColor3 = Theme.tint.gold, LayoutOrder = 4, Parent = hw })
		end
		-- Put the decision before the history on small screens.
		section(if g.mine then "Your team" elseif g.canApply then "Ready to apply" else "How to join",po())
		note("Entry rule  ·  "..tostring(if g.entry and g.entry~="" then g.entry else "Hunter license").."\n"..(if g.test=="interview" then "Interview  ·  Answer questions from the team." else "Test Gate  ·  Complete the team's challenge."),po())
		-- getting in
		local buttons = GuildUi.buttonRow(body, po())
		if g.mine then
			GuildUi.pill(buttons, "Your guild", color, 1)
		elseif g.canApply then
			local sending=false
			Kit.button({ name = "Btn_apply", text = "Apply to " .. tostring(g.short), style = "primary", size = UDim2.new(1, 0, 0, 44), order = 1, parent = buttons, onClick = function()
				task.spawn(function()
					if sending then return end
                    sending=true
                    local ok,res=pcall(call,"gdApply",{id=g.id})
                    sending=false
                    if not ok or not res then
                        if opts.toast then opts.toast("Could not send your application. Try again.") end
                        return
                    end
					if res then
						apply(res)
						-- the test or interview card is up: the sheet steps aside for it
						if res.life and res.life.pending then
							GuildSheet.close()
							return
						end
						if open==frame and paged==id then showPage(id) end
					end
				end)
			end })
		elseif g.why then
			Kit.text({ Name = "Why", Text = g.why, FontFace = F.uiMedium, TextSize = 12, TextColor3 = GuildUi.AMBER, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 1, Parent = buttons })
		end
		-- its people, standing there; then what it has done (from the server, a moment later)
		section("Its people", po())
		GuildPage.people(body, st, po(), { narrow = narrow, known = g.known })
		section("What it has done", po())
		local doneAt, tiesAt = po(), po()
		local waiting = new("Frame", { Name = "Waiting", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 158 else 76), LayoutOrder = doneAt, Parent = body })
		task.spawn(function()
			local ok, res = pcall(call, "gdPage", { id = id })
			if open ~= frame or paged ~= id or not waiting.Parent then
				return
			end
			waiting:Destroy()
			if ok and res and res.page then
				GuildPage.record(body, res.page, doneAt, color, narrow)
				way(body, res.page, doneAt)
				GuildPage.ties(body, res.page, tiesAt, byId, showPage)
			else
				Kit.note(body, "Its record isn't here right now. Open the page again.", doneAt)
			end
		end)
		-- its Gates you've seen
		section(string.format("Its Gates you've seen · %d", #(g.gates or {})), po())
		if #(g.gates or {}) == 0 then
			note("Its Gates near you go here. None in the last two years.", po())
		else
			for i, gt in g.gates do
				local _, w = GuildUi.entry(body, po(), nil, 30, function(slot)
					HunterUi.gateBadge(gt.rank or 1, if gt.kind == "red" or gt.kind == "double" then gt.kind else nil, 30).Parent = slot
				end)
				Kit.text({ Text = string.format("%s, %s · Gate Year %s", tostring(gt.place), tostring(gt.city), tostring(gt.year or "?")), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, Parent = w })
				Kit.text({ Text = OUTCOMES[gt.outcome or ""] or tostring(gt.outcome or "?"), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, Parent = w })
			end
		end
		-- its story
		section("Its story", po())
		local story = HunterUi.row(body, po(), nil)
		Kit.padding(10, 12, 10, 12).Parent = story
		Kit.list(6).Parent = story
		if st.history then
			Kit.text({ Text = tostring(st.history), FontFace = F.ui, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, Parent = story })
		end
		if st.hq then
			Kit.text({ Text = where(st), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, Parent = story })
		end
		Kit.text({ Text = "Good at: " .. table.concat(g.specialty or {}, ", "), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, Parent = story })
		pcall(function()
			body.CanvasPosition = Vector2.new()
		end)
	end
	GuildSheet._page = function(id: string)
		m.setTab("directory")
		current = showDirectory
		showPage(id)
	end
	GuildSheet._dir = showDirectory

	-- (a part picked before the answer is here: it is drawn when it is)
	local function draw()
		if asking and asking.shown then
			if view then
				current()
			else
				clear()
				Kit.empty(body, "A guild is a team of Hunters. Start a life to look for one.", 1)
			end
		end
	end
	local touched = false -- (you picked a part yourself: it stays yours)
	m.tab("mine", "MY GUILD", function()
		current, touched = showMine, true
		draw()
	end)
	m.tab("directory", "DIRECTORY", function()
		current, touched = showDirectory, true
		draw()
	end)
	m.tab("own", "YOUR OWN", function()
		current, touched = showOwn, true
		draw()
	end)
	if opts.tab == "own" then
		current = showOwn
		m.setTab("own")
	elseif opts.tab == "directory" then
		current = showDirectory
		m.setTab("directory")
	else
		current = showMine
		m.setTab("mine")
	end
	asking = Kit.ask({ parent = body, shape = "tiles", go = false, clear = clear, closed = function()
		return open ~= frame
	end, ask = function()
		if view then
			return { guilds = view }
		end
		return Kit.good(call("gdView"))
	end, show = function(res)
		view = res.guilds
		header()
		if not touched and view and not view.guild and opts.tab == nil and current == showMine and not view.applying then
			current = showDirectory
			m.setTab("directory")
		end
		touched = true
		draw()
	end })
	asking.go()
end

return GuildSheet
