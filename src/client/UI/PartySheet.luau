--[[
	THE PARTY SCREEN (BitLeveling, v0.19): the people who follow you into the Gates, and
	everyone you could ask. Engine/Party.luau holds the rules; server/HunterParty checks and runs
	every request.

		PartySheet.open(gui, call, {
			view = <partyView>,            (optional: what the server already sent)
			onResponse = function(res),    the app applies a life response (log, life, a fight)
			toast = function(text, color),
			currency = "million won",
		})
		PartySheet.close()

	MEMBERS: up to four cards, each their R6 portrait (Hunter/R6Rig in their class's outfit for
	their rank), their rank badge in its colour (E grey, D green, C blue, B violet, A orange, S
	red and gold), class, what they do for the party, loyalty and bond bars, how they are (fine,
	hurt, down), their share and retainer, and Talk, Gift, Profile, Part ways. The places still
	free are one line of small seats. CANDIDATES: everyone else in your life old enough to ask, best odds first, with the
	odds and the reasons for them, ASK and PROFILE. Asking shows their answer: JOINED or SAID
	NO, in their own words, with a little animation. Under it all: what's happened to the party,
	and the names of the ones who didn't come back.
]]

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local NpcProfile = require(script.Parent:WaitForChild("NpcProfile"))
local Format = require(script.Parent:WaitForChild("Format"))
local F = Theme.fonts
local Kit = NpcProfile.kit
local Shared = require(script.Parent:WaitForChild("Kit")) :: any
local C = Kit.C
local make = Kit.make
local LETTERS = Kit.LETTERS

local PartySheet = {}
local current: any = nil

function PartySheet.close()
	NpcProfile.close()
	if current then
		current:Destroy()
		current = nil
	end
end

function PartySheet.isOpen(): boolean
	return current ~= nil
end

local function clear(f: Instance)
	for _, c in f:GetChildren() do
		if not (c:IsA("UIListLayout") or c:IsA("UIGridLayout") or c:IsA("UIPadding")) then
			c:Destroy()
		end
	end
end

