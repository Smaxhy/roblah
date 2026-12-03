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
	DIRECTORY: every guild, the ones in your city first, biggest first: crest, tier, city,
	members, specialty, reputation, what it takes to get in, and APPLY (a test Gate or an
	interview card comes up), or why you can't yet.
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local GuildUi = require(script.Parent:WaitForChild("GuildUi"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local GuildSheet = {}

local open: Frame? = nil
local TIER_COLORS = {
	small = Color3.fromRGB(150, 200, 150),
	mid = Color3.fromRGB(120, 180, 255),
	major = Color3.fromRGB(196, 140, 255),
	top = Color3.fromRGB(255, 190, 90),
}
local CITY = {
	seoul_gangnam = "Seoul · Gangnam", seoul_mapo = "Seoul · Mapo", seoul_guro = "Seoul · Guro", incheon = "Incheon", busan = "Busan",
	gwangju = "Gwangju", daegu = "Daegu", jeju = "Jeju", tokyo = "Tokyo", us_west = "Los Angeles", new_york = "New York",
	beijing = "Beijing", mumbai = "Mumbai",
}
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
	local m = HunterUi.modal(gui, { name = "GuildSheet", title = "GUILDS", color = Color3.fromRGB(200, 232, 255), zIndex = 20, onClose = GuildSheet.close })
	local frame, sub, body = m.frame, m.sub, m.body
	open = frame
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
		Kit.caps({ Name = "Section", Text = text, TextSize = 12, TextColor3 = C.accentHi, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 22), Parent = body })
	end

	local function showMine()
		clear()
		leaveArmed = false
		if not view then
			return
		end
		local g = view.guild
		if not g then
			note(if view.rank then "You're not in a guild. A guild buys Gate licences before the public hears and puts its own Hunters on its strike list; the directory shows who's hiring, and what it takes." else "Guilds sign awakened, licensed Hunters. Until then the directory is what you read about in the news.", 1)
			local row = GuildUi.buttonRow(body, 2)
			GuildUi.button(row, "Directory", "primary", 1, function()
				m.setTab("directory")
				current = GuildSheet._dir
				current()
			end)
			return
		end
		local color = GuildUi.rgb(g.color, C.accent)
		-- the guild
		local _, words = GuildUi.entry(body, 1, color, 64, function(slot)
			GuildUi.crest(g, 64).Parent = slot
		end)
		Kit.text({ Text = g.name, FontFace = F.title, TextSize = 20, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.25), LayoutOrder = 1, Parent = words })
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
				TextSize = 11,
				LayoutOrder = i,
				Parent = ladder,
			}, { Kit.corner(6), Kit.stroke(if on or past then color else C.stroke, 1, if on then 0 else 0.5), Kit.padding(2, 4, 2, 4) })
			local _ = cell
		end
		local info = HunterUi.row(body, 4, nil)
		Kit.padding(10, 12, 10, 12).Parent = info
		Kit.list(6).Parent = info
		Kit.text({ Text = string.format("Your title: <b>%s</b> · pay %s million won a year · joined in Gate Year %s", tostring(g.title or g.rankName), tostring(g.salary or 0), tostring(g.joined or "?")), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, LayoutOrder = 1, Parent = info })
		Kit.text({ Text = if g.strike then "✓ On the strike list: your guild's Gates alert you with access." else "Not on the strike list yet: reach Strike Team, or earn favour (ask for a place on it).", FontFace = F.uiMedium, TextSize = 12, TextColor3 = if g.strike then GuildUi.GREEN else GuildUi.AMBER, LayoutOrder = 2, Parent = info })
		for i, b in { { "FAVOUR", g.favour or 0, color }, { "LOYALTY", g.loyalty or 0, Color3.fromRGB(122, 214, 150) } } do
			local line = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 2 + i, Parent = info })
			Kit.caps({ Text = b[1], Size = UDim2.new(0, 70, 1, 0), TextSize = 10, Parent = line })
			HunterUi.bar(line, { value = b[2] / 100, color = b[3], height = 8, size = UDim2.new(1, -110, 0, 8), position = UDim2.new(0, 72, 0.5, -4) })
			new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 34, 1, 0), Text = tostring(b[2]), TextXAlignment = Enum.TextXAlignment.Right, FontFace = F.display, TextSize = 12, TextColor3 = C.text, Parent = line })
		end
		-- its Gates near you
		section("Its Gates near you this year", 5)
		if #(g.gates or {}) == 0 then
			note("None yet this year. When it buys one near you, your Hunter app says so.", 6)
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

	local function showDirectory()
		clear()
		if not view then
			return
		end
		local lastGroup = nil
		for i, g in view.directory do
			local group = if g.here then "In your city" elseif g.local_ then "Elsewhere in the country" else "Abroad"
			if group ~= lastGroup then
				lastGroup = group
				section(group, i * 2 - 1)
			end
			local color = GuildUi.rgb(g.color, C.accent)
			local _, words = GuildUi.entry(body, i * 2, if g.mine then color else nil, 48, function(slot)
				GuildUi.crest(g, 48).Parent = slot
			end)
			Kit.text({ Text = g.name .. (if g.mine then "  ·  YOURS" else ""), FontFace = F.display, TextSize = 15, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3), LayoutOrder = 1, Parent = words })
			local tags = GuildUi.buttonRow(words, 2)
			GuildUi.pill(tags, g.tierName, TIER_COLORS[g.tier] or C.accent, 1)
			GuildUi.pill(tags, CITY[g.home] or g.home, C.sub, 2)
			GuildUi.pill(tags, string.format("rep %d", g.rep or 0), C.sub, 3)
			Kit.text({ Text = "Good at: " .. table.concat(g.specialty or {}, ", "), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, Parent = words })
			Kit.text({ Text = string.format("Master %s · %d members · takes %s · by %s", g.master.name, g.members or 0, if g.entry ~= "" then g.entry else "anyone licensed", if g.test == "interview" then "interview" else "a test Gate"), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 4, Parent = words })
			local buttons = GuildUi.buttonRow(words, 5)
			if g.mine then
				GuildUi.pill(buttons, "Your guild", color, 1)
			elseif g.canApply then
				GuildUi.button(buttons, "Apply", "primary", 1, function()
					task.spawn(function()
						local res = call("gdApply", { id = g.id })
						if res then
							apply(res)
							-- the test or interview card is up: the sheet steps aside for it
							if res.life and res.life.pending then
								GuildSheet.close()
								return
							end
							showDirectory()
						end
					end)
				end)
			elseif g.why then
				Kit.text({ Name = "Why", Text = g.why, FontFace = F.uiMedium, TextSize = 12, TextColor3 = GuildUi.AMBER, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 1, Parent = buttons })
			end
		end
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
		current()
	end)
end

return GuildSheet
