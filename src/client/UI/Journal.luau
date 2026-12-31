--[[
	THE HUNTER'S JOURNAL (BitLeveling): the quest log of a life, from a notebook at seven to the
	last page in twilight (Games/BitLeveling/Journey.luau runs the quests; this only shows them).
		MAIN     the story spine: growing up, the licence, the Gate trials E to S, the Second
		         Measure, guild ranks, a name of your own, the national crises, twilight
		SIDE     everything around it: your class, Gate lore, people, places, the Archive,
		         arms, strange Gates, boss rooms, rivals and auctions, the Forge, fortune, the
		         live city, the Hunter's chapters, training
		LEGACY   your house: its renown and tier, what this life has found (titles, relics,
		         wearables), the collection book's progress, and the way into the Legacy book
	A quest is READY (claim it: a stamp, a banner, the rewards), IN PROGRESS (its goals as bars),
	COMING UP (the next of its arc, and what it waits on) or DONE. Rewards are chips; a legendary
	arm, a relic or a wearable also shows as a tile (a live 3D model through UI/ItemPreview when
	that module is there, else an icon). A wearable the catalog doesn't hold yet says so.
	The server does every check (server/HunterJourney): jnOpen, jnClaim { id, pick }, jnSeen.
		Journal.open(gui, call, opts?) -> handle { setTab(id), claim(id, pick?), render() }
		    opts: tab ("main" | "side" | "legacy"), toast, celebrate(title, sub, color),
		          openBook(tab?) (the Legacy book)
		Journal.close()
		Journal.attach({ ctx, hud, gui, call, toast })   a JOURNAL button on a life's screen,
		    and ctx.actions.openJournal / openLegacy
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local Tip = require(script.Parent:WaitForChild("Tip"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new
local Motion: any = nil
pcall(function()
	local mod = script.Parent:FindFirstChild("Motion")
	if mod then
		Motion = require(mod :: any)
	end
end)

local Journal = {}
local FEW = { ready = 4, active = 4, locked = 3, done = 3, lapsed = 2 }
local open: Frame? = nil
local callRef: any = nil

-- the 3D preview (another screen's module): used when it's there, never waited on
local Preview: any = false
local function preview(): any
	if Preview == false then
		Preview = nil
		pcall(function()
			local m = script.Parent:FindFirstChild("ItemPreview")
			if m then
				Preview = require(m :: any)
			end
		end)
	end
	return Preview
end

local GOLD = C.money -- (what is ready, what is won: the one gold, never an edge)
local WHITE = Color3.new(1, 1, 1)
local TWILIGHT = Theme.tint.violet
local KIND = {
	weapon = { word = "ARM", color = GOLD },
	relic = { word = "RELIC", color = Theme.tint.orange },
	wearable = { word = "WEAR", color = Theme.tint.blue },
	title = { word = "TITLE", color = Theme.tint.gold },
	perk = { word = "NEXT LIFE", color = Theme.tint.violet },
	money = { word = "WON", color = Theme.tint.gold },
	stats = { word = "STATS", color = Theme.tint.green },
	renown = { word = "RENOWN", color = GOLD },
	favour = { word = "GUILD", color = Theme.tint.green },
	mats = { word = "MATS", color = Theme.tint.blue },
	codex = { word = "ARCHIVE", color = Theme.tint.violet },
}
local STATE = {
	ready = { word = "READY", color = GOLD },
	active = { word = "IN PROGRESS", color = Theme.tint.blue },
	locked = { word = "COMING UP", color = Theme.tint.faint },
	done = { word = "DONE", color = Theme.tint.green },
	lapsed = { word = "LAPSED", color = Theme.tint.faint },
}
local function bandColor(band: number?): Color3
	if band == nil or band == 0 then
		return Theme.tint.silver
	elseif band >= 7 then
		return TWILIGHT
	end
	return Theme.rankColors[band] or C.sub
end
local function rgb(t: any, fallback: Color3): Color3
	if type(t) == "table" and t[1] then
		return Color3.fromRGB(t[1], t[2], t[3])
	end
	return fallback
end
local function hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

function Journal.close()
	if open then
		pcall(function()
			(open :: Frame):Destroy()
		end)
		open = nil
		-- the new rows have been seen
		if callRef then
			local c = callRef
			callRef = nil
			task.spawn(function()
				pcall(c, "jnSeen", {})
			end)
		end
	end
end

-- ── pieces any screen of the Journey can use (the Legacy book uses them too) ───────────────
-- a small chip: a reward, a state, a band
function Journal.chip(parent: Instance, text: string, color: Color3, order: number?, filled: boolean?): TextLabel
	local chip = new("TextLabel", {
		Name = "Chip",
		BackgroundColor3 = C.panelHi:Lerp(color, if filled then 0.3 else 0.12),
		Size = UDim2.new(0, 0, 0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = text,
		RichText = true,
		FontFace = F.uiMedium,
		TextSize = 12,
		TextColor3 = if filled then C.text else color,
		LayoutOrder = order or 0,
		Parent = parent,
	}, { Kit.corner(5), Kit.padding(0, 8, 0, 8) })
	return chip
end
-- a reward line as a chip: its kind's word in its color, then what it is
function Journal.rewardChip(parent: Instance, line: any, order: number): Frame
	local k = KIND[line.kind] or { word = string.upper(line.kind or "?"), color = C.sub }
	local color = if line.kind == "relic" then rgb(line.color, k.color) else k.color
	local edge = if line.missing then C.crimsonHi else color
	-- (the chip's word says what kind it is: "Title: ", "Relic: " and the like go)
	local what = string.gsub(line.text or "", "^[%a%-]+[%a ]*: ", "", 1)
	if line.pending then
		what ..= ' <font color="' .. Kit.tone.sub .. '">(catalog pending)</font>'
	end
	-- its kind's word, then what it is: two labels with room between them
	local chip = new("Frame", {
		Name = "Chip",
		BackgroundColor3 = C.panelLo,
		BackgroundTransparency = 0.05,
		Size = UDim2.new(0, 0, 0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = order or 0,
		Parent = parent,
	}, {
		Kit.corner(5),
		Kit.padding(0, 8, 0, 8),
		Kit.stroke(edge, 1, if line.missing then 0.5 else 1),
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
	})
	for i, words in { "<b>" .. k.word .. "</b>", what } do
		new("TextLabel", {
			Name = if i == 1 then "Kind" else "What",
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = words,
			RichText = true,
			FontFace = F.uiMedium,
			TextSize = 12,
			TextColor3 = if i == 1 then color elseif line.missing then edge else C.text,
			LayoutOrder = i,
			Parent = chip,
		})
	end
	return chip
end
-- a row of chips that wraps
function Journal.chipRow(parent: Instance, order: number, name: string?): Frame
	return new("Frame", {
		Name = name or "Chips",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		Parent = parent,
	}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
end
-- a button in the Hunter style (enabled: filled with its color)
function Journal.button(parent: Instance, name: string, text: string, color: Color3, enabled: boolean, onClick: () -> (), order: number?, sound: string?): TextButton
	local b = new("TextButton", {
		Name = name,
		AutoButtonColor = false,
		Size = UDim2.fromOffset(0, Kit.thumb()),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = (Kit.face(color, enabled)),
		Text = text,
		TextColor3 = select(2, Kit.face(color, enabled)),
		FontFace = F.display,
		TextSize = 13,
		LayoutOrder = order or 1,
		Parent = parent,
	}, { Kit.corner(8), Kit.padding(0, 16, 0, 16) })
	if enabled then
		b.MouseEnter:Connect(function()
			b.BackgroundColor3 = (Kit.face(color, true)):Lerp(WHITE, 0.14)
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundColor3 = (Kit.face(color, true))
		end)
	end
	-- (UI/Motion) the lift, the squash, the ripple and the click every button has; a press runs
	-- once (no double claim), and a disabled one says no
	if Motion then
		Motion.attach(b, { sound = sound or "confirm" })
		Motion.setEnabled(b, enabled)
	end
	b.Activated:Connect(function()
		if not enabled then
			return
		end
		if Motion then
			Motion.run(b, onClick)
		else
			onClick()
		end
	end)
	return b
end
-- a button made elsewhere (a tab, a pill, a filter) moves like the rest
function Journal.motion(b: GuiButton, sound: string?)
	if Motion then
		pcall(Motion.attach, b, { sound = sound or "confirm" })
	end
end
-- the tile a reward shows as: a weapon's live model (or its grade badge and stars), a relic's
-- stone, a wearable's slot. nil for a reward with nothing to show.
function Journal.tile(parent: Instance, line: any, size: number, order: number?): Frame?
	if not line then
		return nil
	end
	local holder = new("Frame", {
		Name = "RewardTile",
		BackgroundColor3 = C.panelLo,
		Size = UDim2.fromOffset(size, size),
		LayoutOrder = order or 0,
		Parent = parent,
	}, { Kit.corner(10) })
	local color = (KIND[line.kind] and KIND[line.kind].color) or C.sub
	if line.kind == "weapon" then
		local P = preview()
		local shown = false
		if P and type(line.gear) == "string" and type(P.weapon) == "function" then
			shown = pcall(P.weapon, holder, line.gear, { size = UDim2.fromScale(1, 1), spin = true, frame = true, tag = true, corner = 10, name = "Model" })
		end
		if not shown then
			local badge = HunterUi.rankBadge(line.grade or "E", math.floor(size * 0.56))
			badge.AnchorPoint = Vector2.new(0.5, 0.5)
			badge.Position = UDim2.fromScale(0.5, 0.42)
			badge.Parent = holder
			local st = HunterUi.stars(line.stars or 1, 3, math.max(10, math.floor(size * 0.16)), GOLD)
			st.AnchorPoint = Vector2.new(0.5, 1)
			st.Position = UDim2.new(0.5, 0, 1, -4)
			st.Parent = holder
		end
		Kit.stroke(GOLD, 1.5, 0.3).Parent = holder
	elseif line.kind == "relic" then
		local c = rgb(line.color, color)
		local gem = new("Frame", {
			Name = "Stone",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(math.floor(size * 0.42), math.floor(size * 0.42)),
			Rotation = 45,
			BackgroundColor3 = c,
			Parent = holder,
		}, { Kit.corner(5), new("UIGradient", { Rotation = 90, Color = ColorSequence.new(c:Lerp(WHITE, 0.45), c:Lerp(Color3.new(), 0.25)) }) })
		HunterUi.glow(gem, c, 0.25)
		Kit.stroke(c, 1.5, 0.35).Parent = holder
	elseif line.kind == "wearable" then
		local P = preview()
		local shown = false
		if P and not line.pending and type(P.item) == "function" then
			shown = pcall(P.item, holder, { kind = "accessory", id = line.id }, { size = UDim2.fromScale(1, 1), spin = true, corner = 10, name = "Model" })
		end
		if not shown then
			new("TextLabel", {
				Name = "Glyph",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0.62, 0),
				Position = UDim2.fromScale(0, 0.08),
				Text = "*",
				TextScaled = true,
				FontFace = F.display,
				TextColor3 = color,
				Parent = holder,
			})
			new("TextLabel", {
				Name = "Tag",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -4),
				Size = UDim2.new(1, -6, 0, 14),
				Text = if line.pending then "SOON" else "WEAR",
				TextScaled = true,
				FontFace = F.displayMed,
				TextColor3 = if line.pending then C.faint else color,
				Parent = holder,
			})
		end
		Kit.stroke(color, 1.5, 0.35).Parent = holder
	else
		holder:Destroy()
		return nil
	end
	return holder
end
-- the first reward worth a tile
local function tileLine(lines: { any }?): any
	for _, kind in { "weapon", "relic", "wearable" } do
		for _, l in lines or {} do
			if l.kind == kind and not l.missing then
				return l
			end
		end
	end
	return nil
end
Journal.tileLine = tileLine

-- ── the screen ──────────────────────────────────────────────────────────────────────────
function Journal.open(gui: Instance, call: (string, any?) -> any, opts: any?)
	Journal.close()
	local o = opts or {}
	local m = HunterUi.modal(gui, { name = "Journal", title = "Hunter's Journal", color = C.accent, maxSize = Vector2.new(860, 720), zIndex = 25, onClose = Journal.close })
	local sub, body = m.sub, m.body
	open = m.frame
	callRef = call
	local narrow = false
	pcall(function()
		narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
	end)

	local journal: any = nil
	local legacy: any = nil
	local tab = o.tab or "main"
	local arcFilter: { [string]: string? } = {}
	local more: { [string]: number } = {} -- (how many past the first few of a group are open)
	local busy = false
	local came = false -- (the first answer is here: until then the page is the shapes of it)
	local render: () -> ()

	local function load(res: any)
		if type(res) ~= "table" then
			return
		end
		if res.journal ~= nil then
			journal = res.journal
		end
		if res.legacy ~= nil then
			legacy = res.legacy
		end
	end

	local orderN = 0
	local function nextOrder(): number
		orderN += 1
		return orderN
	end
	local function heading(text: string, color: Color3?, parent: Instance?)
		Kit.text({ Name = "Heading", Text = text, FontFace = F.display, TextSize = 14, TextColor3 = C.text, LayoutOrder = nextOrder(), Parent = parent or body })
	end
	local function note(text: string, color: Color3?)
		Kit.text({ Name = "Note", Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = color or C.sub, LayoutOrder = nextOrder(), Parent = body })
	end

	-- ── the claim moment: a card over the Journal, stamped, with what it gave ──
	local function claimMoment(row: any, lines: { string }?)
		local Z = 40
		local scrim = new("TextButton", {
			Name = "ClaimMoment",
			AutoButtonColor = false,
			Text = "",
			BackgroundColor3 = C.shade or Color3.new(),
			BackgroundTransparency = 0.25,
			Size = UDim2.fromScale(1, 1),
			ZIndex = Z,
			Parent = m.frame,
		}, { Kit.corner(12) })
		local card = new("Frame", {
			Name = "ClaimCard",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.9, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = C.panel,
			ZIndex = Z + 1,
			Parent = scrim,
		}, {
			new("UISizeConstraint", { MaxSize = Vector2.new(460, 600) }),
			Kit.corner(12),
			Kit.stroke(C.strokeHi, 1, 0.5),
			Kit.padding(18, 18, 18, 18),
			new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
		})
		Kit.text({ Name = "Kicker", Text = if row.many then "WELL DONE" elseif row.kind == "main" then "MAIN QUEST COMPLETE" else "QUEST COMPLETE", FontFace = F.display, TextSize = 14, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 1, ZIndex = Z + 2, Parent = card })
		Kit.text({ Name = "QuestName", Text = row.title or "", FontFace = F.title, TextSize = 22, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 2, ZIndex = Z + 2, Parent = card })
		local t = tileLine(row.reward)
		if row.choice and row.pickedReward then
			t = tileLine(row.pickedReward) or t
		end
		if t then
			local tl = Journal.tile(card, t, 96, 3)
			if tl then
				Kit.raise(tl, Z + 2)
			end
		end
		-- what it gave: the reward's chips (the choice taken, and a bonus earned), then the
		-- server's own words (where a weapon went, a pending wearable, a new title)
		local gave = Journal.chipRow(card, 10, "Gave")
		local listLayout = gave:FindFirstChildOfClass("UIListLayout")
		if listLayout then
			listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		end
		local shown = 0
		local function chips(ls: { any }?)
			for _, l in ls or {} do
				shown += 1
				Journal.rewardChip(gave, l, shown)
			end
		end
		chips(if row.choice and row.pickedReward then row.pickedReward else row.reward)
		if row.bonus and row.bonus.met then
			chips(row.bonus.reward)
		end
		Kit.raise(gave, Z + 2)
		for i, l in lines or {} do
			-- (only what the chips don't already say: the choice taken, a wearable on its way, a bonus)
			local says = string.find(l, "^You chose") or string.find(l, "soon", 1, true) or string.find(l, "bonus", 1, true)
			if not says then
				continue
			end
			Kit.text({ Name = "Got", Text = l, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 20 + i, ZIndex = Z + 2, Parent = card })
		end
		local foot = new("Frame", { Name = "Foot", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, Kit.thumb()), LayoutOrder = 99, ZIndex = Z + 2, Parent = card }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local function dismiss()
			if scrim.Parent then
				scrim:Destroy()
			end
		end
		local cont = Journal.button(foot, "Continue", "CONTINUE", C.accent, true, dismiss, 1, "back")
		cont.ZIndex = Z + 3
		Kit.tapOut(scrim, dismiss)
		-- (pressed on the card's top corner, clear of the words under it on a narrow card)
		local stamp = Kit.stamp(card, "CLAIMED", GOLD, { Position = UDim2.new(1, -76, 0, -22) })
		stamp.ZIndex = Z + 4
		local scale = new("UIScale", { Scale = 0.7, Parent = card })
		Kit.tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	local function claim(id: string, pick: number?)
		if busy then
			return
		end
		local row = nil
		for _, list in { (journal and journal.main) or {}, (journal and journal.side) or {} } do
			for _, r in list do
				if r.id == id then
					row = r
				end
			end
		end
		busy = true
		local res = call("jnClaim", { id = id, pick = pick })
		busy = false
		load(res)
		if res and res.ok then
			if row and pick and row.choice and row.choice[pick] then
				row.pickedReward = row.choice[pick].reward
			end
			render()
			if row then
				claimMoment(row, res.lines)
			end
			if o.celebrate and row then
				pcall(o.celebrate, "Journal", row.title, GOLD)
			end
		else
			if o.toast and res and res.error then
				o.toast(res.error, C.crimsonHi)
			end
			render()
		end
	end

	-- the rewards of many quests in one list: the same thing counted together ("20 mana crystals" twice is 40)
	local function together(rows: { any }): { any }
		local out, at = {}, {}
		for _, r in rows do
			for _, l in r.reward or {} do
				local text = string.gsub(l.text or "", "^[%a%-]+[%a ]*: ", "", 1)
				local plus, n, what = string.match(text, "^(%+?)(%d+) (.+)$")
				if what and (string.find(what, "illion") or string.find(what, "^thousand")) then
					n = nil
				end
				local key = tostring(l.kind) .. "|" .. (if n then plus .. what else text)
				local had = at[key]
				if had and n then
					had.n += tonumber(n) :: number
					had.text = plus .. had.n .. " " .. what
				elseif not had then
					had = table.clone(l)
					had.n, had.text = tonumber(n) or 0, text
					at[key] = had
					table.insert(out, had)
				end
			end
		end
		return out
	end
	-- every ready one of this page at once (the server claims them; one with a choice stays for you)
	local function claimAll(kind: string)
		if busy then
			return
		end
		local before = {}
		for _, r in (journal and journal[kind]) or {} do
			before[r.id] = r
		end
		busy = true
		local res = call("jnClaim", { all = kind })
		busy = false
		load(res)
		render()
		if res and res.ok and type(res.claimed) == "table" then
			local rows = {}
			for _, id in res.claimed do
				if before[id] then
					table.insert(rows, before[id])
				end
			end
			local got = together(rows)
			local most = {}
			for i = 1, math.min(12, #got) do
				most[i] = got[i]
			end
			claimMoment({ kind = kind, many = true, title = string.format("%d quest%s claimed", #res.claimed, if #res.claimed == 1 then "" else "s"), reward = most })
		elseif o.toast then
			o.toast((res and res.error) or "No answer. Try again.", C.crimsonHi)
		end
	end

	-- ── a quest's card ──
	local function goalLine(parent: Instance, g: any, order: number, color: Color3)
		-- (a long goal wraps onto a second line, its bar under it)
		local f = new("Frame", { Name = "Goal", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = parent }, {
			new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = f })
		new("TextLabel", {
			Name = "Label",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -74, 0, 18),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = (if g.met then "DONE: " else "") .. (g.label or ""),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			FontFace = F.uiMedium,
			TextSize = 13,
			TextColor3 = if g.met then STATE.done.color else C.text,
			Parent = top,
		})
		new("TextLabel", {
			Name = "Count",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(70, 18),
			Text = string.format("%s / %s", tostring(g.have or 0), tostring(g.need or 1)),
			TextXAlignment = Enum.TextXAlignment.Right,
			FontFace = F.uiBold,
			TextSize = 13,
			TextColor3 = if g.met then STATE.done.color else C.sub,
			Parent = top,
		})
		HunterUi.bar(f, { value = (g.have or 0) / math.max(1, g.need or 1), color = if g.met then STATE.done.color else color, height = 6, order = 2, size = UDim2.new(1, 0, 0, 6) })
	end

	local function questCard(r: any)
		local st = STATE[r.state] or STATE.locked
		local bc = bandColor(r.band)
		local edge = if r.state == "ready" then GOLD elseif r.state == "active" then bc else C.stroke
		local row = HunterUi.row(body, nextOrder(), edge, nil)
		row.Name = "Quest_" .. r.id
		if r.state == "done" or r.state == "lapsed" or r.state == "locked" then
			row.BackgroundTransparency = 0.35
		end
		-- the tile on the right (ready and in-progress quests with an item to show)
		local tl = if r.state == "ready" or r.state == "active" or r.state == "locked" then tileLine(r.reward) else nil
		if not tl and r.choice and (r.state == "ready" or r.state == "active") then
			for _, c in r.choice do
				tl = tl or tileLine(c.reward)
			end
		end
		local tileSize = if narrow then 58 else 84
		local claimable = r.state == "ready" and not r.choice
		-- (a phone: CLAIM under the words, as wide as they are, so they aren't squeezed to half the card)
		local below = claimable and narrow
		local sideW = if claimable and not below then math.max(88, if tl then tileSize else 0) elseif tl then tileSize else 0
		local col = new("Frame", { Name = "Lines", BackgroundTransparency = 1, Size = UDim2.new(1, if sideW > 0 then -(sideW + 14) else 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = row })
		Kit.padding(10, 12, 10, 12).Parent = col
		new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = col })
		local side: Frame? = nil
		if sideW > 0 then
			-- (what you get, and the press that gets it, together on the right)
			side = new("Frame", { Name = "Side", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(sideW, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = row }, { Kit.list(8, nil, Enum.HorizontalAlignment.Right), Kit.padding(0, 0, 10, 0) })
		end
		if tl then
			local t = Journal.tile(side :: Frame, tl, tileSize, 0)
			if t then
				if r.state == "locked" then
					t.BackgroundTransparency = 0.4
				end
			end
		end
		-- band, arc, state, new
		local top = Journal.chipRow(col, 1, "Top")
		-- (its rank and its arc in one quiet line; the list it stands in already says it is ready)
		Kit.text({ Name = "Arc", Text = (r.bandName or "") .. (if (r.arcName or "") ~= "" then "  ·  " .. r.arcName else ""), FontFace = F.uiMedium, TextSize = 12, TextColor3 = bc, Size = UDim2.new(0, 0, 0, 22), AutomaticSize = Enum.AutomaticSize.X, TextWrapped = false, TextYAlignment = Enum.TextYAlignment.Center, LayoutOrder = 1, Parent = top })
		if r.state ~= "active" and r.state ~= "ready" then
			Journal.chip(top, st.word, st.color, 3, r.state == "ready")
		end
		if r.new and r.state ~= "ready" then
			Journal.chip(top, "NEW", C.crimsonHi, 4, true)
		end
		if r.live then
			Journal.chip(top, "LIVE CITY", Theme.tint.teal, 5)
		end
		Kit.text({ Name = "QuestTitle", Text = r.title or "", FontFace = F.uiBold, TextSize = 17, TextColor3 = if r.state == "done" or r.state == "lapsed" then C.sub else C.text, LayoutOrder = 2, Parent = col })
		if r.state == "done" then
			Kit.text({ Name = "Done", Text = if r.at then string.format("Done at %d.", r.at) else "Done.", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 3, Parent = col })
			return
		end
		Kit.text({ Name = "Brief", Text = r.text or "", FontFace = F.serif, TextSize = 14, TextColor3 = C.sub, LayoutOrder = 3, Parent = col })
		if r.state == "locked" then
			Kit.text({ Name = "Why", Text = "Opens when: " .. (r.why or "the time is right"), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 4, Parent = col })
		elseif r.state == "lapsed" then
			Kit.text({ Name = "Why", Text = "This one passed you by. Some doors only open once a life.", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, LayoutOrder = 4, Parent = col })
			return
		else
			-- (one to claim is done: no counts and bars to read)
			for i, g in if r.state == "ready" then {} else r.goals or {} do
				goalLine(col, g, 10 + i, bc)
			end
		end
		-- what it gives
		if r.reward and #r.reward > 0 then
			local rw = Journal.chipRow(col, 30, "Reward")
			-- (a phone: the chips say it themselves; the word pushed them to a row of their own)
			if not narrow then
				Kit.caps({ Name = "RewardLabel", Text = "Reward", Size = UDim2.new(0, 60, 0, 22), TextColor3 = C.faint, LayoutOrder = 0, Parent = rw })
			end
			for i, l in r.reward do
				Journal.rewardChip(rw, l, i)
			end
		end
		if r.bonus then
			local bw = Journal.chipRow(col, 31, "Bonus")
			Kit.caps({ Name = "BonusLabel", Text = if r.bonus.met then "Bonus: done" else "Bonus", Size = UDim2.new(0, 60, 0, 22), TextColor3 = if r.bonus.met then GOLD else C.faint, LayoutOrder = 0, Parent = bw })
			Journal.chip(bw, r.bonus.label or "", if r.bonus.met then GOLD else C.sub, 1)
			for i, l in r.bonus.reward or {} do
				Journal.rewardChip(bw, l, 1 + i)
			end
		end
		-- a choice: each option with its rewards (and, when ready, its own button)
		if r.choice then
			Kit.caps({ Name = "ChoiceLabel", Text = if r.state == "ready" then "Choose one" else "You'll choose one", TextColor3 = C.accent, LayoutOrder = 40, Parent = col })
			for i, c in r.choice do
				local opt = new("Frame", { Name = "Option_" .. i, BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 40 + i, Parent = col }, {
					Kit.corner(8),
					Kit.padding(6, 8, 6, 8),
					new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
				})
				Kit.text({ Name = "OptionName", Text = c.label or "", FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, Parent = opt })
				local chips = Journal.chipRow(opt, 2)
				for j, l in c.reward or {} do
					Journal.rewardChip(chips, l, j)
				end
				if r.state == "ready" then
					local act = new("Frame", { Name = "Actions", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, Kit.thumb()), LayoutOrder = 3, Parent = opt }, {
						new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = if narrow then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
					})
					Journal.button(act, "Choose_" .. i, "CHOOSE THIS", C.accent, not busy, function()
						claim(r.id, i)
					end)
				end
			end
		elseif r.state == "ready" then
			local b = Journal.button(if below then col else side :: Frame, "Claim", "CLAIM", C.accent, not busy, function()
				claim(r.id)
			end, if below then 60 else nil)
			if below then
				b.AutomaticSize, b.Size = Enum.AutomaticSize.None, UDim2.new(1, 0, 0, Kit.thumb())
			end
		end
	end

	-- ── MAIN and SIDE ──
	local function questPage(kind: string)
		local rows = (journal and journal[kind]) or {}
		-- the arcs in this tab: a filter
		local arcs, seen = {}, {}
		for _, r in rows do
			if not seen[r.arc] then
				seen[r.arc] = true
				table.insert(arcs, { id = r.arc, name = r.arcName })
			end
		end
		table.sort(arcs, function(a, b)
			return a.name < b.name
		end)
		local filter = arcFilter[kind]
		if #arcs > 1 then
			local bar = new("ScrollingFrame", {
				Name = "Arcs",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, if narrow then 44 else 34),
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.X,
				ScrollingDirection = Enum.ScrollingDirection.X,
				ScrollBarThickness = 0,
				LayoutOrder = nextOrder(),
				Parent = body,
			}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
			local function arcButton(id: string?, text: string, order: number)
				local on = filter == id
				local face, ink = Kit.pickFace(on)
				local b = new("TextButton", {
					Name = "Arc_" .. (id or "all"),
					AutoButtonColor = false,
					Size = UDim2.fromOffset(0, if narrow then 44 else 26),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = face,
					Text = text,
					TextColor3 = ink,
					FontFace = F.displayMed,
					TextSize = 12,
					LayoutOrder = order,
					Parent = bar,
				}, { Kit.round(), Kit.padding(0, 10, 0, 10), Kit.stroke(C.accent, 1, if on then 0.3 else 1) })
				Journal.motion(b)
				if on then
					Kit.showInRow(bar, b)
				end
				b.Activated:Connect(function()
					arcFilter[kind] = id
					table.clear(more)
					render()
				end)
			end
			arcButton(nil, "ALL", 0)
			for i, a in arcs do
				arcButton(a.id, string.upper(a.name or a.id), i)
			end
		end
		-- in groups: ready, in progress, coming up, done
		local groups = { ready = {}, active = {}, locked = {}, done = {}, lapsed = {} }
		for _, r in rows do
			if filter == nil or r.arc == filter then
				table.insert(groups[r.state] or groups.locked, r)
			end
		end
		local any = false
		for _, g in {
			{ "ready", "READY TO CLAIM" },
			{ "active", "IN PROGRESS" },
			{ "locked", "COMING UP" },
			{ "done", "DONE" },
			{ "lapsed", "LAPSED" },
		} do
			local list = groups[g[1]]
			if #list > 0 then
				any = true
				local easy = 0
				for _, r in if g[1] == "ready" then list else {} do
					easy += if r.choice then 0 else 1
				end
				if easy >= 2 and filter == nil then
					-- (one press for all of them, beside the words)
					local head = new("Frame", { Name = "ReadyHead", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, Kit.thumb()), LayoutOrder = nextOrder(), Parent = body })
					Kit.text({ Name = "Heading", Text = string.format("%s (%d)", g[2], #list), FontFace = F.display, TextSize = 14, TextColor3 = C.text, TextYAlignment = Enum.TextYAlignment.Center, Size = UDim2.new(1, -140, 1, 0), AutomaticSize = Enum.AutomaticSize.None, Parent = head })
					local b = Journal.button(head, "ClaimAll", "CLAIM ALL", C.accent, not busy, function()
						claimAll(kind)
					end)
					b.AnchorPoint, b.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
				else
					heading(string.format("%s (%d)", g[2], #list), STATE[g[1]].color)
				end
				-- (a few of each, and the next dozen when asked: two hundred cards at once is a wall to
				-- read and a hitch on a phone)
				local limit = (FEW[g[1]] or 3) + (more[g[1]] or 0)
				for i, r in list do
					if i > limit then
						break
					end
					questCard(r)
				end
				if #list > limit then
					HunterUi.more(body, nextOrder(), math.min(12, #list - limit), "of " .. #list, function()
						local at = body.CanvasPosition
						more[g[1]] = (more[g[1]] or 0) + 12
						render()
						body.CanvasPosition = at
					end)
				end
			end
		end
		if not any then
			Kit.empty(body, if kind == "main" then "Your story goes here. It fills as you grow." else "Side quests go here. Friends, Gates, guilds and the Forge open them.", nextOrder(), nil, if kind == "main" then "story" else "side")
		end
	end

	-- ── LEGACY: your house, this life's finds, the book ──
	local function legacyPage()
		local lg = legacy
		if not lg then
			Kit.empty(body, "Your house's name and what it has earned go here. It starts with your first life.", nextOrder(), nil, "houses")
			return
		end
		local h = lg.house or {}
		local card = HunterUi.row(body, nextOrder(), GOLD, nil)
		Kit.padding(12, 14, 12, 14).Parent = card
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
		Kit.text({ Name = "House", Text = string.format("The %s house", h.name or "unnamed"), FontFace = F.title, TextSize = 22, TextColor3 = GOLD, LayoutOrder = 1, Parent = card })
		local tierRow = Journal.chipRow(card, 2)
		Journal.chip(tierRow, string.upper(h.tier or "Unknown"), GOLD, 1, true)
		Journal.chip(tierRow, string.format("%d renown", h.renown or 0), GOLD, 2)
		Journal.chip(tierRow, string.format("%d %s", h.lives or 0, if h.lives == 1 then "life" else "lives"), C.sub, 3)
		if h.next then
			local prev = 0
			for _, t in lg.tiers or {} do
				if t.reached then
					prev = t.at
				end
			end
			Kit.text({ Name = "NextTier", Text = string.format("%d more renown to <b>%s</b>", math.max(0, (h.nextAt or 0) - (h.renown or 0)), h.next), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, Parent = card })
			HunterUi.bar(card, { value = ((h.renown or 0) - prev) / math.max(1, (h.nextAt or 1) - prev), color = GOLD, height = 8, order = 4 })
		else
			Kit.text({ Name = "NextTier", Text = "The highest standing a house can have. Every life adds to the legend.", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, Parent = card })
		end
		-- the next life's start: what's chosen
		local chosen = {}
		for _, p in lg.perks or {} do
			if p.chosen then
				table.insert(chosen, p.name)
			end
		end
		local nextLine = string.format("Next life starts with: %s", if #chosen > 0 then table.concat(chosen, ", ") else "no perks chosen")
		if h.perkSlots and h.perkSlots > 0 then
			nextLine ..= string.format(" (up to %d)", h.perkSlots)
		end
		Kit.text({ Name = "NextLife", Text = nextLine, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, LayoutOrder = 5, Parent = card })
		local acts = new("Frame", { Name = "Actions", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 6, Parent = card }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local function book(t: string)
			if o.openBook then
				Journal.close()
				o.openBook(t)
			end
		end
		Journal.button(acts, "OpenHouse", "NEXT LIFE", C.accent, o.openBook ~= nil, function()
			book("house")
		end, 1)
		Journal.button(acts, "OpenBook", "COLLECTION", C.panelHi, o.openBook ~= nil, function()
			book("collection")
		end, 2)
		Journal.button(acts, "OpenRecords", "HUNTER RECORDS", C.panelHi, o.openBook ~= nil, function()
			book("records")
		end, 3)
		-- the collection book at a glance
		local bk = lg.book
		if bk then
			heading(string.format("THE COLLECTION BOOK · %d%%", bk.pct or 0), C.accent)
			local grid = new("Frame", { Name = "BookGlance", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = body }, {
				new("UIGridLayout", { CellSize = UDim2.new(if narrow then 0.5 else 0.25, -6, 0, 44), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			for i, s in bk.sections or {} do
				local cell = new("Frame", { Name = "Section_" .. s.id, BackgroundColor3 = C.panelHi, LayoutOrder = i, Parent = grid }, { Kit.corner(8), Kit.padding(5, 8, 5, 8) })
				-- (a phone's half-width tile: the name has the whole line, the count stands beside the bar)
				new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.new(1, if narrow then 0 else -42, 0, 16), Text = s.name, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextScaled = narrow, FontFace = F.uiBold, TextSize = 12, TextColor3 = C.text, Parent = cell }, { new("UITextSizeConstraint", { MaxTextSize = 12, MinTextSize = 12 }) })
				new("TextLabel", { Name = "Count", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, if narrow then 18 else 0), Size = UDim2.fromOffset(40, 16), Text = string.format("%d/%d", s.have, s.total), TextXAlignment = Enum.TextXAlignment.Right, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, Parent = cell })
				HunterUi.bar(cell, { value = s.have / math.max(1, s.total), color = if s.pct >= 100 then GOLD else C.accent, height = 6, position = UDim2.fromOffset(0, 24), size = UDim2.new(1, if narrow then -46 else 0, 0, 6) })
			end
		end
		-- this life's finds
		local j = journal
		if j then
			heading("THIS LIFE", C.accent)
			if j.title then
				note(string.format('Known as <font color="%s"><b>%s</b></font>.', hex(GOLD), j.title), C.text)
			end
			local function list(label: string, items: { any }, color: (any) -> Color3, text: (any) -> string)
				if #items == 0 then
					return
				end
				local r = Journal.chipRow(body, nextOrder())
				Kit.caps({ Name = "Label", Text = label, Size = UDim2.new(0, 80, 0, 22), TextColor3 = C.faint, LayoutOrder = 0, Parent = r })
				for i, it in items do
					Journal.chip(r, text(it), color(it), i)
				end
			end
			list("Titles", j.titles or {}, function()
				return GOLD
			end, function(t)
				return t.name
			end)
			list("Relics", j.relics or {}, function(rl)
				return rgb(rl.color, KIND.relic.color)
			end, function(rl)
				return rl.name
			end)
			list("Wearables", j.wearables or {}, function()
				return KIND.wearable.color
			end, function(w)
				return w.name .. (if w.pending then " (soon)" else "")
			end)
			if #(j.titles or {}) == 0 and #(j.relics or {}) == 0 and #(j.wearables or {}) == 0 then
				Kit.empty(body, "The titles, relics and wearables of this life go here. Quests give them.", nextOrder(), { "See your quests", function()
					tab = "main"
					m.setTab(tab)
					render()
				end })
			end
			if (j.renown or 0) > 0 then
				note(string.format("This life has earned your house %d renown from quests so far (more is counted when it ends).", j.renown), C.sub)
			end
		end
	end

	function render()
		if not came then
			return -- (a tab asked for before the answer: it opens on it)
		end
		for _, c in body:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		orderN = 0
		local counts = journal and journal.counts
		if counts then
			sub.Text = string.format('%d of %d quests done%s%s', counts.done or 0, counts.total or 0, if (counts.ready or 0) > 0 then string.format('  ·  <font color="%s"><b>%d ready to claim</b></font>', hex(GOLD), counts.ready) else "", if journal.title and not narrow then "  ·  " .. journal.title else "")
		else
			sub.Text = "No life in progress. Your house's legacy carries on."
		end
		if tab == "main" and journal then
			questPage("main")
		elseif tab == "side" and journal then
			questPage("side")
		else
			legacyPage()
		end
		m.setTab(tab)
	end

	local function readyIn(kind: string): number
		local n = 0
		for _, r in (journal and journal[kind]) or {} do
			if r.state == "ready" then
				n += 1
			end
		end
		return n
	end
	local function tabText(word: string, kind: string): string
		local n = readyIn(kind)
		return if n > 0 then string.format("%s (%d)", word, n) else word
	end
	Kit.ask({ parent = body, shape = "rows", closed = function()
		return open ~= m.frame
	end, ask = function()
		return Kit.good(call("jnOpen", {}))
	end, show = function(res)
		load(res)
		came = true
		if not journal then
			tab = "legacy"
		end
		if journal then
			m.tab("main", tabText("MAIN", "main"), function()
				tab = "main"
				render()
			end)
			m.tab("side", tabText("SIDE", "side"), function()
				tab = "side"
				render()
			end)
		end
		m.tab("legacy", "LEGACY", function()
			tab = "legacy"
			render()
		end)
		for _, b in m.tabsBar:GetChildren() do
			if b:IsA("TextButton") then
				Journal.motion(b)
			end
		end
		render()
	end })

	return {
		frame = m.frame,
		setTab = function(id: string)
			tab = id
			render()
		end,
		claim = claim,
		render = function()
			render()
		end,
	}
end

-- ── the button on a life's screen ───────────────────────────────────────────────────────
local hooked: any = nil
function Journal.attach(o: any)
	hooked = o
	local hud = o.hud
	local ctx = o.ctx
	local acts = (ctx and ctx.actions) or {}
	local LegacyBook = nil
	pcall(function()
		LegacyBook = require(script.Parent:WaitForChild("LegacyBook", 2) :: any)
	end)
	local function openLegacy(tab: string?)
		if LegacyBook then
			Journal.close()
			LegacyBook.open(o.gui, o.call, { tab = tab, toast = o.toast })
		end
	end
	local function openJournal(tab: string?)
		Journal.open(o.gui, o.call, {
			tab = tab,
			toast = o.toast,
			celebrate = if ctx and ctx.celebrate then function(title, text, color)
				ctx.celebrate(title, text, color)
			end else nil,
			openBook = if LegacyBook then openLegacy else nil,
		})
	end
	acts.openJournal = openJournal
	acts.openLegacy = openLegacy
	if not hud or not hud.yearStrip then
		return
	end
	-- JOURNAL on the year strip (where there's room), else in the quick bar at the top right
	local pill = new("TextButton", {
		Name = "Journal",
		AutoButtonColor = true,
		BackgroundColor3 = C.panelHi,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "JOURNAL",
		RichText = true,
		FontFace = F.display,
		TextSize = 12,
		TextColor3 = C.sub,
		LayoutOrder = 4,
		Visible = false,
		Parent = hud.yearStrip,
	}, { Kit.corner(5), Kit.padding(0, 10, 0, 10) })
	Journal.motion(pill)
	pill.Activated:Connect(function()
		openJournal()
	end)
	local quick: TextButton? = nil
	local quickSmall = false
	local shown, ready = false, 0
	local function roomy(): boolean
		return hud.yearStrip.AbsoluteSize.X >= 560
	end
	local function paint()
		local text = if ready > 0 then "JOURNAL  " .. Kit.count(ready) else "JOURNAL"
		local wide = roomy()
		pill.Text = text
		pill.Visible = shown and wide
		if quick then
			-- (on a phone: the book icon and the count)
			quick.Text = if not quickSmall then text elseif ready > 0 then Kit.count(ready) else ""
			quick.Visible = shown and not wide
		end
	end
	task.spawn(function()
		-- (the app builds its quick bar a moment after this: look for it a few times)
		local pg = o.gui and o.gui.Parent
		local bar = nil
		for _ = 1, 40 do
			local q = pg and pg:FindFirstChild("LifeSimQuickBar")
			bar = q and q:FindFirstChild("QuickBar")
			if bar then
				break
			end
			task.wait(0.25)
		end
		if not bar then
			return
		end
		-- (a phone's top bar is shared with the game's own buttons on the left: a smaller pill
		-- leaves them their corner)
		local small = false
		pcall(function()
			local w = (bar.Parent :: any).AbsoluteSize.X
			small = w > 1 and w < 700
		end)
		local b = Kit.topPill({ name = "QuickJournal", text = "JOURNAL", order = -1, visible = false, parent = bar })
		if small then
			Emblem.iconPill(b, "tab.story")
			Tip.attach(b, "Journal")
		end
		quickSmall = small
		Journal.motion(b)
		b.Activated:Connect(function()
			openJournal()
		end)
		quick = b
		paint()
	end)
	hud.yearStrip:GetPropertyChangedSignal("AbsoluteSize"):Connect(paint)
	local baseSetLife = hud.setLife
	hud.setLife = function(self: any, life: any)
		baseSetLife(self, life)
		local jr = life and life.jr
		shown = life ~= nil and life.alive == true and type(jr) == "table"
		ready = if shown then (jr.ready or 0) else 0
		paint()
	end
end
function Journal.hooked(): any
	return hooked
end
-- ask the server for the book without opening it (the life page's QUESTS tab, UI/Sheets)
function Journal.call(action: string, payload: any?): any
	return hooked and hooked.call(action, payload)
end

return Journal