function PartySheet.open(gui: Instance, call: (string, any?) -> any, opts: any?)
	PartySheet.close()
	opts = opts or {}
	local currency = opts.currency or "million won"
	local frame, scrim = Kit.modal(gui, "PartySheet", 980, 720, 30, PartySheet.close)
	current = scrim
	local root = scrim
	local Z = 32
	local view: any = opts.view

	local render: () -> ()
	local showResult: (any) -> ()
	local openGifts: (any, ((string?) -> ())?) -> ()

	-- a reply from the server: the app takes the life part, the screen takes the party part
	local function apply(res: any)
		if not res then
			return
		end
		if opts.onResponse then
			opts.onResponse(res)
		end
		if res.party then
			view = res.party
			Shared.keep("party", view)
		end
		if current == root and view then
			render()
			if res.result then
				showResult(res.result)
			end
		end
	end
	local function openProfile(relId: number)
		NpcProfile.open(gui, call, {
			relId = relId,
			currency = currency,
			onResponse = opts.onResponse,
			onChanged = function(res: any)
				if res and res.party then
					view = res.party
					if current == root then
						render()
					end
				end
			end,
			onResult = function(result: any)
				if current == root then
					showResult(result)
				end
			end,
			pickGift = function(p: any, done: (string?) -> ())
				openGifts(p, done)
			end,
		})
	end

	-- ── the header ──
	-- (a narrow screen: the members in a strip you swipe, each candidate's odds and buttons under
	-- their name, smaller cards for an answer and for gifts)
	local narrow = Kit.narrow(gui)
	local M = if narrow then 12 else 22
	Shared.headScene(frame, "PartySheet", if narrow then 84 else 80, 31)
	local header = make("Frame", { Name = "Header", BackgroundTransparency = 1, Position = UDim2.fromOffset(M, if narrow then 10 else 14), Size = UDim2.new(1, -M * 2, 0, if narrow then 72 else 62), ZIndex = Z }, frame)
	local title = Kit.label(header, { Name = "Title", RichText = true, Text = "Your party", FontFace = F.title, TextSize = 22, Size = UDim2.new(1, if narrow then -94 else -120, 0, if narrow then 28 else 32), ZIndex = Z })
	local you = Kit.label(header, { Name = "You", RichText = true, Text = "", FontFace = F.uiMedium, TextSize = if narrow then 12 else 13, TextColor3 = C.sub, TextWrapped = narrow, TextYAlignment = if narrow then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center, Position = UDim2.fromOffset(0, if narrow then 32 else 38), Size = UDim2.new(1, if narrow then 0 else -120, 0, if narrow then 40 else 20), ZIndex = Z })
	Kit.close(header, PartySheet.close, Z)

	local body = make("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(M, if narrow then 88 else 84),
		Size = UDim2.new(1, -M * 2, 1, if narrow then -98 else -100),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = C.strokeHi,
		ZIndex = Z,
	}, frame)
	Kit.list(body, 12)
	Kit.padding(body, 2, 10, 16, 2)
	Shared.foot(body)
	Shared.hug(frame, body)

	-- ── a member's card: their face, who they are, how they feel about you, what you can do ──
	local function memberCard(parent: Instance, m: any, i: number)
		local rank = m.rank or 0
		local rcol = Kit.rankColor(rank)
		local card = make("Frame", { Name = "Member_" .. tostring(m.relId), BackgroundColor3 = C.panelHi, LayoutOrder = i, ZIndex = Z }, parent)
		Kit.corner(card, 10)
		local pw = if narrow then 76 else 104
		Kit.portrait(card, m.look, { size = UDim2.new(0, pw, if narrow then 0 else 1, if narrow then 92 else -16), position = UDim2.fromOffset(8, 8), zIndex = Z + 1 })
		Kit.rankBadge(card, rank, if narrow then 24 else 28, { Position = UDim2.fromOffset(5, 5), ZIndex = Z + 3 })
		local cond = Kit.CONDITION[m.condition or "fine"] or Kit.CONDITION.fine
		local chip = Kit.chip(card, cond.text .. (if (m.out or 0) > 0 and m.condition ~= "fine" then string.format(" · %dY", m.out) else ""), cond.color)
		chip.Name = "Condition"
		chip.AnchorPoint = Vector2.new(1, 0)
		chip.Position = UDim2.new(1, -10, 0, 10)
		chip.ZIndex = Z + 3
		local x = pw + 20
		local info = make("Frame", { Name = "Info", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 8), Size = UDim2.new(1, -x - 12, 1, -16), ZIndex = Z + 1 }, card)
		Kit.label(info, { Name = "Name", Text = m.name or "?", FontFace = F.uiBold, TextSize = 17, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -86, 0, 22), ZIndex = Z + 1 })
		Kit.label(info, { Name = "Class", Text = (if rank > 0 then LETTERS[rank] .. "-rank " .. (m.className or "Hunter") else "No rank") .. "  ·  " .. (if m.kind == "acquaintance" then "Acquaintance" else (m.kindName or "")), FontFace = F.uiMedium, TextSize = 13, TextColor3 = if rank > 0 then rcol else C.sub, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, 0, 0, 17), ZIndex = Z + 1 })
		Kit.label(info, { Name = "Does", Text = if rank > 0 then string.upper(string.sub(m.does or "", 1, 1)) .. string.sub(m.does or "", 2) .. "." else "Watches your back. No rank: Gates are dangerous for them.", FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 41), Size = UDim2.new(1, 0, 0, 16), ZIndex = Z + 1 })
		local bars = make("Frame", { Name = "Bars", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 36), ZIndex = Z + 1 }, info)
		Kit.list(bars, 4)
		Kit.bar(bars, "Loyalty", m.loyalty or 0, 100, if (m.loyalty or 0) < 30 then C.bad else C.mana, 1)
		Kit.bar(bars, "Bond", m.bond or 0, 100, C.good, 2)
		local terms = string.format("Takes %d%%", m.share or 0)
		if (m.retainer or 0) > 0 then
			terms ..= " and " .. (if narrow then Format.moneyShort(m.retainer) else Format.money(m.retainer, { meta = { currency = currency } })) .. " a year"
		end
		if (m.unpaid or 0) > 0 then
			terms ..= "  ·  Unpaid"
		end
		terms ..= string.format("  ·  Won %d, lost %d", m.wins or 0, m.losses or 0)
		local under = if narrow then make("Frame", { Name = "Under", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 106), Size = UDim2.new(1, -24, 1, -116), ZIndex = Z + 1 }, card) else info
		Kit.label(under, { Name = "Terms", Text = terms, FontFace = F.uiMedium, TextSize = 12, TextColor3 = if (m.unpaid or 0) > 0 then C.warn else C.sub, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, if narrow then 0 else 102), Size = UDim2.new(1, 0, 0, 16), ZIndex = Z + 1 })
		local tall = if narrow then 44 else 34
		local grid = make("Frame", { Name = "Actions", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, tall), ZIndex = Z + 1 }, under)
		make("UIGridLayout", { CellSize = UDim2.new(0.25, -5, 0, tall), CellPadding = UDim2.fromOffset(6, 4), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		local can = view.canAct ~= false
		for n, act in {
			{ "Talk", "Talk", C.mana, can, function()
				apply(call("partyTalk", { relId = m.relId }))
			end },
			{ "Gift", "Gift", C.gold, can, function()
				openGifts(m, nil)
			end },
			{ "Profile", "Profile", C.manaHi, true, function()
				openProfile(m.relId)
			end },
			{ "Dismiss", "Part ways", C.bad, view.alive ~= false, function()
				apply(call("partyDismiss", { relId = m.relId }))
			end },
		} do
			Kit.button(grid, act[2], act[3], act[5], { name = act[1], order = n, enabled = act[4], zIndex = Z + 2, size = UDim2.new(), textSize = 12 })
		end
		return card
	end
	-- the places still free: a small seat for each on one line, never a card with nothing on it
	local function freeRow(parent: Instance, from: number, max: number, order: number)
		local n = max - from + 1
		local row = make("Frame", { Name = "Free", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = order, ZIndex = Z }, parent)
		for i = from, max do
			local seat = make("Frame", { Name = "Open_" .. i, BackgroundColor3 = C.panelLo, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, (i - from) * 50, 0.5, 0), Size = UDim2.fromOffset(42, 42), ZIndex = Z }, row)
			Kit.corner(seat, 21)
			Kit.stroke(seat, C.stroke, 1, 0.3)
			for _, d in { UDim2.fromOffset(14, 2), UDim2.fromOffset(2, 14) } do
				make("Frame", { Name = "Plus", BackgroundColor3 = C.sub, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = d, ZIndex = Z + 1 }, seat)
			end
		end
		Kit.label(row, { Name = "Words", Text = if narrow then string.format("%d free. Ask someone: the number is their chance of a yes.", n) else string.format("%d %s free. Ask someone below: the number is the chance they say yes.", n, if n == 1 then "place" else "places"), FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextWrapped = true, Position = UDim2.fromOffset(n * 50 + 6, 0), Size = UDim2.new(1, -n * 50 - 6, 1, 0), ZIndex = Z })
		return row
	end

	-- ── a candidate's row ──
	local function candidateRow(parent: Instance, c: any, i: number)
		local rank = c.rank or 0
		local rcol = Kit.rankColor(rank)
		local row = make("Frame", { Name = "Candidate_" .. tostring(c.relId), BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.05, Size = UDim2.new(1, 0, 0, if narrow then 160 else 92), LayoutOrder = i, ZIndex = Z }, parent)
		Kit.corner(row, 8)
		Kit.stroke(row, C.stroke, 1, 0.15)
		Kit.portrait(row, c.look, { size = if narrow then UDim2.fromOffset(62, 62) else UDim2.fromOffset(78, 78), position = UDim2.fromOffset(7, 7), zIndex = Z + 1 })
		Kit.rankBadge(row, rank, if narrow then 22 else 26, { Position = UDim2.fromOffset(4, 4), ZIndex = Z + 3 })
		local mid = make("Frame", { Name = "Who", BackgroundTransparency = 1, Position = if narrow then UDim2.fromOffset(78, 6) else UDim2.fromOffset(98, 8), Size = if narrow then UDim2.new(1, -86, 0, 64) else UDim2.new(1, -360, 1, -14), ZIndex = Z + 1 }, row)
		Kit.label(mid, { Name = "Name", RichText = true, Text = string.format("%s · <font color=\"#%s\" size=\"%d\">%s</font>", c.name or "?", Kit.hex(if rank == 6 then C.gold else rcol), if narrow then 12 else 13, if rank > 0 then LETTERS[rank] .. "-rank " .. (c.className or "") else "no rank"), FontFace = F.uiBold, TextSize = if narrow then 14 else 17, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, 0, 0, 20), ZIndex = Z + 1 })
		local traits = {}
		for _, t in c.traits or {} do
			table.insert(traits, t.name)
		end
		Kit.label(mid, { Name = "Kind", Text = (c.kindName or "") .. (if c.role then ": " .. c.role else "") .. (if #traits > 0 then "  ·  " .. table.concat(traits, ", ") else ""), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 21), Size = UDim2.new(1, 0, 0, 16), ZIndex = Z + 1 })
		local bars = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(if narrow then 1 else 0.6, 0, 0, 16), ZIndex = Z + 1 }, mid)
		Kit.bar(bars, "Bond", c.bond or 0, 100, C.good, 1)
		-- the two reasons that weigh most
		local fs = table.clone(c.factors or {})
		table.sort(fs, function(a: any, b: any)
			return math.abs(a.delta or 0) > math.abs(b.delta or 0)
		end)
		local bits = {}
		for k = 1, math.min(2, #fs) do
			local f = fs[k]
			table.insert(bits, string.format("<font color=\"#%s\">%s</font>", Kit.hex(if (f.delta or 0) >= 0 then C.good else C.bad), Kit.factorText(f)))
		end
		local whyText = if c.why then string.format("<font color=\"#%s\">%s</font>", Kit.hex(C.warn), c.why) else table.concat(bits, "  ·  ")
		if narrow then
			-- (the reasons under the picture, on two lines if they need them)
			Kit.label(row, { Name = "Why", RichText = true, Text = whyText, FontFace = F.ui, TextSize = 12, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(10, 74), Size = UDim2.new(1, -20, 0, 30), ZIndex = Z + 1 })
		else
			Kit.label(mid, { Name = "Why", RichText = true, Text = whyText, FontFace = F.ui, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 16), ZIndex = Z + 1 })
		end
		-- the odds, big
		local oddsCol = if c.why then C.faint else Kit.oddsColor(c.odds or 0)
		local canAsk = c.why == nil and view.canAct ~= false and (view.count or 0) < (view.max or 4)
		local caption = if c.fee then string.format("chance of a yes · wants %d up front", c.fee) else "chance of a yes"
		if narrow then
			-- (along the bottom: the odds, then ASK and PROFILE side by side)
			local right = make("Frame", { Name = "Ask", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -8), Size = UDim2.new(1, -20, 0, 44), ZIndex = Z + 1 }, row)
			Kit.label(right, { Name = "Odds", Text = Kit.pct(c.odds), FontFace = F.display, TextSize = 28, TextColor3 = oddsCol, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0, 70, 1, 0), ZIndex = Z + 1 })
			Kit.label(right, { Text = caption, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, Position = UDim2.fromOffset(72, 0), Size = UDim2.new(1, -72 - 188, 1, 0), TextWrapped = true, ZIndex = Z + 1 })
			Kit.button(right, "ASK", C.mana, function()
				apply(call("partyAsk", { relId = c.relId }))
			end, { name = "AskButton", primary = true, enabled = canAsk, anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -94, 0.5, 0), size = UDim2.fromOffset(88, 44), zIndex = Z + 2, textSize = 14 })
			Kit.button(right, "PROFILE", C.manaHi, function()
				openProfile(c.relId)
			end, { name = "ProfileButton", anchor = Vector2.new(1, 0.5), position = UDim2.new(1, 0, 0.5, 0), size = UDim2.fromOffset(88, 44), zIndex = Z + 2 })
			return row
		end
		local right = make("Frame", { Name = "Ask", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(250, 76), ZIndex = Z + 1 }, row)
		Kit.label(right, { Name = "Odds", Text = Kit.pct(c.odds), FontFace = F.display, TextSize = 34, TextColor3 = oddsCol, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(96, 40), ZIndex = Z + 1 })
		Kit.label(right, { Text = caption, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, Position = UDim2.fromOffset(0, 40), Size = UDim2.fromOffset(110, 30), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = Z + 1 })
		Kit.button(right, "ASK", C.mana, function()
			apply(call("partyAsk", { relId = c.relId }))
		end, { name = "AskButton", primary = true, enabled = canAsk, anchor = Vector2.new(1, 0), position = UDim2.new(1, 0, 0, 2), size = UDim2.fromOffset(120, 34), zIndex = Z + 2, textSize = 14 })
		Kit.button(right, "PROFILE", C.manaHi, function()
			openProfile(c.relId)
		end, { name = "ProfileButton", anchor = Vector2.new(1, 0), position = UDim2.new(1, 0, 0, 42), size = UDim2.fromOffset(120, 28), zIndex = Z + 2 })
		return row
	end

	render = function()
		clear(body)
		local v = view
		local y = v.you or {}
		title.Text = string.format("Your party · <font color=\"#%s\">%d / %d</font>", Kit.hex(C.mana), v.count or 0, v.max or 4)
		local rankText = if (y.rank or 0) > 0 then string.format("<font color=\"#%s\"><b>%s-rank %s</b></font>", Kit.hex(if y.rank == 6 then C.gold else Kit.rankColor(y.rank)), LETTERS[y.rank], y.className or "Hunter") else "<b>Unawakened</b>"
		-- (a phone: one line, what asking somebody takes; the rest is on the life screen)
		you.Text = if narrow then string.format("Charisma %d  ·  Time for people: %d left", y.charisma or 0, y.socialLeft or 0) else string.format("%s  ·  %s  ·  Charisma %d  ·  Reputation %d  ·  %s  ·  Time for people: %d left", y.name or "You", rankText, y.charisma or 0, y.fame or 0, Format.money(y.money or 0, { meta = { currency = currency } }), y.socialLeft or 0)

		local order = 0
		local function nextOrder(): number
			order += 1
			return order
		end
		if v.why then
			local note = Kit.label(body, { Name = "CantAct", Text = v.why, FontFace = F.uiBold, TextSize = 13, TextColor3 = C.warn, BackgroundTransparency = 0.1, BackgroundColor3 = C.warn:Lerp(C.shade, 0.82), Size = UDim2.new(1, 0, 0, 30), LayoutOrder = nextOrder(), ZIndex = Z })
			Kit.corner(note, 6)
			Kit.padding(note, 0, 12, 0, 12)
		end
		-- members
		local blurb = "Up to " .. tostring(v.max or 4) .. " follow you into the Gates. They fight beside you, take a share, and can be hurt."
		Kit.heading(body, "Members", nextOrder(), nil)
		Kit.label(body, { Name = "Blurb", Text = blurb, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = Z })
		local mine, placed = #(v.members or {}), false
		if mine > 0 then
			-- (two beside each other on a computer, one under the other on a phone)
			local tall, across = if narrow then 178 else 172, if narrow then 1 else 2
			local rows = math.ceil(mine / across)
			local members = make("Frame", { Name = "Members", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, rows * tall + (rows - 1) * 10), LayoutOrder = nextOrder(), ZIndex = Z }, body)
			make("UIGridLayout", { CellSize = UDim2.new(1 / across, if narrow then 0 else -5, 0, tall), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, members)
			for i, m in v.members do
				memberCard(members, m, i)
			end
			-- (an odd one leaves half a row: the free places stand in it, not in a line of their own)
			if across == 2 and mine % 2 == 1 and mine < (v.max or 4) then
				local spot = make("Frame", { Name = "Spot", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.45, BorderSizePixel = 0, LayoutOrder = mine + 1, ZIndex = Z }, members)
				Kit.corner(spot, 8)
				Kit.stroke(spot, C.stroke, 1, 0.55)
				local row = freeRow(spot, mine + 1, v.max or 4, 1)
				row.AnchorPoint = Vector2.new(0, 0.5)
				row.Position = UDim2.new(0, 20, 0.5, 0)
				row.Size = UDim2.new(1, -36, 0, 48)
				placed = true
			end
		end
		if mine < (v.max or 4) and not placed then
			freeRow(body, mine + 1, v.max or 4, nextOrder())
		end
		-- candidates
		local cands = v.candidates or {}
		Kit.heading(body, "People you could ask", nextOrder(), if narrow then string.format("%d · best odds first", #cands) else string.format("%d in your life · best odds first", #cands))
		if #cands == 0 then
			Shared.empty(body, "People who'd fight beside you go here. Talk and eat with someone to win their trust.", nextOrder(), "do", "party")
		end
		local list = make("Frame", { Name = "Candidates", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z }, body)
		Kit.list(list, 8)
		for i, c in cands do
			if i > 24 then
				break
			end
			candidateRow(list, c, i)
		end
		-- what's happened
		local log = v.log or {}
		if #log > 0 or #(v.fallen or {}) > 0 then
			Kit.heading(body, "The party so far", nextOrder())
			for k = #log, math.max(1, #log - 5), -1 do
				local e = log[k]
				Kit.label(body, { RichText = true, Text = string.format("<font color=\"#%s\">AGE %s</font>  ·  %s", Kit.hex(C.mana), tostring(e.age), e.text or ""), TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.ui, TextSize = 13, LayoutOrder = nextOrder(), ZIndex = Z })
			end
			if #(v.fallen or {}) > 0 then
				Kit.label(body, { Name = "Fallen", Text = "In memory: " .. table.concat(v.fallen, ", "), TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = Z })
			end
		end
	end

	-- ── giving a gift ──
	openGifts = function(person: any, done: ((string?) -> ())?)
		local old = frame:FindFirstChild("GiftPicker")
		if old then
			old:Destroy()
		end
		local over = make("Frame", { Name = "GiftPicker", BackgroundColor3 = C.scrim, BackgroundTransparency = 0.3, Size = UDim2.fromScale(1, 1), ZIndex = Z + 20, Active = true }, frame)
		Kit.corner(over, 10)
		local panel = make("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = if narrow then UDim2.new(1, -16, 1, -16) else UDim2.new(1, -80, 1, -80), BackgroundColor3 = C.panel, ZIndex = Z + 21 }, over)
		make("UISizeConstraint", { MaxSize = Vector2.new(820, 620) }, panel)
		Kit.corner(panel, 8)
		Kit.stroke(panel, C.gold, 1.5, 0.2)
		local function finish(id: string?)
			over:Destroy()
			if done then
				done(id)
			elseif id then
				apply(call("partyGift", { relId = person.relId, gift = id }))
			end
		end
		Kit.label(panel, { Text = "A GIFT FOR " .. string.upper(person.first or person.name or ""), FontFace = F.display, TextSize = if narrow then 17 else 22, TextColor3 = C.gold, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(if narrow then 12 else 18, 12), Size = UDim2.new(1, if narrow then -116 else -140, 0, 30), ZIndex = Z + 22 })
		local loves = if person.likes and #person.likes > 0 then table.concat(person.likes, ", ") else "you haven't found out yet"
		local hates = if person.dislikes and #person.dislikes > 0 then table.concat(person.dislikes, ", ") else "nothing you know of"
		Kit.label(panel, { RichText = true, Text = string.format("<font color=\"#%s\"><b>LOVES</b></font> %s  ·  <font color=\"#%s\"><b>CAN'T STAND</b></font> %s", Kit.hex(C.good), loves, Kit.hex(C.bad), hates), FontFace = F.ui, TextSize = if narrow then 12 else 13, TextColor3 = C.text, TextWrapped = true, Position = UDim2.fromOffset(if narrow then 12 else 18, 44), Size = UDim2.new(1, if narrow then -24 else -36, 0, if narrow then 62 else 34), TextYAlignment = Enum.TextYAlignment.Top, ZIndex = Z + 22 })
		Kit.button(panel, "CANCEL", C.mana, function()
			finish(nil)
		end, { name = "Cancel", anchor = Vector2.new(1, 0), position = UDim2.new(1, if narrow then -8 else -14, 0, if narrow then 6 else 12), size = UDim2.fromOffset(100, if narrow then 44 else 30), zIndex = Z + 22 })
		local grid = make("ScrollingFrame", { Name = "Gifts", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(if narrow then 12 else 18, if narrow then 112 else 84), Size = UDim2.new(1, if narrow then -24 else -36, 1, if narrow then -124 else -98), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.strokeHi, ZIndex = Z + 22 }, panel)
		make("UIGridLayout", { CellSize = if narrow then UDim2.new(1, -6, 0, 58) else UDim2.new(0.5, -6, 0, 58), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		for i, g in (view and view.gifts) or {} do
			local pick = g.id == person.giftPick
			local b = make("TextButton", { Name = "Gift_" .. g.id, Text = "", AutoButtonColor = g.enabled, BackgroundColor3 = if pick then C.gold:Lerp(C.shade, 0.78) else C.panelHi, BackgroundTransparency = if g.enabled then 0 else 0.5, LayoutOrder = if pick then 0 else i, ZIndex = Z + 23 }, grid)
			Kit.corner(b, 6)
			Kit.stroke(b, if pick then C.gold else C.stroke, if pick then 1.5 else 1, 0.1)
			Kit.label(b, { Text = g.name, FontFace = F.uiBold, TextSize = 13, TextColor3 = if g.enabled then C.text else C.faint, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -124, 0, 18), ZIndex = Z + 24 })
			Kit.label(b, { Text = g.desc or "", FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -96, 0, 16), ZIndex = Z + 24 })
			Kit.label(b, { Text = if (g.price or 0) > 0 then Format.money(g.price, { meta = { currency = currency } }) else "free", FontFace = F.mono, TextSize = 12, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(108, 18), ZIndex = Z + 24 })
			if pick then
				Kit.label(b, { Text = "YOUR PICK", FontFace = F.display, TextSize = 12, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 30), Size = UDim2.fromOffset(80, 16), ZIndex = Z + 24 })
			end
			b.Activated:Connect(function()
				if g.enabled then
					finish(g.id)
				end
			end)
		end
		Kit.pop(panel, 0.9)
	end

	-- ── their answer (a join, a no, a goodbye, a gift, a story) ──
	showResult = function(r: any)
		if type(r) ~= "table" then
			return
		end
		local stamp, color, sub = nil, C.mana, nil
		if r.accepted == true then
			stamp, color = "JOINED YOUR PARTY", C.good
		elseif r.accepted == false and r.odds ~= nil then
			stamp, color = "SAID NO", C.bad
		elseif r.dismissed then
			stamp, color = "PARTED WAYS", C.sub
		elseif r.gift then
			stamp, color = if r.liked then "LOVED IT" elseif r.disliked then "NOT A HIT" else "GLAD OF IT", if r.liked then C.gold elseif r.disliked then C.bad else C.mana
			sub = r.giftName
		elseif r.told ~= nil then
			stamp, color = if r.told then "TOLD YOU" else "NOT YET", if r.told then C.manaHi else C.sub
			sub = if r.told then string.format("their story: %d of %d", r.index or 0, r.total or 0) else (if r.need then string.format("a bond of %d", r.need) else nil)
		end
		if not stamp then
			return
		end
		local old = frame:FindFirstChild("Result")
		if old then
			old:Destroy()
		end
		local over = make("TextButton", { Name = "Result", Text = "", AutoButtonColor = false, BackgroundColor3 = C.scrim, BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), ZIndex = Z + 30 }, frame)
		Kit.corner(over, 10)
		local card = make("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = if narrow then UDim2.new(1, -20, 0, 270) else UDim2.fromOffset(540, 250), BackgroundColor3 = C.panelHi, ZIndex = Z + 31 }, over)
		Kit.corner(card, 10)
		Kit.gradient(card, C.panelHi, C.panel)
		local rim = Kit.stroke(card, color, 2, 0.1)
		-- who it was
		local who: any = nil
		for _, m in (view and view.members) or {} do
			if m.relId == r.relId then
				who = m
			end
		end
		for _, c in (view and view.candidates) or {} do
			if c.relId == r.relId then
				who = who or c
			end
		end
		if who then
			Kit.portrait(card, who.look, { size = if narrow then UDim2.fromOffset(96, 132) else UDim2.fromOffset(170, 210), position = if narrow then UDim2.fromOffset(12, 14) else UDim2.fromOffset(20, 20), full = not narrow, zIndex = Z + 32 })
			Kit.rankBadge(card, who.rank or 0, if narrow then 26 else 34, { Position = if narrow then UDim2.fromOffset(16, 18) else UDim2.fromOffset(26, 26), ZIndex = Z + 34 })
		end
		local x = if not who then (if narrow then 14 else 24) elseif narrow then 118 else 210
		local pad = if narrow then 12 else 20
		Kit.label(card, { Name = "Who", Text = r.name or "", FontFace = F.display, TextSize = if narrow then 17 else 22, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(x, if narrow then 14 else 22), Size = UDim2.new(1, -x - pad, 0, 28), ZIndex = Z + 32 })
		local stampLabel = Kit.label(card, { Name = "Stamp", Text = stamp, FontFace = F.display, TextSize = if narrow then 22 else 28, TextColor3 = color, Position = UDim2.fromOffset(x, if narrow then 44 else 56), Size = UDim2.new(1, -x - pad, 0, if narrow then 30 else 40), Rotation = -3, ZIndex = Z + 33 })
		local line = r.line
		Kit.label(card, { Name = "Line", Text = if line then "\u{201C}" .. line .. "\u{201D}" else "", FontFace = F.serifItalic, TextSize = if narrow then 14 else 17, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(x, if narrow then 82 else 104), Size = UDim2.new(1, -x - pad, 0, if narrow then 128 else 76), ZIndex = Z + 32 })
		local foot = if r.odds ~= nil then string.format("at %s odds%s", Kit.pct(r.odds), if r.fee then string.format("  ·  you paid their fee: %s", Format.money(r.fee, { meta = { currency = currency } })) else "") else (sub or "")
		if narrow then
			Kit.label(card, { Name = "Foot", Text = foot, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextWrapped = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -14), Size = UDim2.new(1, -134, 0, 34), ZIndex = Z + 32 })
		else
			Kit.label(card, { Name = "Foot", Text = foot, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, Position = UDim2.fromOffset(x, 186), Size = UDim2.new(1, -x - 130, 0, 20), ZIndex = Z + 32 })
		end
		Kit.button(card, "OK", color, function()
			over:Destroy()
		end, { name = "Ok", primary = true, anchor = Vector2.new(1, 1), position = UDim2.new(1, -18, 1, if narrow then -10 else -18), size = UDim2.fromOffset(100, if narrow then 44 else 34), zIndex = Z + 33 })
		over.Activated:Connect(function()
			over:Destroy()
		end)
		-- the little animation: the card lands, the rim flares, the stamp thumps down
		Kit.pop(card, 0.7)
		Kit.flare(rim, color)
		local s = make("UIScale", { Scale = 1.5 }, stampLabel)
		stampLabel.TextTransparency = 0.6
		TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(stampLabel, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
	end

	Shared.guard(body, { frame = frame, close = PartySheet.close })
	-- (who you had last time is there at once, the newest takes its place: UI/Kit.ask)
	local asking = Shared.ask({
		parent = body, order = 1, key = "party", shape = "cards", go = false,
		ask = function()
			local res, why = Shared.good(call("partyView"))
			return res and res.party, why
		end,
		show = function(data)
			view = data
			render()
		end,
		closed = function()
			return current ~= root
		end,
	})
	if view then
		Shared.keep("party", view)
		render()
	else
		asking.go()
	end
	Kit.pop(frame, 0.94)
	return {
		frame = frame,
		root = root,
		set = function(v: any)
			view = v
			render()
		end,
		showResult = function(r: any)
			showResult(r)
		end,
		openGifts = function(p: any)
			openGifts(p, nil)
		end,
		openProfile = openProfile,
		close = PartySheet.close,
	}
end

return PartySheet
