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

local GOLD = Color3.fromRGB(255, 206, 110)
local INK = Color3.fromRGB(236, 196, 120)
local GOOD = Color3.fromRGB(122, 194, 140)
local PERK = Color3.fromRGB(200, 150, 255)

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
	local m = HunterUi.modal(gui, { name = "LegacyBook", title = "THE LEGACY BOOK", color = GOLD, maxSize = Vector2.new(880, 720), zIndex = 25, onClose = LegacyBook.close })
	local sub, body = m.sub, m.body
	open = m.frame
	local narrow = false
	pcall(function()
		narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
	end)

	local view: any = nil
	local tab = o.tab or "house"
	local section: string? = nil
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
		Kit.text({ Name = "Heading", Text = text, FontFace = F.display, TextSize = 15, TextColor3 = color or GOLD, LayoutOrder = nextOrder(), Parent = body })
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
		HunterUi.glow(top, GOLD, 0.1)
		Kit.text({ Name = "House", Text = string.format("The %s house", h.name or "unnamed"), FontFace = F.title, TextSize = 24, TextColor3 = GOLD, LayoutOrder = 1, Parent = top })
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
			local cell = new("Frame", { Name = "Tier_" .. i, BackgroundColor3 = if here then Color3.fromRGB(52, 40, 18) else C.panelHi, BackgroundTransparency = if t.reached then 0 else 0.4, LayoutOrder = i, Parent = ladder }, {
				Kit.corner(8),
				Kit.padding(6, 8, 6, 8),
				Kit.stroke(if here then GOLD elseif t.reached then INK else C.stroke, if here then 1.5 else 1, if t.reached then 0.3 else 0.6),
				new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			Kit.text({ Name = "Name", Text = string.format('<b>%s</b> · <font color="%s">%d</font>%s', t.name, hex(C.faint), t.at, if t.reached then " (reached)" else ""), FontFace = F.uiMedium, TextSize = 13, TextColor3 = if t.reached then GOLD else C.sub, LayoutOrder = 1, Parent = cell })
			Kit.text({ Name = "Unlock", Text = t.unlock or "", FontFace = F.ui, TextSize = 11, TextColor3 = if t.reached then C.text else C.faint, LayoutOrder = 2, Parent = cell })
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
				BackgroundColor3 = if p.chosen then Color3.fromRGB(52, 40, 18) else C.panelHi,
				BackgroundTransparency = if p.unlocked then 0 else 0.45,
				LayoutOrder = i,
				Parent = grid,
			}, { Kit.corner(8), Kit.stroke(color, if p.chosen then 1.5 else 1, if p.unlocked then 0.3 else 0.7), Kit.padding(6, 10, 6, 10), new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
			Kit.text({ Name = "Name", Text = string.format("<b>%s</b>%s", p.name, if p.chosen then "  ·  CHOSEN" elseif not p.unlocked then "  ·  not yet found" else ""), FontFace = F.uiMedium, TextSize = 13, TextColor3 = color, LayoutOrder = 1, Parent = b })
			Kit.text({ Name = "Desc", Text = p.desc or "", FontFace = F.ui, TextSize = 11, TextColor3 = if p.unlocked then C.sub else C.faint, LayoutOrder = 2, Parent = b })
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
			note("The vault is empty. A legendary arm a life holds when it ends goes into it.")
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
					BackgroundColor3 = if on then GOLD else C.panelHi,
					Text = name,
					TextColor3 = if on then C.onAccent else C.text,
					FontFace = F.uiMedium,
					TextSize = 12,
					LayoutOrder = order,
					Parent = row,
				}, { Kit.round(), Kit.padding(0, 10, 0, 10), Kit.stroke(if on then GOLD else C.stroke, 1, 0.4) })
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
			Journal.button(backRow, "BackToBook", "‹ ALL SECTIONS", INK, true, function()
				section = nil
				render()
			end)
			local top = card(if s.pct >= 100 then GOLD else INK)
			Kit.text({ Name = "SectionName", Text = string.format("<b>%s</b>  ·  %d of %d  ·  %d%%", s.name, s.have, s.total, s.pct), FontFace = F.uiMedium, TextSize = 16, TextColor3 = C.text, LayoutOrder = 1, Parent = top })
			HunterUi.bar(top, { value = s.have / math.max(1, s.total), color = if s.pct >= 100 then GOLD else INK, height = 8, order = 2 })
			markChips(top, s, 3)
			local cellW = if narrow then 0.5 else 0.25
			local grid = new("Frame", { Name = "Entries", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
				new("UIGridLayout", { CellSize = UDim2.new(cellW, -6, 0, 54), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			for i, e in s.entries or {} do
				local cell = new("Frame", { Name = "Entry_" .. tostring(e.id), BackgroundColor3 = if e.have then C.panelHi else C.panelLo, BackgroundTransparency = if e.have then 0 else 0.3, LayoutOrder = i, Parent = grid }, {
					Kit.corner(6),
					Kit.stroke(if e.have then (if e.pending then C.sub else INK) else C.stroke, 1, if e.have then 0.4 else 0.75),
					Kit.padding(4, 8, 4, 8),
				})
				new("TextLabel", {
					Name = "Name",
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 30),
					Text = if e.have then e.name else "? ? ?",
					TextWrapped = true,
					TextYAlignment = Enum.TextYAlignment.Top,
					TextXAlignment = Enum.TextXAlignment.Left,
					FontFace = F.uiBold,
					TextSize = 12,
					TextColor3 = if e.have then C.text else C.faint,
					Parent = cell,
				})
				new("TextLabel", {
					Name = "Sub",
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(0, 30),
					Size = UDim2.new(1, 0, 0, 14),
					Text = if e.have and e.pending then "found · catalog pending" elseif e.have then (e.sub or "found") else (e.sub or "not yet found"),
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					FontFace = F.ui,
					TextSize = 11,
					TextColor3 = if e.have then C.sub else C.faint,
					Parent = cell,
				})
			end
			return
		end
		-- the whole book
		local top = card(GOLD)
		Kit.text({ Name = "BookTotal", Text = string.format("<b>%d of %d</b> found across every life  ·  %d%%", bk.have or 0, bk.total or 0, bk.pct or 0), FontFace = F.uiMedium, TextSize = 16, TextColor3 = C.text, LayoutOrder = 1, Parent = top })
		HunterUi.bar(top, { value = (bk.have or 0) / math.max(1, bk.total or 1), color = GOLD, height = 10, order = 2 })
		Kit.text({ Name = "BookNote", Text = "No single life can fill it. Every section pays your houses at 25, 50, 75 and 100 percent: renown, perks for the next life, wearables, titles.", FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, Parent = top })
		for _, s in bk.sections or {} do
			local r = card(if s.pct >= 100 then GOLD else C.stroke)
			r.Name = "Section_" .. s.id
			local head = new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 1, Parent = r })
			new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.new(1, -110, 1, 0), Text = s.name, TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.uiBold, TextSize = 15, TextColor3 = if s.pct >= 100 then GOLD else C.text, Parent = head })
			new("TextLabel", { Name = "Count", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 110, 1, 0), Text = string.format("%d / %d  ·  %d%%", s.have, s.total, s.pct), TextXAlignment = Enum.TextXAlignment.Right, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, Parent = head })
			HunterUi.bar(r, { value = s.have / math.max(1, s.total), color = if s.pct >= 100 then GOLD else INK, height = 7, order = 2 })
			markChips(r, s, 3)
			local act = new("Frame", { Name = "Actions", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 4, Parent = r }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = if narrow then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			Journal.button(act, "Open_" .. s.id, "OPEN", INK, true, function()
				section = s.id
				render()
			end)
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
		Kit.text({ Name = "RecordsTotal", Text = string.format("<b>%d of %d</b> Hunter Records set", have, total), FontFace = F.uiMedium, TextSize = 16, TextColor3 = C.text, LayoutOrder = 1, Parent = top })
		HunterUi.bar(top, { value = have / math.max(1, total), color = GOLD, height = 8, order = 2 })
		Kit.text({ Name = "RecordsNote", Text = "Set once, kept for every house. Each is counted when a life ends.", FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, Parent = top })
		local grid = new("Frame", { Name = "Records", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
			new("UIGridLayout", { CellSize = UDim2.new(if narrow then 1 else 0.5, -6, 0, 76), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, r in view.records or {} do
			local color = if r.have then GOLD else C.faint
			local cell = new("Frame", { Name = "Record_" .. r.id, BackgroundColor3 = if r.have then Color3.fromRGB(46, 36, 18) else C.panelHi, BackgroundTransparency = if r.have then 0 else 0.35, LayoutOrder = if r.have then i else 100 + i, Parent = grid }, {
				Kit.corner(8),
				Kit.stroke(color, 1, if r.have then 0.3 else 0.7),
				Kit.padding(6, 10, 6, 10),
				new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			Kit.text({ Name = "Name", Text = string.format("<b>%s</b>%s", r.name, if r.have then " (have)" else ""), FontFace = F.uiMedium, TextSize = 13, TextColor3 = if r.have then GOLD else C.text, LayoutOrder = 1, Parent = cell })
			Kit.text({ Name = "Desc", Text = r.desc or "", FontFace = F.ui, TextSize = 11, TextColor3 = C.sub, LayoutOrder = 2, Parent = cell })
			Kit.text({ Name = "Pays", Text = string.format("+%d renown%s", r.renown or 0, if r.perk then "  ·  perk: " .. r.perk else ""), FontFace = F.ui, TextSize = 11, TextColor3 = if r.have then INK else C.faint, LayoutOrder = 3, Parent = cell })
		end
	end

	-- ── HOUSES ──
	local function housesPage()
		local houses = view.houses or {}
		if #houses == 0 then
			note("No house has finished a life yet. Every life you finish adds to its house: the surname it carried.")
		end
		for _, hh in houses do
			local here = view.house and hh.name == view.house.name
			local r = card(if here then GOLD else C.stroke)
			r.Name = "House_" .. tostring(hh.name)
			Kit.text({ Name = "HouseName", Text = string.format("<b>The %s house</b>%s", hh.name, if here then "  ·  yours now" else ""), FontFace = F.uiMedium, TextSize = 15, TextColor3 = if here then GOLD else C.text, LayoutOrder = 1, Parent = r })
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
			note("The Legacy book is out of reach right now. Try again in a moment.")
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
