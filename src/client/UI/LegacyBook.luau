--[[
	THE LEGACY BOOK (BitLeveling): what a player's houses carry from one life to the next
	(Games/BitLeveling/Legacy.luau and Collection.luau hold the rules; this only shows them).
		HOUSE        your house: renown and the six standings on one line (press one for what it
		             gives), and what the next life starts with: a perk, an heirloom from the
		             vault, a birthplace. One of the three is open at a time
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
	arms = "faction.blade", keeps = "misc.fight", families = "act.dumbbell", wearables = "slot.neck", relics = "act.star", gates = "act.gate", dungeons = "act.key", bosses = "misc.skull",
	regalia = "misc.bell", fates = "act.book", titles = "act.medal", crises = "act.shield", lives = "act.leaf",
}
local PICTURED = { arms = true, keeps = true, wearables = true, regalia = true }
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
	local gift = "perks" -- (which of the next life's three gifts is open: "perks" | "arm" | "place")
	local render: () -> ()

	local function load(res: any)
		if type(res) == "table" and res.legacy then
			view = res.legacy
		end
	end

	local orderN = 0
	local function nextOrder(): number
		orderN += 1
		return orderN
	end
	local function heading(text: string)
		Kit.section(body, text, nextOrder())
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
	-- how well the house is known: its name, its renown, and the six standings on one line. A press
	-- on a standing says what it gives; to begin with, the next one
	local function standing(h: any)
		local plate = new("Frame", { Name = "Standing", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 178 else 172), LayoutOrder = nextOrder(), Parent = body })
		Kit.cut(plate, { color = C.panelHi, tint = GOLD, cut = 14, lineAlpha = 0.7, zIndex = 0 })
		local function words(props: any): any
			local d: any = { BackgroundTransparency = 1, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 3, Parent = plate }
			for k, v in props do
				d[k] = v
			end
			return new("TextLabel", d)
		end
		words({ Name = "House", Text = string.format("The %s house", h.name or "unnamed"), FontFace = F.title, TextSize = if narrow then (if #(h.name or "unnamed") > 6 then 17 else 22) else 28, TextColor3 = C.text, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, if narrow then -104 else -140, 0, 32) })
		words({ Name = "Lives", Text = string.format("%d %s%s  ·  %d %s", h.lives or 0, if h.lives == 1 then "life" else "lives", if (view.lives or 0) > (h.lives or 0) then string.format(" here, %d in all", view.lives) else "", view.quests or 0, if view.quests == 1 then "quest" else "quests"), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -140, 0, 16) })
		words({ Name = "Renown", Text = tostring(h.renown or 0), FontFace = F.title, TextSize = 34, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 6), Size = UDim2.fromOffset(120, 36) })
		words({ Name = "RenownWord", Text = "renown", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 42), Size = UDim2.fromOffset(120, 16) })

		local tiers = view.tiers or {}
		local n = math.max(2, #tiers)
		local at, nextI = 1, nil
		for i, t in tiers do
			if t.reached then
				at = i
			elseif not nextI then
				nextI = i
			end
		end
		local line = new("Frame", { Name = "Ladder", BackgroundTransparency = 1, Position = UDim2.fromOffset(if narrow then 30 else 48, 76), Size = UDim2.new(1, if narrow then -60 else -96, 0, 44), ZIndex = 3, Parent = plate })
		local track = new("Frame", { Name = "Track", BackgroundColor3 = C.shade, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 7), Size = UDim2.new(1, 0, 0, 4), ZIndex = 3, Parent = line })
		local from = if tiers[at] then tiers[at].at else 0
		local to = if nextI then tiers[nextI].at else from
		local part = if to > from then math.clamp(((h.renown or 0) - from) / (to - from), 0, 1) else 0
		new("Frame", { Name = "Fill", BackgroundColor3 = GOLD, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp((at - 1 + part) / (n - 1), 0, 1), 1), ZIndex = 4, Parent = track })
		local says = words({ Name = "Gives", Text = "", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, 130), Size = UDim2.new(1, -32, 0, if narrow then 42 else 34) })
		local nodes = {}
		local function pick(i: number)
			local t = tiers[i]
			if not t then
				return
			end
			for k, node in nodes do
				node.ring.Transparency = if k == i then 0.1 else 1
				-- (on a phone only the one it speaks of has its name: six don't fit side by side)
				node.word.Visible = not narrow or k == i
			end
			local short = t.at - (h.renown or 0)
			says.Text = string.format("<b>%s</b>, %s. %s", t.name, if t.reached then (if t.name == h.tier then "where your house stands" else "reached") else string.format('<font color="%s">%d more renown</font>', hex(GOLD), short), t.unlock or "")
		end
		for i, t in tiers do
			local b = new("TextButton", { Name = "Tier_" .. i, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new((i - 1) / (n - 1), 0, 0, -13), Size = UDim2.fromOffset(if narrow then 44 else 92, 58), ZIndex = 5, Parent = line })
			local here = t.name == h.tier
			local size = if here then 18 else 12
			local dot = new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(size, size), Rotation = 45, BackgroundColor3 = if t.reached then GOLD else C.panelLo, BorderSizePixel = 0, ZIndex = 6, Parent = b }, { Kit.corner(3) })
			if not t.reached then
				Kit.stroke(C.faint, 1, 0.3).Parent = dot
			end
			local ring = new("UIStroke", { Color = C.text, Thickness = 1.5, Transparency = 1, Parent = new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(size + 8, size + 8), Rotation = 45, BackgroundTransparency = 1, ZIndex = 6, Parent = b }, { Kit.corner(3) }) })
			local word = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 39), Size = UDim2.fromOffset(92, 16), Text = t.name, FontFace = if here then F.uiBold else F.uiMedium, TextSize = 12, TextColor3 = if here then GOLD elseif t.reached then C.text else C.sub, ZIndex = 6, Parent = b })
			nodes[i] = { ring = ring, word = word }
			b.MouseEnter:Connect(function()
				word.TextColor3 = C.text
			end)
			b.MouseLeave:Connect(function()
				word.TextColor3 = if here then GOLD elseif t.reached then C.text else C.sub
			end)
			b.Activated:Connect(function()
				pick(i)
			end)
		end
		pick(nextI or at)
	end

	-- what the house hands to its next life: three things side by side, and under them the choices of
	-- the one that is open
	local function tierAt(field: string): string
		-- (where a thing begins, said the same way on all three)
		for _, t in view.tiers or {} do
			if string.find(string.lower(t.unlock or ""), field, 1, true) then
				return string.format("Opens at %s, %d renown", t.name, t.at)
			end
		end
		return "Opens later"
	end
	local function perkRows(slots: number, chosen: { any })
		note(if slots > 0 then string.format("Your next life starts with %d of these. Press one to take it or put it back.", slots) else tierAt("starting perk") .. ". Perks are found by playing: quests, records and the collection.")
		local grid = new("Frame", { Name = "Perks", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
			new("UIGridLayout", { CellSize = UDim2.new(if narrow then 1 else 0.5, -4, 0, 68), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local left, hidden = 4, 0
		for i, p in view.perks or {} do
			if not p.unlocked then
				if left <= 0 and not all then
					hidden += 1
					continue
				end
				left -= 1
			end
			HunterUi.entry({
				parent = grid, name = "Perk_" .. p.id, order = (if p.chosen then 0 elseif p.unlocked then 100 else 200) + i, on = p.unlocked == true, size = UDim2.fromScale(1, 1), picked = p.chosen,
				seal = { icon = if p.chosen then "act.medal" elseif p.unlocked then "act.star" else "misc.lock", color = if p.chosen then GOLD else PERK, size = 44 },
				title = p.name .. (if p.chosen then '  <font color="' .. hex(GOLD) .. '">chosen</font>' else ""), sub = (if p.unlocked then "" else "Not found yet. ") .. (p.desc or ""), tall = true,
				onClick = if p.unlocked and slots > 0
					then function()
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
					end
					else nil,
			})
		end
		if hidden > 0 then
			HunterUi.more(body, nextOrder(), hidden, "to find", function()
				all = true
				render()
			end)
		end
	end
	local function armRows(h: any, vault: { any })
		if not h.heirloom then
			note(tierAt("heirloom") .. string.format(". Then one legendary arm from the house's vault is handed to the next life on license day. In the vault now: %d.", #vault))
		elseif #vault == 0 then
			note("The vault is empty. The legendary arms a life holds when it ends are kept here, and one of them can go to the next life.")
		else
			note("One arm from the vault arrives on the next life's license day.")
		end
		for i, item in vault do
			HunterUi.entry({
				parent = body, name = "Heirloom_" .. item.index, order = nextOrder(), size = UDim2.new(1, 0, 0, 68), picked = item.chosen,
				seal = { item = string.format("%s_%d", item.base, item.stars or 1), color = GOLD, size = 48 },
				title = string.format('%s  <font color="%s">%s</font>', item.name or item.base, hex(GOLD), string.rep("★", item.stars or 1)),
				sub = (if item.from then "Carried by " .. tostring(item.from) .. ". " else "") .. (if item.chosen then "Goes to your next life." elseif h.heirloom then "Press to hand it down." else ""),
				onClick = if h.heirloom
					then function()
						choose({ heirloom = if item.chosen then 0 else item.index })
					end
					else nil,
			})
		end
	end
	local function placeRow(h: any)
		if not h.birthplace then
			note(tierAt("next life is born") .. ". Until then a life is born anywhere, as fate has it.")
			return
		end
		note("Where the next life is born: anywhere, as fate has it, or here.")
		local row = Journal.chipRow(body, nextOrder(), "Birthplaces")
		local function place(id: string?, name: string, on: boolean, order: number)
			local b = Kit.button({
				name = "Born_" .. (id or "any"), text = name, style = if on then "primary" else "secondary", cut = false, textSize = 13,
				size = UDim2.fromOffset(#name * 8 + 28, 40), order = order, zIndex = 4, parent = row,
				onClick = function()
					choose({ birthplace = id or "" })
				end,
			})
			b.LayoutOrder = order
		end
		place(nil, "Anywhere", view.birthplace == nil, 0)
		for i, d in view.districts or {} do
			place(d.id, d.name, d.chosen, i)
		end
	end

	local function housePage()
		local h = view.house or {}
		standing(h)
		heading("WHAT YOUR NEXT LIFE STARTS WITH")
		local slots = h.perkSlots or 0
		local chosen, names = {}, {}
		for _, p in view.perks or {} do
			if p.chosen then
				table.insert(chosen, p.id)
				table.insert(names, p.name)
			end
		end
		local vault = view.vault or {}
		local arm, born = nil, nil
		for _, item in vault do
			if item.chosen then
				arm = item.name or item.base
			end
		end
		for _, d in view.districts or {} do
			if d.chosen then
				born = d.name
			end
		end
		local three = new("Frame", { Name = "Gifts", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
			new("UIGridLayout", { CellSize = if narrow then UDim2.new(1, 0, 0, 60) else UDim2.new(1 / 3, -6, 0, 68), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, g in {
			{ id = "perks", icon = "act.star", name = "Starting perk", now = if slots <= 0 then tierAt("starting perk") elseif #names > 0 then table.concat(names, ", ") else string.format("Choose %d", slots), open = slots > 0, set = #names > 0 },
			{ id = "arm", icon = "faction.blade", name = "Heirloom", now = if not h.heirloom then tierAt("heirloom") elseif arm then arm elseif #vault == 0 then "The vault is empty" else string.format("Choose from %d", #vault), open = h.heirloom == true, set = arm ~= nil },
			{ id = "place", icon = "act.map", name = "Birthplace", now = if not h.birthplace then tierAt("next life is born") else born or "Anywhere", open = h.birthplace == true, set = born ~= nil },
		} do
			HunterUi.entry({
				parent = three, name = "Gift_" .. g.id, order = i, on = g.open, size = UDim2.fromScale(1, 1), picked = gift == g.id,
				seal = { icon = if g.open then g.icon else "misc.lock", color = if g.set then GOLD else C.sub, size = 40 }, title = g.name, sub = g.now,
				onClick = function()
					gift = g.id
					all = false
					render()
				end,
			})
		end
		if gift == "arm" then
			armRows(h, vault)
		elseif gift == "place" then
			placeRow(h)
		else
			perkRows(slots, chosen)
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
			local backRow = new("Frame", { Name = "Back", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, Kit.thumb()), LayoutOrder = nextOrder(), Parent = body }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			Kit.button({ name = "BackToBook", text = "ALL SECTIONS", plain = true, textSize = 13, size = UDim2.fromOffset(140, Kit.thumb()), zIndex = 4, parent = backRow, onClick = function()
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
					seal = { item = if PICTURED[s.id] and e.have and not e.pending then (if s.id == "arms" or s.id == "keeps" then "w_" .. e.id .. "_1" else e.pic or e.id) else nil, icon = if e.have then SECTION_ICON[s.id] else "misc.lock", color = GOLD },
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
			new("UIGridLayout", { CellSize = UDim2.new(if narrow then 1 else 0.5, -8, 0, if narrow then 100 else 88), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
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
				footTall = narrow, -- (a phone: what it pays takes two lines, it was cut)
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
			new("UIGridLayout", { CellSize = UDim2.new(if narrow then 1 else 0.5, -8, 0, 92), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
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
		if not view then
			return -- (a tab asked for before the answer: it opens on it)
		end
		for _, c in body:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		orderN = 0
		local h = view.house or {}
		local bk = view.book or {}
		-- (a phone's line is short: the house is named right under it)
		local wide = Kit.measure(sub, "AbsoluteSize").X
		sub.Text = if wide > 1 and wide < 420 then string.format('<font color="%s"><b>%s</b></font>, %d renown  ·  collection %d%%', hex(GOLD), h.tier or "Unknown", h.renown or 0, bk.pct or 0) else string.format('The %s house  ·  <font color="%s"><b>%s</b></font>, %d renown  ·  collection %d%%', h.name or "unnamed", hex(GOLD), h.tier or "Unknown", h.renown or 0, bk.pct or 0)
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

	for _, t in { { "house", "HOUSE" }, { "collection", "COLLECTION" }, { "records", "RECORDS" }, { "houses", "ALL HOUSES" } } do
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
	m.setTab(tab)
	Kit.ask({ parent = body, shape = "rows", closed = function()
		return open ~= m.frame
	end, ask = function()
		local res, why = Kit.good(call("lgOpen", {}))
		return if res and res.legacy then res else nil, why
	end, show = function(res)
		load(res)
		render()
	end })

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
