--[[
	THE LEGACY BOOK (BitLeveling): what a player's houses carry from one life to the next
	(Games/BitLeveling/Legacy.luau and Collection.luau hold the rules; this only shows them).
		HOUSE        your house: renown, its tier and the next, the tier ladder, and the next
		             life's start (starting perks, an heirloom from the vault, a birthplace),
		             each opened by the house's tier
		COLLECTION   the collection book across every life: legendary arms, weapon families,
		             wearables, relics, Gate kinds, dungeon types, bosses, fates, titles, the
		             national crises. Each section pays at 25, 50, 75 and 100 percent.
		RECORDS      the Hunter Records (achievements across lives) and what each pays
		HOUSES       every house you've played, and this house's vault of heirlooms
	From the title menu (LEGACY) between lives, and from the Journal's LEGACY tab in one.
	The server checks every pick (server/HunterJourney): lgOpen, lgChoose.
		LegacyBook.open(gui, call, opts?) -> handle { setTab(id), section(id?) }
		    opts: tab ("house" | "collection" | "records" | "houses"), toast
		LegacyBook.close()
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local Journal = require(script.Parent:WaitForChild("Journal"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local LegacyBook = {}
local open: Frame? = nil

local GOLD = Theme.tint.gold
local GOOD = Theme.tint.green
local PERK = Theme.tint.violet

-- what is on each record's seal: the number it asks for, the rank it proves, or what it is about
local RECORD_SEAL: { [string]: any } = {
	first_life = { text = "1" }, lives_5 = { text = "5" }, lives_15 = { text = "15" }, lives_40 = { text = "40" }, houses_3 = { text = "3" },
	quests_50 = { text = "50" }, quests_200 = { text = "200" }, quests_600 = { text = "600" }, arms_5 = { icon = "faction.blade" }, relics_10 = { icon = "act.star" }, bosses_100 = { text = "100" },
	ninety = { text = "90" }, rank_c = { rank = 3 }, rank_b = { rank = 4 }, rank_a = { rank = 5 }, rank_s = { rank = 6 }, rank_day_s = { rank = 6 }, clean_s = { rank = 6 },
	licensed = { icon = "act.medal" }, twice = { icon = "act.camera" }, quiet_life = { icon = "act.leaf" }, leveler = { icon = "misc.star" }, limit_broken = { icon = "act.dumbbell" },
	full_journal = { icon = "act.book" }, crisis = { icon = "act.shield" }, crisis_all = { icon = "act.shield" }, vice = { icon = "act.flag" }, billion = { icon = "cur.ahn" },
	storied_house = { icon = "act.house" }, cartographer = { icon = "act.map" }, half_book = { icon = "act.book" }, heirloom = { icon = "act.key" }, civilian_hero = { icon = "act.heal" },
}
local SECTION_ICON = {
	arms = "faction.blade", families = "act.dumbbell", wearables = "slot.neck", relics = "act.star", gates = "act.gate", dungeons = "act.key", bosses = "misc.skull",
	fates = "act.book", titles = "act.medal", crises = "act.shield", lives = "act.leaf",
}
local PICTURED = { arms = true, wearables = true }
local FEW = 8 -- (what isn't found yet: so many at a time)

local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

function LegacyBook.close()
	if open then
		pcall(function()
			(open :: Frame):Destroy()
		end)
		open = nil
	end
end

function LegacyBook.open(gui: Instance, call: (string, any?) -> any, opts: any?)
	LegacyBook.close()
	local o = opts or {}
	local m = HunterUi.modal(gui, { name = "LegacyBook", title = "The Legacy Book", color = GOLD, maxSize = Vector2.new(880, 720), zIndex = 25, onClose = LegacyBook.close })
	local sub, body = m.sub, m.body
	open = m.frame
	local narrow = false
	pcall(function()
		narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
	end)

	local view: any = nil
	local tab = o.tab or "house"
	local section: string? = nil
	local all = false -- (every entry, not only the first few still to find)
	local render: () -> ()

	local function load(res: any)
		if type(res) == "table" and res.legacy then
			view = res.legacy
		end
	end
	load(call("lgOpen", {}))

	local orderN = 0
	local function nextOrder(): number
		orderN += 1
		return orderN
	end
	local function heading(text: string, color: Color3?)
		Kit.text({ Name = "Heading", Text = text, FontFace = F.display, TextSize = 14, TextColor3 = C.text, LayoutOrder = nextOrder(), Parent = body })
	end
	local function note(text: string, color: Color3?)
		Kit.text({ Name = "Note", Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = color or C.sub, LayoutOrder = nextOrder(), Parent = body })
	end
	local function choose(payload: any)
		local res = call("lgChoose", payload)
		load(res)
		if o.toast and res then
			o.toast(res.toast or res.error or "", if res.ok then C.good else C.crimsonHi)
		end
		render()
	end
	local function card(edge: Color3): Frame
		local r = HunterUi.row(body, nextOrder(), edge, nil)
		Kit.padding(10, 12, 10, 12).Parent = r
		new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
		return r
	end

	-- ── HOUSE ──
	local function housePage()
		local h = view.house or {}
		local top = card(GOLD)
		Kit.text({ Name = "House", Text = string.format("The %s house", h.name or "unnamed"), FontFace = F.title, TextSize = 22, TextColor3 = GOLD, LayoutOrder = 1, Parent = top })
		local chips = Journal.chipRow(top, 2)
		Journal.chip(chips, string.upper(h.tier or "Unknown"), GOLD, 1, true)
		Journal.chip(chips, string.format("%d renown", h.renown or 0), GOLD, 2)
		Journal.chip(chips, string.format("%d %s", h.lives or 0, if h.lives == 1 then "life" else "lives"), C.sub, 3)
		Journal.chip(chips, string.format("%d lives in all, %d quests", view.lives or 0, view.quests or 0), C.sub, 4)
		if h.next then
			local prev = 0
			for _, t in view.tiers or {} do
				if t.reached then
					prev = t.at
				end
			end
			Kit.text({ Name = "NextTier", Text = string.format("%d more renown to <b>%s</b>. Renown comes from quests, records, the collection, and how far a life got.", math.max(0, (h.nextAt or 0) - (h.renown or 0)), h.next), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, Parent = top })
			HunterUi.bar(top, { value = ((h.renown or 0) - prev) / math.max(1, (h.nextAt or 1) - prev), color = GOLD, height = 8, order = 4 })
		end
		-- the ladder
		heading("STANDING")
		local ladder = new("Frame", { Name = "Tiers", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
			new("UIGridLayout", { CellSize = UDim2.new(if narrow then 0.5 else 1 / 3, -6, 0, if narrow then 98 else 84), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, t in view.tiers or {} do
			local here = t.name == h.tier
			local cell = new("Frame", { Name = "Tier_" .. i, BackgroundColor3 = C.panelHi, BackgroundTransparency = if t.reached then 0 else 0.4, LayoutOrder = i, Parent = ladder }, {
				Kit.corner(8),
				Kit.padding(6, 8, 6, 8),
				Kit.stroke(C.accent, 1, if here then 0.2 else 1),
				new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			Kit.text({ Name = "Name", Text = string.format('<b>%s</b> · <font color="%s">%d</font>%s', t.name, hex(C.faint), t.at, if t.reached then " (reached)" else ""), FontFace = F.uiMedium, TextSize = 13, TextColor3 = if t.reached then C.text else C.sub, LayoutOrder = 1, Parent = cell })
			Kit.text({ Name = "Unlock", Text = t.unlock or "", FontFace = F.ui, TextSize = 12, TextColor3 = if t.reached then C.text else C.faint, LayoutOrder = 2, Parent = cell })
		end

		-- the next life
		heading("THE NEXT LIFE OF THE HOUSE")
		local slots = h.perkSlots or 0
		local chosen = {}
		for _, p in view.perks or {} do
			if p.chosen then
				table.insert(chosen, p.id)
			end
		end
		note(if slots > 0 then string.format("Starting perks: %d of %d chosen. Tap an unlocked perk to take it or put it back.", #chosen, slots) else "At Noted standing (30 renown) a new life of the house takes a starting perk. Perks are unlocked by quests, records and the collection, in any house.", if slots > 0 then C.text else C.sub)
		local grid = new("Frame", { Name = "Perks", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
			new("UIGridLayout", { CellSize = UDim2.new(if narrow then 1 else 0.5, -6, 0, if narrow then 72 else 76), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, p in view.perks or {} do
			local color = if p.chosen then GOLD elseif p.unlocked then PERK else C.faint
			local b = new("TextButton", {
				Name = "Perk_" .. p.id,
				AutoButtonColor = false,
				Text = "",
				BackgroundColor3 = C.panelHi,
				BackgroundTransparency = if p.unlocked then 0 else 0.45,
				LayoutOrder = i,
				Parent = grid,
			}, { Kit.corner(8), Kit.stroke(C.accent, 1, if p.chosen then 0.2 else 1), Kit.padding(6, 10, 6, 10), new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
			Kit.text({ Name = "Name", Text = string.format("<b>%s</b>%s", p.name, if p.chosen then "  ·  chosen" elseif not p.unlocked then "  ·  not yet found" else ""), FontFace = F.uiMedium, TextSize = 13, TextColor3 = color, LayoutOrder = 1, Parent = b })
			Kit.text({ Name = "Desc", Text = p.desc or "", FontFace = F.ui, TextSize = 12, TextColor3 = if p.unlocked then C.sub else C.faint, LayoutOrder = 2, Parent = b })
			Journal.motion(b)
			b.Activated:Connect(function()
				if not p.unlocked or slots <= 0 then
					return
				end
				local list = {}
				for _, id in chosen do
					if id ~= p.id then
						table.insert(list, id)
					end
				end
				if not p.chosen then
					if #list >= slots then
						table.remove(list, 1)
					end
					table.insert(list, p.id)
				end
				choose({ perks = list })
			end)
		end

		-- the heirloom
		heading("HEIRLOOM")
		local vault = view.vault or {}
		if not h.heirloom then
			note(string.format("At Renowned standing (200 renown) the next life takes one legendary arm from the house's vault, on licence day. The vault holds %d.", #vault))
		elseif #vault == 0 then
			note("The house's legendary arms go here: what a life holds when it ends.")
		else
			note("One arm from the vault arrives on the next life's licence day.", C.text)
		end
		for _, item in vault do
			local r = card(if item.chosen then GOLD else C.stroke)
			r.Name = "Vault_" .. item.index
			Kit.text({ Name = "ArmName", Text = string.format('<b>%s</b>  <font color="%s">%s</font>', item.name or item.base, hex(GOLD), string.rep("★", item.stars or 1)), FontFace = F.uiMedium, TextSize = 14, TextColor3 = if item.chosen then GOLD else C.text, LayoutOrder = 1, Parent = r })
			if item.from then
				Kit.text({ Name = "From", Text = "Carried by " .. tostring(item.from), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, Parent = r })
			end
			if h.heirloom then
				local act = new("Frame", { Name = "Actions", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 3, Parent = r }, {
					new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = if narrow then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
				})
				Journal.button(act, "Heirloom_" .. item.index, if item.chosen then "HANDED DOWN" else "HAND THIS DOWN", GOLD, true, function()
					choose({ heirloom = if item.chosen then 0 else item.index })
				end)
			end
		end

		-- the birthplace
		heading("BIRTHPLACE")
		if not h.birthplace then
			note("At Respected standing (90 renown) the house chooses where its next life is born.")
		else
			note(if view.birthplace then "The next life of the house is born where you chose." else "Where the next life is born: anywhere, as fate has it. Or choose.", C.text)
			local row = Journal.chipRow(body, nextOrder(), "Birthplaces")
			local function place(id: string?, name: string, on: boolean, order: number)
				local b = new("TextButton", {
					Name = "Born_" .. (id or "any"),
					AutoButtonColor = false,
					Size = UDim2.fromOffset(0, 28),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = (Kit.pickFace(on)),
					Text = name,
					TextColor3 = if on then C.onAccent else C.text,
					FontFace = F.uiMedium,
					TextSize = 12,
					LayoutOrder = order,
					Parent = row,
				}, { Kit.round(), Kit.padding(0, 10, 0, 10), Kit.stroke(C.accent, 1, if on then 0.3 else 1) })
				Journal.motion(b)
				b.Activated:Connect(function()
					choose({ birthplace = id or "" })
				end)
			end
			place(nil, "Anywhere", view.birthplace == nil, 0)
			for i, d in view.districts or {} do
				place(d.id, d.name, d.chosen, i)
			end
		end
	end

	-- ── COLLECTION ──
	local function markChips(parent: Instance, s: any, order: number)
		local row = Journal.chipRow(parent, order, "Milestones")
		for i, mk in s.marks or {} do
			local color = if mk.claimed or mk.reached then GOLD else C.faint
			Journal.chip(row, string.format("<b>%d%%</b>: %s%s", mk.at, mk.text or "", if mk.claimed then " (claimed)" else ""), color, i, false)
		end
	end
	local function collectionPage()
		local bk = view.book or {}
		if section then
			local s = nil
			for _, x in bk.sections or {} do
				if x.id == section then
					s = x
				end
			end
			if not s then
				section = nil
				collectionPage()
				return
			end
			local backRow = new("Frame", { Name = "Back", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = nextOrder(), Parent = body }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			Kit.button({ name = "BackToBook", text = "ALL SECTIONS", plain = true, textSize = 13, size = UDim2.fromOffset(140, 36), zIndex = 4, parent = backRow, onClick = function()
				section = nil
				render()
			end })
			local top = card(if s.pct >= 100 then GOLD else C.accent)
			Kit.text({ Name = "SectionName", Text = string.format("<b>%s</b>  ·  %d of %d  ·  %d%%", s.name, s.have, s.total, s.pct), FontFace = F.uiMedium, TextSize = 17, TextColor3 = C.text, LayoutOrder = 1, Parent = top })
			HunterUi.bar(top, { value = s.have / math.max(1, s.total), color = if s.pct >= 100 then GOLD else C.accent, height = 8, order = 2 })
			markChips(top, s, 3)
			local grid = new("Frame", { Name = "Entries", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
				new("UIGridLayout", { CellSize = UDim2.new(if narrow then 1 else 1 / 3, -8, 0, 68), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			local left, hidden = FEW, 0
			for i, e in s.entries or {} do
				if not e.have then
					if left <= 0 and not all then
						hidden += 1
						continue
					end
					left -= 1
				end
				HunterUi.entry({
					parent = grid, name = "Entry_" .. tostring(e.id), order = if e.have then i else 1000 + i, on = e.have == true, size = UDim2.fromScale(1, 1),
					seal = { item = if PICTURED[s.id] and e.have and not e.pending then (if s.id == "arms" then "w_" .. e.id .. "_1" else e.id) else nil, icon = if e.have then SECTION_ICON[s.id] else "misc.lock", color = GOLD },
					title = if e.have then e.name else "Not found yet", sub = if e.have and e.pending then "Found. Its page is still being written." elseif e.have then (e.sub or "Found") else (e.sub or "Somewhere in a life"),
				})
			end
			if hidden > 0 then
				HunterUi.more(body, nextOrder(), hidden, "to find", function()
					all = true
					render()
				end)
			end
			return
		end
		-- the whole book
		local top = card(GOLD)
		Kit.text({ Name = "BookTotal", Text = string.format("<b>%d of %d</b> found across every life  ·  %d%%", bk.have or 0, bk.total or 0, bk.pct or 0), FontFace = F.uiMedium, TextSize = 17, TextColor3 = C.text, LayoutOrder = 1, Parent = top })
		HunterUi.bar(top, { value = (bk.have or 0) / math.max(1, bk.total or 1), color = GOLD, height = 10, order = 2 })
		Kit.text({ Name = "BookNote", Text = "No single life can fill it. Every section pays your houses at 25, 50, 75 and 100 percent: renown, perks for the next life, wearables, titles.", FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, Parent = top })
		local grid = new("Frame", { Name = "Sections", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
			new("UIGridLayout", { CellSize = UDim2.new(if narrow then 1 else 0.5, -8, 0, 88), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, s in bk.sections or {} do
			-- (its next milestone; all four are on its own page)
			local nextMark = nil
			for _, mk in s.marks or {} do
				if not nextMark and not (mk.claimed or mk.reached) then
					nextMark = mk
				end
			end
			HunterUi.entry({
				parent = grid, name = "Open_" .. s.id, order = i, size = UDim2.fromScale(1, 1), seal = { icon = SECTION_ICON[s.id], color = GOLD, on = s.have > 0, size = 52 },
				title = s.name, sub = string.format("%d of %d found", s.have, s.total), value = s.have / math.max(1, s.total), barColor = GOLD,
				foot = if nextMark then string.format("At %d%%: %s", nextMark.at, nextMark.text or "") else "Complete",
				onClick = function()
					section = s.id
					all = false
					render()
				end,
			})
		end
	end

	-- ── RECORDS ──
	local function recordsPage()
		local have, total = 0, 0
		for _, r in view.records or {} do
			total += 1
			if r.have then
				have += 1
			end
		end
		local top = card(GOLD)
		Kit.text({ Name = "RecordsTotal", Text = string.format("<b>%d of %d</b> Hunter Records set", have, total), FontFace = F.uiMedium, TextSize = 17, TextColor3 = C.text, LayoutOrder = 1, Parent = top })
		HunterUi.bar(top, { value = have / math.max(1, total), color = GOLD, height = 8, order = 2 })
		Kit.text({ Name = "RecordsNote", Text = "Set once, kept for every house. Each is counted when a life ends.", FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, Parent = top })
		local grid = new("Frame", { Name = "Records", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
			new("UIGridLayout", { CellSize = UDim2.new(if narrow then 1 else 0.5, -8, 0, 84), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local left, hidden = FEW, 0
		for i, r in view.records or {} do
			if not r.have then
				if left <= 0 and not all then
					hidden += 1
					continue
				end
				left -= 1
			end
			local seal = table.clone(RECORD_SEAL[r.id] or { icon = "act.trophy" })
			seal.color = GOLD
			HunterUi.entry({
				parent = grid, name = "Record_" .. r.id, order = if r.have then i else 100 + i, on = r.have == true, size = UDim2.fromScale(1, 1), seal = seal, tall = true,
				title = r.name, sub = r.desc, foot = (if r.have then "Set" else "Gives") .. (if (r.renown or 0) > 0 then string.format("  ·  +%d renown", r.renown) else "") .. (if r.perk then "  ·  perk: " .. r.perk else ""),
			})
		end
		if hidden > 0 then
			HunterUi.more(body, nextOrder(), hidden, "to set", function()
				all = true
				render()
			end)
		end
	end

	-- ── HOUSES ──
	local function housesPage()
		local houses = view.houses or {}
		if #houses == 0 then
			Kit.empty(body, "Your houses go here, one for each surname. Every life you finish adds to its house.", nextOrder(), nil, "houses")
		end
		for _, hh in houses do
			local here = view.house and hh.name == view.house.name
			local r = card(if here then GOLD else C.stroke)
			r.Name = "House_" .. tostring(hh.name)
			Kit.text({ Name = "HouseName", Text = string.format("<b>The %s house</b>%s", hh.name, if here then "  ·  yours now" else ""), FontFace = F.uiMedium, TextSize = 14, TextColor3 = if here then GOLD else C.text, LayoutOrder = 1, Parent = r })
			local chips = Journal.chipRow(r, 2)
			Journal.chip(chips, string.upper(hh.tier or ""), GOLD, 1, here)
			Journal.chip(chips, string.format("%d renown", hh.renown or 0), GOLD, 2)
			Journal.chip(chips, string.format("%d %s", hh.lives or 0, if hh.lives == 1 then "life" else "lives"), C.sub, 3)
			if hh.best then
				Journal.chip(chips, "best: " .. hh.best .. "-rank", Theme.rankColor(hh.best), 4)
			end
			Journal.chip(chips, string.format("%d in the vault", hh.vault or 0), C.sub, 5)
		end
	end

	function render()
		for _, c in body:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		orderN = 0
		if not view then
			sub.Text = ""
			Kit.again(body, "The Legacy book didn't load.", nextOrder(), function()
				load(call("lgOpen", {}))
				render()
			end)
			m.setTab(tab)
			return
		end
		local h = view.house or {}
		local bk = view.book or {}
		sub.Text = string.format('The %s house  ·  <font color="%s"><b>%s</b></font>, %d renown  ·  collection %d%%', h.name or "unnamed", hex(GOLD), h.tier or "Unknown", h.renown or 0, bk.pct or 0)
		if tab == "collection" then
			collectionPage()
		elseif tab == "records" then
			recordsPage()
		elseif tab == "houses" then
			housesPage()
		else
			housePage()
		end
		m.setTab(tab)
	end

	for _, t in { { "house", "HOUSE" }, { "collection", "COLLECTION" }, { "records", "RECORDS" }, { "houses", "HOUSES" } } do
		m.tab(t[1], t[2], function()
			tab = t[1]
			section = nil
			all = false
			render()
		end)
	end
	for _, b in m.tabsBar:GetChildren() do
		if b:IsA("TextButton") then
			Journal.motion(b)
		end
	end
	render()

	return {
		frame = m.frame,
		setTab = function(id: string)
			tab = id
			section = nil
			render()
		end,
		section = function(id: string?)
			tab = "collection"
			section = id
			render()
		end,
	}
end

return LegacyBook
