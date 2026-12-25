--[[
	THE GUILD SHEET (BitLeveling): your guild, and every guild there is. The rules are
	Games/BitLeveling/Guilds.luau's; server/HunterLive/GateAccess answers (gdView, gdApply,
	gdLeave).

		GuildSheet.open(gui, call, { tab? = "mine" | "directory", apply, toast, openAlerts,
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
local CITY = {
	seoul_gangnam = "Seoul · Gangnam", seoul_mapo = "Seoul · Mapo", seoul_guro = "Seoul · Guro", incheon = "Incheon", busan = "Busan",
	gwangju = "Gwangju", daegu = "Daegu", jeju = "Jeju", tokyo = "Tokyo", us_west = "Los Angeles", new_york = "New York",
	beijing = "Beijing", mumbai = "Mumbai",
}
local TIERS = { { "top", "TOP GUILDS" }, { "major", "MAJOR GUILDS" }, { "mid", "MID-SIZE GUILDS" }, { "small", "SMALL GUILDS" } }
local WHERE = { { "all", "EVERYWHERE" }, { "here", "YOUR CITY" }, { "country", "THE COUNTRY" }, { "abroad", "ABROAD" } }
local LETTERS = { "E", "D", "C", "B", "A", "S" }
local OUTCOMES = {
	cleared = "cleared", break_contained = "broke, contained", break_spread = "broke and spread", zone_lost = "the area was lost",
	red_survivors = "turned red, survivors", red_lost = "turned red, nobody came out", double_survivors = "a Double Dungeon, survivors",
	double_lost = "a Double Dungeon",
}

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
	sub.Text = "Loading the guilds..."
	local view: any = opts.view
	local current: () -> () = function() end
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
			sub.Text = string.format('<font color="#%s"><b>%s</b></font> · %s · %s', GuildUi.rgb(g.color, C.accent):ToHex(), g.name, g.tierName, g.rankName)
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

	local function showMine()
		clear()
		leaveArmed = false
		if not view then
			return
		end
		local g = view.guild
		if not g then
			Kit.empty(body, if view.applying then "You applied to " .. tostring(view.applying) .. ". Watch for a test or an interview." elseif view.rank then "A guild is a team of Hunters. Pick a logo to see what it pays and what it asks." else "A guild is a team of Hunters. You can look around now, and join with a licence.", 1, { "Look at guilds", function()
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
		Kit.text({ Text = g.name, FontFace = F.title, TextSize = 22, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.25), LayoutOrder = 1, Parent = words })
		local tags = GuildUi.buttonRow(words, 2)
		GuildUi.pill(tags, g.tierName, TIER_COLORS[g.tier] or C.accent, 1)
		GuildUi.pill(tags, CITY[g.home] or g.home, C.sub, 2)
		GuildUi.pill(tags, string.format("%d members", g.members or 0), C.sub, 3)
		Kit.text({ Text = '"' .. tostring(g.motto) .. '"', FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, Parent = words })
		-- your place in it
		section("Your rank", 2)
		local ladder = new("Frame", { Name = "Ladder", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 3, Parent = body }, {
			new("UIGridLayout", { CellSize = UDim2.new(0.2, -5, 0, 44), CellPadding = UDim2.fromOffset(6, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, name in g.ranks or {} do
			local on = i == g.rank
			local past = i < (g.rank or 0)
			local cell = new("TextLabel", {
				Name = "Rank" .. i,
				BackgroundColor3 = if on then color else C.panelHi,
				BackgroundTransparency = if on then 0.1 elseif past then 0.5 else 0.2,
				Text = string.upper(name),
				TextWrapped = true,
				TextColor3 = if on then C.panelLo elseif past then color else C.faint,
				FontFace = F.display,
				TextSize = 12,
				LayoutOrder = i,
				Parent = ladder,
			}, { Kit.corner(5), Kit.stroke(if on or past then color else C.stroke, 1, if on then 0 else 0.5), Kit.padding(2, 4, 2, 4) })
			local _ = cell
		end
		local info = HunterUi.row(body, 4, nil)
		Kit.padding(10, 12, 10, 12).Parent = info
		Kit.list(6).Parent = info
		Kit.text({ Text = string.format("Your title: <b>%s</b> · pay %s a year · joined in Gate Year %s", tostring(g.title or g.rankName), Format.money(g.salary or 0), tostring(g.joined or "?")), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, Parent = info })
		Kit.text({ Text = if g.strike then "You are on the raid team. Check Alerts for Gates your guild can enter." else "Want to raid? Reach Strike Team rank, or earn favour and ask for a spot.", FontFace = F.uiMedium, TextSize = 12, TextColor3 = if g.strike then GuildUi.GREEN else GuildUi.AMBER, LayoutOrder = 2, Parent = info })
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
		-- its people
		section("Its people", 7)
		local people = {}
		table.insert(people, { name = g.master.name, role = "Guild master · " .. tostring(g.master.role), rank = g.master.rank, class = g.master.class })
		for _, o in g.officers or {} do
			table.insert(people, { name = o.name, role = "Officer · " .. tostring(o.role), rank = o.rank, class = o.class })
		end
		local met = {}
		for _, p in g.people or {} do
			met[p.name] = p
		end
		for i, p in people do
			local known = met[p.name]
			local _, w = GuildUi.entry(body, 7 + i / 100, nil, 30, function(slot)
				HunterUi.rankBadge(p.rank or 1, 30).Parent = slot
			end)
			Kit.text({ Text = p.name .. (if known then string.format("  ·  bond %d", known.bond or 0) else "  ·  not met yet"), FontFace = F.uiMedium, TextSize = 13, TextColor3 = if known then C.text else C.sub, LayoutOrder = 1, Parent = w })
			Kit.text({ Text = p.role, FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, Parent = w })
		end
		for i, p in g.people or {} do
			local listed = false
			for _, q in people do
				if q.name == p.name then
					listed = true
				end
			end
			if not listed then
				local _, w = GuildUi.entry(body, 7.5 + i / 100, nil, 30, function(slot)
					HunterUi.rankBadge(p.rank or 1, 30).Parent = slot
				end)
				Kit.text({ Text = string.format("%s  ·  bond %d", p.name, p.bond or 0), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, Parent = w })
				Kit.text({ Text = tostring(p.work or "A member you've met"), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, Parent = w })
			end
		end
		-- its name over the years, and who it's up against
		local standing = new("Frame", { Name = "Standing", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 8, Parent = body }, { Kit.list(6) })
		Kit.caps({ Name = "Section", Text = "Its reputation", TextSize = 12, TextColor3 = C.accentHi, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 22), Parent = standing })
		local repBox = new("Frame", { Name = "Reputation", BackgroundColor3 = C.panelLo, Size = UDim2.new(1, 0, 0, 96), LayoutOrder = 2, Parent = standing }, { Kit.corner(8), Kit.padding(8, 12, 8, 12) })
		GuildUi.trend(repBox, g.trend, color, UDim2.fromScale(1, 1), { labels = true })
		if #(g.rivals or {}) > 0 then
			GuildSheet._rivals(standing, g.rivals, 3)
		end
		-- its story
		section("Its story", 9)
		local story = HunterUi.row(body, 10, nil)
		Kit.padding(10, 12, 10, 12).Parent = story
		Kit.list(6).Parent = story
		Kit.text({ Text = tostring(g.history), FontFace = F.ui, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, Parent = story })
		Kit.text({ Text = "Headquarters: " .. tostring(g.hq), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, Parent = story })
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
		local leave
		leave = GuildUi.button(row, "Leave the guild", "ghost", 3, function()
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

	local function byId(id: string): any?
		for _, g in (view and view.directory) or {} do
			if g.id == id then
				return g
			end
		end
		return nil
	end
	local function chip(parent: Instance, name: string, text: string, on: boolean, color: Color3, order: number, onClick: () -> ())
		local b = new("TextButton", {
			Name = name,
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 28),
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
	local showPage: (id: string) -> ()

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
		local line = CITY[g.home] or tostring(g.home or "")
		if g.mine then
			line = "YOURS"
		elseif g.canApply then line = "CAN APPLY"
		elseif g.known and #g.known > 0 then
			line = string.format("%d you know", #g.known)
		end
		-- (its city at a size you can read, on two lines when it needs them)
		new("TextLabel", { Name = "Line", BackgroundTransparency = 1, Position = UDim2.new(0, 4, 0, cs + 31), Size = UDim2.new(1, -8, 0, 24), Text = string.upper(line), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, FontFace = F.display, TextSize = 12, TextColor3 = if g.mine then color elseif g.known and #g.known > 0 then GuildUi.GREEN else C.faint, Parent = t })
		if (g.sRanks or 0) > 0 then
			new("TextLabel", { Name = "SRank", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Theme.rankColors[6], Text = if g.sRanks == 1 then "S" else tostring(g.sRanks) .. "×S", TextColor3 = Color3.new(1, 1, 1), FontFace = F.display, TextSize = 12, Parent = t }, { Kit.corner(5), Kit.padding(0, 4, 0, 4) })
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
		local cols = if narrow then 2 else 5
		-- (the modal's width: 94% of the screen, at most 980, less its padding and scroll bar)
		local guiW = 1280
		pcall(function()
			if (gui :: any).AbsoluteSize.X > 1 then
				guiW = (gui :: any).AbsoluteSize.X
			end
		end)
		local W = math.min(guiW * 0.94, 980) - 48
		local cellW = math.floor((W - (cols - 1) * 8) / cols)
		local cellH = if narrow then 124 else 134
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

	-- the rivals: their crests, each opening its page
	GuildSheet._rivals = function(parent: Instance, rivals: { string }, order: number)
		local block = new("Frame", { Name = "RivalsBlock", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = parent }, { Kit.list(6) })
		Kit.caps({ Name = "Section", Text = "Its rivals", TextSize = 12, TextColor3 = C.accentHi, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 22), Parent = block })
		local row = new("Frame", { Name = "Rivals", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = block })
		local l = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
		pcall(function()
			(l :: any).Wraps = true
		end)
		for i, id in rivals do
			local rg = byId(id)
			if rg then
				local b = new("TextButton", { Name = "Rival_" .. id, AutoButtonColor = false, Text = "", Size = UDim2.fromOffset(170, 52), BackgroundColor3 = C.panelHi, LayoutOrder = i, Parent = row }, {
					Kit.corner(8),
					Kit.stroke(Theme.tint.red, 1, 0.5),
				})
				local cr = GuildUi.crest(rg, 40)
				cr.Position = UDim2.fromOffset(6, 6)
				cr.Parent = b
				new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(52, 8), Size = UDim2.new(1, -58, 0, 18), Text = tostring(rg.short), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, Parent = b })
				new("TextLabel", { Name = "Tier", BackgroundTransparency = 1, Position = UDim2.fromOffset(52, 27), Size = UDim2.new(1, -58, 0, 14), Text = string.upper(tostring(rg.tierName)) .. " · " .. LETTERS[math.clamp(rg.grade or 1, 1, 6)], TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.display, TextSize = 12, TextColor3 = TIER_COLORS[rg.tier] or C.sub, Parent = b })
				Motion.attach(b :: any, { sound = "confirm" })
				b.Activated:Connect(function()
					Motion.run(b, function()
						m.setTab("directory")
						showPage(id)
					end)
				end)
			end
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
		new("TextLabel", { Name = "GuildName", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 22 else 28), Text = tostring(g.name), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, FontFace = F.title, TextColor3 = Color3.new(1, 1, 1), LayoutOrder = 1, Parent = hw }, { new("UITextSizeConstraint", { MaxTextSize = if narrow then 22 else 28 }) })
		local tags = new("Frame", { Name = "Tags", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 2, Parent = hw }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
		})
		local badge = HunterUi.rankBadge(g.grade or 1, 24)
		badge.LayoutOrder = 0
		badge.Parent = tags
		GuildUi.pill(tags, tostring(g.tierName), TIER_COLORS[g.tier] or C.accent, 1)
		-- (a phone's head has room for the city, not its district: SEOUL, not SEOUL · GANGNAM)
		local city = CITY[g.home] or tostring(g.home)
		GuildUi.pill(tags, if narrow then (string.match(city, "^(.-)%s*·") or city) else city, Color3.new(1, 1, 1), 2)
		if not narrow then
			GuildUi.pill(tags, string.format("%s members", tostring(g.members or 0)), Color3.new(1, 1, 1), 3)
		end
		local mottoLine = string.format("Since Gate Year %s", tostring(g.founded or "?"))
		if st.motto then
			mottoLine = string.format('<i>"%s"</i> · since Gate Year %s', st.motto, tostring(g.founded or "?"))
		end
		new("TextLabel", { Name = "Motto", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), RichText = true, Text = mottoLine, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.serif or F.uiMedium, TextSize = 13, TextColor3 = Theme.tint.text, LayoutOrder = 3, Parent = hw })
		if (g.sRanks or 0) > 0 then
			new("TextLabel", { Name = "SRanks", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Text = if g.sRanks == 1 then "ONE OF THE FEW GUILDS WITH AN S-RANK HUNTER" else string.format("%d S-RANK HUNTERS ON ITS BOOKS", g.sRanks), TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.display, TextSize = 12, TextColor3 = Theme.tint.gold, LayoutOrder = 4, Parent = hw })
		end
		-- Put the decision before the history on small screens.
		section(if g.mine then "Your team" elseif g.canApply then "Ready to apply" else "How to join",po())
		note("Entry rule  ·  "..tostring(if g.entry and g.entry~="" then g.entry else "Hunter licence").."\n"..(if g.test=="interview" then "Interview  ·  Answer questions from the team." else "Test Gate  ·  Complete the team's challenge."),po())
		-- getting in
		local buttons = GuildUi.buttonRow(body, po())
		if g.mine then
			GuildUi.pill(buttons, "Your guild", color, 1)
		elseif g.canApply then
			local sending=false
			GuildUi.button(buttons, "Apply", "primary", 1, function()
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
			end)
		elseif g.why then
			Kit.text({ Name = "Why", Text = g.why, FontFace = F.uiMedium, TextSize = 12, TextColor3 = GuildUi.AMBER, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 1, Parent = buttons })
		end
		-- its master (their figure) and officers, beside its reputation
		section("Who runs it", po())
		local leaders = new("Frame", { Name = "Leaders", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = po(), Parent = body })
		local pw = if narrow then 116 else 132
		local ph = if narrow then 156 else 176
		local fig = new("Frame", { Name = "Master", BackgroundColor3 = C.panelLo, Size = UDim2.fromOffset(pw, ph), Parent = leaders }, { Kit.corner(10), Kit.stroke(color, 1, 0.45) })
		local master = g.master or {}
		-- (head to feet, the way every named person is drawn: GuildUi.masterLook, GuildUi.figure)
		GuildUi.figure(fig, GuildUi.masterLook(st.id and st or id, master), { name = "MasterPortrait", size = UDim2.new(1, -8, 1, -44), aspect = (pw - 8) / (ph - 44), position = UDim2.fromOffset(4, 4), zIndex = 2, cornerRadius = 8 })
		-- (their name and rank under the figure, at a size you can read: a long name wraps)
		local caption = new("Frame", { Name = "Caption", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -5), Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 3, Parent = fig }, { Kit.list(2) })
		new("TextLabel", { Name = "MasterName", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Text = tostring(master.name or "?"), FontFace = F.uiBold, TextSize = 12, TextColor3 = C.text, LayoutOrder = 1, ZIndex = 3, Parent = caption })
		new("TextLabel", { Name = "MasterRole", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 13), Text = string.format("MASTER · %s-RANK", LETTERS[math.clamp(master.rank or 1, 1, 6)]), FontFace = F.display, TextSize = 12, TextColor3 = Theme.rankColor(master.rank or 1), LayoutOrder = 2, ZIndex = 3, Parent = caption })
		local side = new("Frame", { Name = "Side", BackgroundTransparency = 1, Position = UDim2.fromOffset(pw + 12, 0), Size = UDim2.new(1, -(pw + 12), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = leaders }, { Kit.list(6) })
		local repBox = new("Frame", { Name = "Reputation", BackgroundColor3 = C.panelLo, Size = UDim2.new(1, 0, 0, 92), LayoutOrder = 1, Parent = side }, { Kit.corner(8), Kit.padding(8, 12, 8, 12) })
		GuildUi.trend(repBox, g.trend, color:Lerp(Color3.new(1, 1, 1), 0.15), UDim2.fromScale(1, 1), { labels = true, short = narrow })
		for i, off in st.officers or {} do
			if i > 3 then
				break
			end
			-- (the name and the role wrap, and the row grows: nothing is cut)
			local r = new("Frame", { Name = "Officer", BackgroundColor3 = C.panelHi, Size = UDim2.new(1, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 + i, Parent = side }, { Kit.corner(5), new("UIPadding", { PaddingBottom = UDim.new(0, 7) }) })
			local rb = HunterUi.rankBadge(off.rank or 1, 22)
			rb.Position = UDim2.fromOffset(6, 4)
			rb.Parent = r
			new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(34, 7), Size = UDim2.new(1, -40, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, RichText = true, Text = string.format('%s <font color="#9aa6c0">· %s</font>', tostring(off.name), tostring(off.role or "Officer")), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.text, Parent = r })
		end
		-- the people you know there
		section(string.format("People you know there · %d", #(g.known or {})), po())
		if #(g.known or {}) == 0 then
			note("People you know who work there go here.", po())
		else
			local wall = new("Frame", { Name = "Known", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = po(), Parent = body }, {
				new("UIGridLayout", { CellSize = UDim2.fromOffset(if narrow then 156 else 200, 40), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			for i, k in g.known do
				local r = new("Frame", { Name = "Person", BackgroundColor3 = C.panelHi, LayoutOrder = i, Parent = wall }, { Kit.corner(8) })
				local rb = HunterUi.rankBadge(k.rank or 1, 26)
				rb.Position = UDim2.fromOffset(6, 7)
				rb.Parent = r
				new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(38, 3), Size = UDim2.new(1, -44, 0, 18), Text = tostring(k.name), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, Parent = r })
				new("TextLabel", { Name = "Bond", BackgroundTransparency = 1, Position = UDim2.fromOffset(38, 20), Size = UDim2.new(1, -44, 0, 14), Text = string.format("bond %d", k.bond or 0), TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, Parent = r })
			end
		end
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
		-- its rivals
		if #(g.rivals or {}) > 0 then
			GuildSheet._rivals(body, g.rivals, po())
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
			Kit.text({ Text = "Headquarters: " .. tostring(st.hq), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, Parent = story })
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

	m.tab("mine", "MY GUILD", function()
		current = showMine
		current()
	end)
	m.tab("directory", "DIRECTORY", function()
		current = showDirectory
		current()
	end)
	if opts.tab == "directory" then
		current = showDirectory
		m.setTab("directory")
	else
		current = showMine
		m.setTab("mine")
	end
	task.spawn(function()
		local res = if view then { guilds = view } else call("gdView")
		if not open then
			return
		end
		view = res and res.guilds
		header()
		if view and not view.guild and opts.tab == nil and current == showMine and not view.applying then
			current = showDirectory
			m.setTab("directory")
		end
		current()
	end)
end

return GuildSheet
