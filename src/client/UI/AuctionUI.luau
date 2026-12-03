--[[
	THE AUCTION HOUSE SCREEN (BitLeveling): weapons and materials bought and sold on every server.
		BROWSE       everything for sale, filtered (what it is, class, family, grade, stars,
		             shine, enchant, element, a price range) and sorted (ending soon, price,
		             newest), a page at a time. Each weapon is a card: its grade's badge, its stars
		             and SHINY, its enchants as chips (UI/WeaponCard), its price or high bid, its
		             bids and its timer. BID opens a box with the least you can bid in it; BUY
		             buys it out. Both ask first.
		SELL         your weapons and materials: pick one, choose FIXED PRICE or AUCTION (a start,
		             an optional buyout, 12/24/48 hours), see the suggested price (its worth, and
		             recent sales), the deposit, and the fee and what you'd get, before you list.
		MY LISTINGS  what you have up (CANCEL while nobody has bid), and what waits for you
		MY BIDS      your bids: leading or outbid, and the time left (RAISE to bid again)
		HISTORY      what you won, sold, got back
	The top line says whether the house is WORLDWIDE (every server) or THIS SERVER ONLY (the
	stand-in when Roblox's stores can't be reached: Studio without API access). The server does
	every check (server/AuctionHouse); this only asks. Drawn in the Hunter style (UI/HunterUi).
		AuctionUI.open(gui, call, toast?)   AuctionUI.close()   AuctionUI.isOpen()
		AuctionUI.refresh()                 (a push said something changed)
	client/UI/MarketUI is this screen under the old market's name.
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local WeaponCard = require(script.Parent:WaitForChild("WeaponCard"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local AuctionUI = {}
local open: Frame? = nil
local refreshHook: (() -> ())? = nil

local GOLD = Color3.fromRGB(255, 200, 90)
local MANA = Color3.fromRGB(110, 170, 255)
local RARITY = {
	common = Color3.fromRGB(200, 200, 206),
	rare = Color3.fromRGB(110, 170, 255),
	epic = Color3.fromRGB(190, 120, 255),
	legendary = GOLD,
	unreal = Color3.fromRGB(255, 110, 140),
}
local WHY = {
	won = { "WON", Color3.fromRGB(122, 214, 140) },
	sold = { "SOLD", GOLD },
	outbid = { "OUTBID", Color3.fromRGB(150, 180, 255) },
	expired = { "UNSOLD", Color3.fromRGB(180, 180, 190) },
	cancelled = { "TAKEN BACK", Color3.fromRGB(180, 180, 190) },
	returned = { "RETURNED", Color3.fromRGB(180, 180, 190) },
	refunded = { "REFUNDED", Color3.fromRGB(150, 180, 255) },
	migrated = { "OLD MARKET", Color3.fromRGB(180, 180, 190) },
}
local SORTS = { { "ending", "ENDING SOON" }, { "price", "PRICE ↑" }, { "price_desc", "PRICE ↓" }, { "newest", "NEWEST" } }
local KINDS = { { nil, "EVERYTHING" }, { "weapon", "WEAPONS" }, { "crystals", "CRYSTALS" }, { "cores", "CORES" } }
local LETTERS = { "E", "D", "C", "B", "A", "S" }

local function num(n: number?): string
	local s = tostring(math.floor(n or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
local function left(s: number?): string
	s = math.max(0, math.floor(s or 0))
	if s <= 0 then
		return "ending"
	elseif s >= 3600 then
		return string.format("%dh %02dm", s // 3600, (s % 3600) // 60)
	elseif s >= 60 then
		return string.format("%dm %02ds", s // 60, s % 60)
	end
	return string.format("%ds", s)
end
local function ago(s: number?): string
	s = math.max(0, math.floor(s or 0))
	if s < 60 then
		return "just now"
	elseif s < 3600 then
		return string.format("%dm ago", s // 60)
	elseif s < 86400 then
		return string.format("%dh ago", s // 3600)
	end
	return string.format("%dd ago", s // 86400)
end
local function rgb(t: any, fallback: Color3): Color3
	if type(t) == "table" and t[1] then
		return Color3.fromRGB(t[1], t[2], t[3])
	end
	return fallback
end
local function hex(c: Color3): string
	return string.format("%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function pct(x: number?): string
	return tostring(math.floor((x or 0) * 100 + 0.5)) .. "%"
end

function AuctionUI.close()
	if open then
		open:Destroy()
		open = nil
	end
	refreshHook = nil
end
function AuctionUI.isOpen(): boolean
	return open ~= nil and open.Parent ~= nil
end
function AuctionUI.refresh()
	if refreshHook and AuctionUI.isOpen() then
		refreshHook()
	end
end

function AuctionUI.open(gui: ScreenGui, call: (string, any?) -> any, toast: ((string, Color3?) -> ())?)
	AuctionUI.close()
	local m = HunterUi.modal(gui, { name = "Market", title = "AUCTION HOUSE", color = GOLD, maxSize = Vector2.new(940, 720), zIndex = 25, onClose = AuctionUI.close })
	local sub, body = m.sub, m.body
	local frame = m.frame
	open = frame
	local narrow = false
	pcall(function()
		narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
	end)
	local Z = 27

	local market: any = nil
	local tab = "browse"
	local q: any = { sort = "ending", page = 1 }
	local selling: any = nil -- what the SELL tab is putting up: { kind, gear?, grade?, view }
	local showFilters = not narrow -- (a phone keeps the filters folded under FILTERS)
	local form = { mode = "fixed", price = nil, buyout = nil, hours = 48, qty = nil }
	local confirmFrame: Frame? = nil
	local timers: { any } = {}
	local fetchedAt = os.clock()
	local render: () -> ()

	local function say(text: string?, good: boolean?)
		if text and toast then
			toast(text, if good then C.good else C.crimsonHi)
		end
	end
	local function closeConfirm()
		if confirmFrame then
			confirmFrame:Destroy()
			confirmFrame = nil
		end
	end
	local function act(action: string, payload: any, quiet: boolean?)
		payload = payload or {}
		if type(payload) == "table" and payload.query == nil and (action == "mkBid" or action == "mkBuy" or action == "mkCancel" or action == "mkSell" or action == "mkClaim") then
			payload.query = q
		end
		local res = call(action, payload)
		if res and res.market then
			market = res.market
			fetchedAt = os.clock()
		end
		if res and not quiet then
			say(res.toast or res.error, res.ok)
		end
		if res and res.ok and action == "mkSell" then
			selling = nil
		end
		closeConfirm()
		render()
		return res
	end
	local function search()
		local payload = table.clone(q)
		act("mkSearch", payload, true)
	end
	refreshHook = function()
		local payload = table.clone(q)
		act("mkOpen", payload, true)
	end

	-- ── pieces ──
	local orderN = 0
	local function nextOrder(): number
		orderN += 1
		return orderN
	end
	local function heading(text: string, color: Color3?)
		Kit.text({ Name = "Heading", Text = text, FontFace = F.display, TextSize = 15, TextColor3 = color or GOLD, LayoutOrder = nextOrder(), Parent = body })
	end
	local function note(text: string, color: Color3?)
		Kit.text({ Name = "Note", Text = text, RichText = true, FontFace = F.uiMedium, TextSize = 13, TextColor3 = color or C.sub, LayoutOrder = nextOrder(), Parent = body })
	end
	local function button(parent: Instance, text: string, color: Color3, enabled: boolean, onClick: () -> (), order: number?, name: string?): TextButton
		local b = new("TextButton", {
			Name = name or "Act",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = if enabled then color else C.panelLo,
			Text = text,
			TextColor3 = if enabled then C.onAccent else C.faint,
			FontFace = F.display,
			TextSize = 12,
			LayoutOrder = order or 2,
			ZIndex = Z,
			Parent = parent,
		}, { Kit.round(), Kit.padding(0, 12, 0, 12), Kit.stroke(if enabled then color else C.stroke, 1, 0.4) })
		if enabled then
			b.MouseEnter:Connect(function()
				b.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.12)
			end)
			b.MouseLeave:Connect(function()
				b.BackgroundColor3 = color
			end)
		end
		b.Activated:Connect(function()
			if enabled then
				onClick()
			end
		end)
		return b
	end
	-- a chip that toggles or cycles (the filters, the sell form)
	local function chip(parent: Instance, text: string, on: boolean, onClick: () -> (), order: number, name: string?): TextButton
		local b = new("TextButton", {
			Name = name or "Chip",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 28),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = if on then GOLD else C.panelHi,
			Text = text,
			TextColor3 = if on then C.onAccent else C.text,
			FontFace = F.displayMed or F.display,
			TextSize = 11,
			LayoutOrder = order,
			ZIndex = Z,
			Parent = parent,
		}, { Kit.round(), Kit.padding(0, 10, 0, 10), Kit.stroke(if on then GOLD else C.stroke, 1, 0.3) })
		b.Activated:Connect(onClick)
		return b
	end
	local function chipRow(height: number?): Frame
		local row = new("Frame", {
			Name = "Chips",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, height or 0),
			AutomaticSize = if height then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
			LayoutOrder = nextOrder(),
			ZIndex = Z,
			Parent = body,
		})
		local layout = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = row })
		pcall(function()
			(layout :: any).Wraps = true
		end)
		return row
	end
	local function box(parent: Instance, text: string, placeholder: string, width: number, order: number, name: string?): TextBox
		return new("TextBox", {
			Name = name or "Box",
			Size = UDim2.fromOffset(width, 30),
			BackgroundColor3 = C.panelLo,
			Text = text,
			PlaceholderText = placeholder,
			PlaceholderColor3 = C.faint,
			TextColor3 = C.text,
			FontFace = F.uiBold,
			TextSize = 13,
			ClearTextOnFocus = false,
			LayoutOrder = order,
			ZIndex = Z,
			Parent = parent,
		}, { Kit.corner(8), Kit.stroke(GOLD, 1, 0.55) }) :: TextBox
	end
	local function numberIn(b: TextBox): number?
		return tonumber((string.gsub(b.Text, "[^%d]", "")))
	end
	local function timer(label: TextLabel, secondsLeft: number?, fmt: string)
		if secondsLeft then
			table.insert(timers, { label = label, left = secondsLeft, at = fetchedAt, fmt = fmt })
		end
	end

	-- the item's mark: a weapon's grade badge; a crystal; a core's grade badge
	local function mark(parent: Instance, v: any)
		if v.kind == "crystals" then
			local holder = new("Frame", { Name = "CrystalMark", Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(10, 8), BackgroundTransparency = 1, ZIndex = Z, Parent = parent })
			new("Frame", { Name = "Gem", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20), Rotation = 45, BackgroundColor3 = MANA, BorderSizePixel = 0, ZIndex = Z, Parent = holder }, { Kit.corner(3), Kit.stroke(Color3.fromRGB(210, 230, 255), 1.5, 0.2) })
			return
		end
		local badge = HunterUi.rankBadge(v.grade or "E", 34)
		badge.Position = UDim2.fromOffset(10, 8)
		badge.Parent = parent
	end

	-- one listing (or one of yours): the card on the left, `right` fills the side
	local function card(order: number, v: any, right: (Frame) -> (), extraLine: string?, wide: boolean?)
		local color = RARITY[v.rarity or "common"] or C.text
		local enchanted = type(v.enchants) == "table" and #v.enchants > 0
		local extra = (if enchanted then 20 else 0) + (if extraLine then 16 else 0)
		-- (the side holds the price and its buttons: two buttons take more of the row)
		local sideW = if wide then 330 else 224
		local r = HunterUi.row(body, order, if v.shiny then GOLD else color, (if narrow then 122 else 82) + extra)
		r.Name = "Listing"
		local textW = if narrow then UDim2.new(1, -54 - 10, 0, 20) else UDim2.new(1, -54 - sideW - 14, 0, 20)
		if v.shiny then
			HunterUi.glow(r, GOLD, 0.1)
		end
		mark(r, v)
		local title
		if v.kind == "weapon" then
			title = string.format('%s%s%s', v.label or v.name, if v.equipped then '  <font color="#9aa6c0">(in hand)</font>' else "", if v.shiny then '  <font color="#ffc85a"><b>SHINY</b></font>' else "")
		else
			title = v.name or v.label or "?"
		end
		new("TextLabel", { Name = "ItemName", Position = UDim2.fromOffset(54, 7), Size = textW, BackgroundTransparency = 1, RichText = true, Text = title, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = color, FontFace = F.uiBold, TextSize = 14, ZIndex = Z, Parent = r })
		local facts
		if v.kind == "weapon" then
			facts = string.format('<font color="#ffc85a">%s</font>  %s-grade %s · power %.1f%s', string.rep("★", v.stars or 1), v.grade or "?", string.lower(v.family or ""), v.power or 0, if v.seller then " · from " .. v.seller else "")
		elseif v.kind == "crystals" then
			facts = string.format("%s mana crystals · worth about %s each%s", num(v.qty), num(v.unit), if v.seller then " · from " .. v.seller else "")
		else
			facts = string.format("%s %s-rank cores · worth about %s each%s", num(v.qty), v.grade or "?", num(v.unit), if v.seller then " · from " .. v.seller else "")
		end
		new("TextLabel", { Name = "Facts", Position = UDim2.fromOffset(54, 28), Size = UDim2.new(textW.X.Scale, textW.X.Offset, 0, 16), BackgroundTransparency = 1, RichText = true, Text = facts, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = C.sub, FontFace = F.ui, TextSize = 12, ZIndex = Z, Parent = r })
		new("TextLabel", { Name = "Effect", Position = UDim2.fromOffset(54, 46), Size = UDim2.new(textW.X.Scale, textW.X.Offset, 0, 16), BackgroundTransparency = 1, Text = v.effect or "", TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = C.faint, FontFace = F.ui, TextSize = 11, ZIndex = Z, Parent = r })
		local y = 64
		if enchanted then
			WeaponCard.chips(r, v.enchants, { position = UDim2.fromOffset(54, y + 2), size = UDim2.new(textW.X.Scale, textW.X.Offset, 0, 18) })
			y += 20
		end
		if extraLine then
			new("TextLabel", { Name = "Status", Position = UDim2.fromOffset(54, y + 2), Size = UDim2.new(textW.X.Scale, textW.X.Offset, 0, 14), BackgroundTransparency = 1, RichText = true, Text = extraLine, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 11, ZIndex = Z, Parent = r })
		end
		local side = new("Frame", {
			Name = "Side",
			AnchorPoint = if narrow then Vector2.new(1, 1) else Vector2.new(1, 0.5),
			Position = if narrow then UDim2.new(1, -10, 1, -8) else UDim2.new(1, -10, 0.5, 0),
			Size = if narrow then UDim2.new(1, -20, 0, 34) else UDim2.fromOffset(sideW, 60),
			BackgroundTransparency = 1,
			ZIndex = Z,
			Parent = r,
		}, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		right(side)
		return r
	end
	-- the price block on a card's side: what it stands at, and its timer under it
	local function priceBlock(side: Frame, v: any)
		local holder = new("Frame", { Name = "PriceBlock", Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = Z, Parent = side }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local word = if v.mode == "auction" then (if (v.bids or 0) > 0 then "BID " else "START ") else ""
		new("TextLabel", { Name = "Price", Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = word .. num(v.price) .. " M", TextColor3 = GOLD, FontFace = F.display, TextSize = 14, LayoutOrder = 1, ZIndex = Z, Parent = holder })
		local meta = new("TextLabel", { Name = "Timer", Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "", TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 11, LayoutOrder = 2, ZIndex = Z, Parent = holder }) :: TextLabel
		local bidsText = if v.mode == "auction" then string.format("%d bid%s · ", v.bids or 0, if v.bids == 1 then "" else "s") else ""
		meta.Text = bidsText .. left(v.left)
		timer(meta, v.left, bidsText .. "%s")
	end

	-- ── confirmations: a panel over the list ──
	local function confirm(opts: any)
		closeConfirm()
		local scrim = new("TextButton", { Name = "Confirm", AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), ZIndex = Z + 5, Parent = frame }, { Kit.corner(14) })
		confirmFrame = scrim :: any
		local panel = new("Frame", {
			Name = "Panel",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.92, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = C.panel,
			ZIndex = Z + 6,
			Parent = scrim,
		}, {
			new("UISizeConstraint", { MaxSize = Vector2.new(520, 600) }),
			Kit.corner(12),
			Kit.stroke(opts.color or GOLD, 1.5, 0.3),
			Kit.padding(16, 18, 16, 18),
			new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local n = 0
		local function line(text: string, size: number?, color: Color3?, font: any?)
			n += 1
			new("TextLabel", { Name = "Line", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, RichText = true, TextWrapped = true, Text = text, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color or C.text, FontFace = font or F.uiMedium, TextSize = size or 13, LayoutOrder = n, ZIndex = Z + 7, Parent = panel })
		end
		line(opts.title, 18, opts.color or GOLD, F.display)
		for _, l in opts.lines or {} do
			line(l)
		end
		local input: TextBox? = nil
		if opts.input then
			n += 1
			local row = new("Frame", { Name = "InputRow", Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = n, ZIndex = Z + 7, Parent = panel }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
			})
			local b = box(row, tostring(opts.input.value or ""), opts.input.placeholder or "", 150, 1, "BidBox")
			b.ZIndex = Z + 8
			input = b
			new("TextLabel", { Name = "Unit", Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = opts.input.unit or "million won", TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 12, LayoutOrder = 2, ZIndex = Z + 8, Parent = row })
		end
		n += 1
		local buttons = new("Frame", { Name = "Buttons", Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = n, ZIndex = Z + 7, Parent = panel }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
		})
		local back = button(buttons, "BACK", C.sub, true, closeConfirm, 1, "Back")
		back.ZIndex = Z + 8
		local go = button(buttons, opts.button or "CONFIRM", opts.color or GOLD, true, function()
			opts.onConfirm(input)
		end, 2, "ConfirmButton")
		go.ZIndex = Z + 8
		return scrim
	end

	local function askBid(v: any)
		local least = v.minBid or v.price or 1
		local lines = {
			string.format('<b>%s</b>%s', v.name or v.label or "?", if v.kind == "weapon" then string.format(' <font color="#ffc85a">%s</font>', string.rep("★", v.stars or 1)) .. (if v.shiny then " SHINY" else "") else ""),
			string.format("It stands at <b>%s</b> with %d bid%s, %s left. The least you can bid is <b>%s million won</b> (5%% over the high bid).", num(v.price), v.bids or 0, if v.bids == 1 then "" else "s", left(v.left), num(least)),
			string.format("Your bid is held from your money (%s now). If someone beats it, it comes straight back. If you win, it pays for it.", num(market and market.money or 0)),
		}
		if v.buyout then
			table.insert(lines, string.format("Or buy it out now for %s.", num(v.buyout)))
		end
		confirm({
			title = "PLACE A BID",
			lines = lines,
			input = { value = least, placeholder = "your bid", unit = "million won (at least " .. num(least) .. ")" },
			button = "PLACE BID",
			onConfirm = function(input: TextBox?)
				local amount = input and numberIn(input)
				if not amount then
					say("Type a bid in million won.", false)
					return
				end
				act("mkBid", { id = v.id, amount = amount })
			end,
		})
	end
	local function askBuy(v: any)
		local price = v.buyout or v.price
		confirm({
			title = "BUY IT NOW",
			lines = {
				string.format('<b>%s</b> for <font color="#ffc85a"><b>%s million won</b></font>.', v.name or v.label or "?", num(price)),
				string.format("You have %s. It's yours at once (or as soon as you have room for it), and the seller is paid on their server, or when they next play.", num(market and market.money or 0)),
			},
			button = "BUY " .. num(price),
			color = C.good,
			onConfirm = function()
				act("mkBuy", { id = v.id })
			end,
		})
	end
	local function askCancel(v: any)
		confirm({
			title = "TAKE IT BACK?",
			lines = {
				string.format("<b>%s</b> comes off the Auction House and back to you.", v.name or v.label or "?"),
				string.format("The house keeps the %s million won deposit (it's only given back when something sells).", num(v.deposit or 0)),
			},
			button = "TAKE IT BACK",
			color = C.crimsonHi,
			onConfirm = function()
				act("mkCancel", { id = v.id })
			end,
		})
	end

	-- ── BROWSE ──
	local function cycle(list: { any }, current: any): any
		for i, e in list do
			if e[1] == current then
				return list[i % #list + 1][1]
			end
		end
		return list[1][1]
	end
	local function labelOf(list: { any }, current: any): string
		for _, e in list do
			if e[1] == current then
				return e[2]
			end
		end
		return list[1][2]
	end
	local function filterLists(): any
		local cat = market and market.catalog or {}
		local classes = { { nil, "ANY CLASS" } }
		for _, c in cat.classes or {} do
			table.insert(classes, { c.id, string.upper(c.name) })
		end
		local families = { { nil, "ANY FAMILY" } }
		for _, f in (cat.families and q.class and cat.families[q.class]) or {} do
			table.insert(families, { f.id, string.upper(f.name) })
		end
		local elements = { { nil, "ANY ELEMENT" } }
		for _, e in cat.elements or {} do
			table.insert(elements, { e.id, string.upper(e.name) })
		end
		local enchants = { { nil, "ANY ENCHANT" } }
		for _, e in cat.enchants or {} do
			table.insert(enchants, { e.id, string.upper(e.name) })
		end
		local grades = { { nil, "ANY GRADE" } }
		for g = 1, 6 do
			table.insert(grades, { g, LETTERS[g] .. "-GRADE" })
		end
		return {
			classes = classes,
			families = families,
			elements = elements,
			enchants = enchants,
			grades = grades,
			stars = { { nil, "ANY STARS" }, { 1, "★" }, { 2, "★★" }, { 3, "★★★" } },
			shiny = { { nil, "SHINY OR NOT" }, { true, "SHINY ONLY" }, { false, "NOT SHINY" } },
		}
	end
	local function setQ(key: string, value: any)
		q[key] = value
		q.page = 1
		if key == "class" then
			q.family = nil
		end
		if key == "kind" and value ~= "weapon" and value ~= nil then
			q.class, q.family, q.stars, q.shiny, q.enchant, q.element = nil, nil, nil, nil, nil, nil
		end
		search()
	end
	local function renderBrowse()
		local lists = filterLists()
		local weaponsOnly = q.kind == "weapon" or q.kind == nil
		local row1 = chipRow()
		local o = 0
		local function c(text: string, on: boolean, fn: () -> (), name: string?)
			o += 1
			chip(row1, text, on, fn, o, name)
		end
		c(labelOf(KINDS, q.kind), q.kind ~= nil, function()
			setQ("kind", cycle(KINDS, q.kind))
		end, "FilterKind")
		c("SORT: " .. labelOf(SORTS, q.sort), false, function()
			q.sort = cycle(SORTS, q.sort)
			q.page = 1
			search()
		end, "FilterSort")
		if narrow then
			local on = 0
			for _, k in { "grade", "class", "family", "stars", "shiny", "element", "enchant", "min", "max" } do
				if q[k] ~= nil then
					on += 1
				end
			end
			c(if showFilters then "FILTERS ▴" elseif on > 0 then string.format("FILTERS (%d) ▾", on) else "FILTERS ▾", on > 0, function()
				showFilters = not showFilters
				render()
			end, "FilterToggle")
		end
		local function rest()
			c(labelOf(lists.grades, q.grade), q.grade ~= nil, function()
				setQ("grade", cycle(lists.grades, q.grade))
			end, "FilterGrade")
			if weaponsOnly then
				c(labelOf(lists.classes, q.class), q.class ~= nil, function()
					setQ("class", cycle(lists.classes, q.class))
				end, "FilterClass")
				if q.class then
					c(labelOf(lists.families, q.family), q.family ~= nil, function()
						setQ("family", cycle(lists.families, q.family))
					end, "FilterFamily")
				end
				c(labelOf(lists.stars, q.stars), q.stars ~= nil, function()
					setQ("stars", cycle(lists.stars, q.stars))
				end, "FilterStars")
				c(labelOf(lists.shiny, q.shiny), q.shiny ~= nil, function()
					setQ("shiny", cycle(lists.shiny, q.shiny))
				end, "FilterShiny")
				c(labelOf(lists.elements, q.element), q.element ~= nil, function()
					setQ("element", cycle(lists.elements, q.element))
				end, "FilterElement")
				c(labelOf(lists.enchants, q.enchant), q.enchant ~= nil, function()
					setQ("enchant", cycle(lists.enchants, q.enchant))
				end, "FilterEnchant")
			end
			-- the price range
			o += 1
			local minBox = box(row1, if q.min then tostring(q.min) else "", "min price", 78, o, "MinPrice")
			o += 1
			local maxBox = box(row1, if q.max then tostring(q.max) else "", "max price", 78, o, "MaxPrice")
			local function priceChanged()
				local mn, mx = numberIn(minBox), numberIn(maxBox)
				if mn ~= q.min or mx ~= q.max then
					q.min, q.max, q.page = mn, mx, 1
					search()
				end
			end
			minBox.FocusLost:Connect(priceChanged)
			maxBox.FocusLost:Connect(priceChanged)
			c("CLEAR", false, function()
				q = { sort = q.sort, page = 1 }
				search()
			end, "FilterClear")
		end
		if showFilters then
			rest()
		end

		local b = market.browse or { rows = market.listings or {}, page = 1, pages = 1, total = #(market.listings or {}) }
		if market.searchable == false then
			note("Search is down for a moment (the index didn't answer). Your listings and bids are safe: MY LISTINGS and MY BIDS still work.", C.crimsonHi)
		end
		if (b.total or 0) == 0 then
			note(if q.kind or q.class or q.grade or q.stars or q.shiny ~= nil or q.enchant or q.element or q.min or q.max then "Nothing for sale matches that. CLEAR the filters to see everything." else "Nothing is for sale right now. Weapons and materials come out of Gates: put yours up on the SELL tab.")
		else
			note(string.format("%s for sale%s · page %d of %d", num(b.total), if market.worldwide then " on every server" else "", b.page or 1, b.pages or 1))
		end
		-- (what comes out of a Gate is rolled: its odds are shown here, as the market always has)
		local odds = market.odds
		if type(odds) == "table" and type(odds.stars) == "table" then
			local sw = odds.stars
			local total = math.max(1, (sw[1] or 0) + (sw[2] or 0) + (sw[3] or 0))
			note(string.format("A drop's odds out of a Gate: ★ %d%%, ★★ %d%%, ★★★ %d%%, Shiny 1 in %d. Nothing here changes them.", math.floor((sw[1] or 0) / total * 100 + 0.5), math.floor((sw[2] or 0) / total * 100 + 0.5), math.floor((sw[3] or 0) / total * 100 + 0.5), math.floor(1 / (odds.shiny or (1 / 60)) + 0.5)), C.faint)
		end
		for _, v in b.rows or {} do
			local status = nil
			if v.mine then
				status = '<font color="#ffc85a">YOUR LISTING</font>'
			elseif v.leading then
				status = '<font color="#7ad68c">YOU HAVE THE HIGH BID</font>'
			end
			card(nextOrder(), v, function(side)
				priceBlock(side, v)
				if v.mine then
					if (v.bids or 0) == 0 then
						button(side, "TAKE BACK", C.sub, true, function()
							local mine = nil
							for _, l in market.myListings or {} do
								if l.id == v.id then
									mine = l
								end
							end
							askCancel(mine or v)
						end, 2, "Cancel")
					end
				else
					if v.mode == "auction" and not v.leading then
						button(side, "BID", MANA, true, function()
							askBid(v)
						end, 2, "Bid")
					end
					if v.buyout then
						button(side, "BUY " .. num(v.buyout), C.good, (market.money or 0) >= v.buyout, function()
							askBuy(v)
						end, 3, "Buy")
					end
				end
			end, status, v.mode == "auction" and v.buyout ~= nil and not v.mine and not v.leading)
		end
		if (b.pages or 1) > 1 then
			local pager = chipRow(34)
			chip(pager, "◀ PREV", false, function()
				q.page = math.max(1, (b.page or 1) - 1)
				search()
			end, 1, "PrevPage")
			chip(pager, string.format("%d / %d", b.page or 1, b.pages or 1), true, function() end, 2, "PageNo")
			chip(pager, "NEXT ▶", false, function()
				q.page = math.min(b.pages or 1, (b.page or 1) + 1)
				search()
			end, 3, "NextPage")
		end
	end

	-- ── SELL ──
	local function pickToSell(kind: string, v: any, grade: number?)
		selling = { kind = kind, gear = v.gear, grade = grade, view = v }
		local suggestion = v.suggest and (v.suggest.prefill or v.suggest.worth) or v.value or 1
		form = { mode = if kind == "weapon" then "fixed" else "fixed", price = nil, buyout = nil, hours = 48, qty = nil, suggestion = suggestion }
		render()
	end
	local function renderSellForm()
		local v = selling.view
		local isMat = selling.kind ~= "weapon"
		local have = if selling.kind == "crystals" then market.sellables.crystals elseif selling.kind == "cores" then market.sellables.cores[selling.grade] else 1
		local qty = if isMat then math.clamp(form.qty or math.min(have, if selling.kind == "crystals" then 100 else 5), 1, math.max(1, have)) else 1
		local unitSuggest = nil
		if isMat then
			local s = if selling.kind == "crystals" then market.sellables.crystalSuggest else market.sellables.coreSuggest[selling.grade]
			unitSuggest = s and (s.prefill or s.worth) or 1
		end
		local suggested = if isMat then math.max(1, math.floor((unitSuggest or 1) * qty + 0.5)) else form.suggestion
		local price = form.price or suggested
		local hours = form.hours
		heading("PUT IT UP")
		local shown = table.clone(v)
		if isMat then
			shown.qty = qty
			shown.name = if selling.kind == "crystals" then string.format("%s mana crystals", num(qty)) else string.format("%s %s-rank monster cores", num(qty), LETTERS[selling.grade])
		end
		card(nextOrder(), shown, function(side)
			button(side, "PICK ANOTHER", C.sub, true, function()
				selling = nil
				render()
			end, 2, "Unpick")
		end)
		-- how it's sold
		local modeRow = chipRow()
		chip(modeRow, "FIXED PRICE", form.mode == "fixed", function()
			form.mode = "fixed"
			form.hours = 48
			render()
		end, 1, "ModeFixed")
		chip(modeRow, "AUCTION", form.mode == "auction", function()
			form.mode = "auction"
			form.hours = 24
			render()
		end, 2, "ModeAuction")
		for i, h in market.hours or { 12, 24, 48 } do
			chip(modeRow, tostring(h) .. "H", hours == h, function()
				form.hours = h
				render()
			end, 2 + i, "Hours" .. h)
		end
		-- the numbers
		local inputs = chipRow()
		local o = 0
		local function label(text: string)
			o += 1
			new("TextLabel", { Name = "Label", Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = text, TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 12, LayoutOrder = o, ZIndex = Z, Parent = inputs })
		end
		local qtyBox: TextBox? = nil
		if isMat then
			label("HOW MANY")
			o += 1
			qtyBox = box(inputs, tostring(qty), "how many", 64, o, "Qty")
			label(string.format("(you have %s)", num(have)))
		end
		label(if form.mode == "auction" then "STARTING BID" else "PRICE")
		o += 1
		local priceBox = box(inputs, tostring(price), "price", 96, o, "SellPrice")
		local buyoutBox: TextBox? = nil
		if form.mode == "auction" then
			label("BUYOUT (optional)")
			o += 1
			buyoutBox = box(inputs, if form.buyout then tostring(form.buyout) else "", "none", 96, o, "SellBuyout")
		end
		local function read()
			if qtyBox then
				local n = numberIn(qtyBox)
				if n and n ~= form.qty then
					form.qty = n
					form.price = nil
				end
			end
			form.price = numberIn(priceBox) or form.price
			if buyoutBox then
				form.buyout = numberIn(buyoutBox)
			end
		end
		priceBox.FocusLost:Connect(function()
			read()
			render()
		end)
		if qtyBox then
			qtyBox.FocusLost:Connect(function()
				read()
				render()
			end)
		end
		if buyoutBox then
			buyoutBox.FocusLost:Connect(function()
				read()
				render()
			end)
		end
		-- what it costs and what it brings
		local worth = if isMat then (v.unit or 1) * qty else (v.suggest and v.suggest.worth or v.value or 1)
		local recent = if isMat then nil else (v.suggest and v.suggest.recent)
		local deposit = math.max(1, math.floor(worth * (market.deposit or 0.01) * (hours / 12) + 0.5))
		local fee = math.floor(price * (market.fee or 0.1) + 0.5)
		local lines = {}
		if isMat then
			local s = if selling.kind == "crystals" then market.sellables.crystalSuggest else market.sellables.coreSuggest[selling.grade]
			table.insert(lines, string.format("Suggested: %s each (%s for %s)%s.", num(unitSuggest), num(suggested), num(qty), if s and s.recent then string.format(", from %d recent sale%s", s.sales or 0, if s.sales == 1 then "" else "s") else " (what an hour of play brings)"))
		else
			table.insert(lines, string.format("Suggested: %s (its worth, enchants and all)%s.", num(worth), if recent then string.format("; recent sales of this weapon point to %s", num(recent)) else ""))
		end
		table.insert(lines, string.format('Deposit now: <font color="#ffc85a">%s million won</font>, given back when it sells (kept if it doesn\'t, or if you take it back).', num(deposit)))
		if form.mode == "auction" then
			table.insert(lines, string.format("If it sells at %s: the house keeps %s (%s), you get %s and the deposit back. Bids beat the high bid by 5%%; a bid in the last minute adds a minute.", num(price), num(fee), pct(market.fee), num(price - fee)))
		else
			table.insert(lines, string.format("When it sells: the house keeps %s (%s), you get %s and the deposit back.", num(fee), pct(market.fee), num(price - fee)))
		end
		for _, l in lines do
			note(l)
		end
		local go = chipRow(36)
		button(go, "REVIEW AND LIST", GOLD, market.alive == true, function()
			read()
			local p = form.price or suggested
			local itemPayload
			if selling.kind == "weapon" then
				itemPayload = { kind = "weapon", gear = selling.gear }
			elseif selling.kind == "crystals" then
				itemPayload = { kind = "crystals", qty = form.qty or qty }
			else
				itemPayload = { kind = "cores", grade = selling.grade, qty = form.qty or qty }
			end
			local fee2 = math.floor(p * (market.fee or 0.1) + 0.5)
			local cLines = {
				string.format("<b>%s</b>", shown.name or shown.label or "?"),
				if form.mode == "auction" then string.format("An auction for %d hours, starting at %s%s.", hours, num(p), if form.buyout then string.format(", buyout %s", num(form.buyout)) else ", no buyout") else string.format("A fixed price of %s, for %d hours.", num(p), hours),
				string.format("It leaves your life now and is held by the house. Deposit now: %s.", num(deposit)),
				string.format("Sold at %s: the house keeps %s, you get %s and the deposit back. Unsold: it comes back to you.", num(p), num(fee2), num(p - fee2)),
			}
			confirm({
				title = "LIST IT?",
				lines = cLines,
				button = "LIST IT",
				onConfirm = function()
					act("mkSell", { item = itemPayload, mode = form.mode, price = p, buyout = if form.mode == "auction" then form.buyout else nil, hours = hours })
				end,
			})
		end, 1, "Review")
	end
	local function renderSell()
		if not market.alive then
			note("Start a life to sell what it carries. What the house owes you waits for it.")
			return
		end
		local lim = market.limits or {}
		note(string.format("You have %d of %d listings up. Pick what to sell.", lim.listed or 0, lim.listings or 8))
		if selling then
			renderSellForm()
			return
		end
		local s = market.sellables or { weapons = {} }
		heading("WEAPONS")
		if #(s.weapons or {}) == 0 then
			note("You don't have any weapons. The workshops sell plain ones; Gates drop the rest.")
		end
		for _, v in s.weapons or {} do
			card(nextOrder(), v, function(side)
				local worth = v.suggest and v.suggest.worth or v.value
				new("TextLabel", { Name = "Worth", Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "≈ " .. num(worth) .. " M", TextColor3 = C.sub, FontFace = F.uiBold, TextSize = 12, LayoutOrder = 1, ZIndex = Z, Parent = side })
				button(side, "SELL", GOLD, true, function()
					pickToSell("weapon", v)
				end, 2, "Sell")
			end)
		end
		heading("MATERIALS")
		local any = false
		if (s.crystals or 0) > 0 then
			any = true
			local v = { kind = "crystals", name = string.format("Mana Crystals (you have %s)", num(s.crystals)), qty = s.crystals, unit = s.crystalSuggest and s.crystalSuggest.worth or 2, rarity = "rare", effect = "Shards of the crystals monsters carry. The Forge takes them.", enchants = {} }
			card(nextOrder(), v, function(side)
				button(side, "SELL", GOLD, true, function()
					pickToSell("crystals", v)
				end, 2, "SellCrystals")
			end)
		end
		for g = 1, 6 do
			local n = s.cores and s.cores[g] or 0
			if n > 0 then
				any = true
				local v = { kind = "cores", grade = LETTERS[g], name = string.format("%s-rank Monster Cores (you have %s)", LETTERS[g], num(n)), qty = n, unit = s.coreSuggest and s.coreSuggest[g] and s.coreSuggest[g].worth or 1, rarity = "epic", effect = "A Gate boss's core. The Forge takes them for weapons of this grade or lower.", enchants = {} }
				card(nextOrder(), v, function(side)
					button(side, "SELL", GOLD, true, function()
						pickToSell("cores", v, g)
					end, 2, "SellCores" .. g)
				end)
			end
		end
		if not any then
			note("No mana crystals or monster cores. Every Gate has crystals; a Gate's boss carries a core.")
		end
	end

	-- ── MY LISTINGS ──
	local function renderListings()
		local lim = market.limits or {}
		note(string.format("%d of %d listings up. Deposits held: they come back with a sale.", lim.listed or 0, lim.listings or 8))
		if #(market.myListings or {}) == 0 then
			note("Nothing up right now. SELL puts a weapon or materials up for every server.")
		end
		for _, v in market.myListings or {} do
			local status
			if v.status == "pending" then
				status = '<font color="#9aa6c0">BEING LISTED...</font>'
			elseif v.status == "ending" then
				status = '<font color="#9aa6c0">ENDED: SETTLING</font>'
			elseif v.mode == "auction" then
				status = if (v.bids or 0) > 0 then string.format('<font color="#7ad68c">%d BID%s</font> · high bid %s', v.bids, if v.bids == 1 then "" else "S", num(v.price)) else "NO BIDS YET"
			else
				status = "FIXED PRICE"
			end
			card(nextOrder(), v, function(side)
				priceBlock(side, v)
				if v.canCancel then
					button(side, "TAKE BACK", C.sub, true, function()
						askCancel(v)
					end, 2, "Cancel")
				end
			end, status .. string.format(" · deposit %s", num(v.deposit)))
		end
		if #(market.locker or {}) > 0 or (market.wallet or 0) > 0 then
			heading("WAITING FOR YOU")
			if (market.wallet or 0) > 0 then
				note(string.format("%s million won waits for your next life.", num(market.wallet)))
			end
			for _, v in market.locker or {} do
				card(nextOrder(), v, function(side)
					button(side, "CLAIM", C.good, market.alive == true, function()
						act("mkClaim", {})
					end, 2, "Claim")
				end, "Make room in your stash (it holds 30), or start a life, and it's yours.")
			end
		end
	end

	-- ── MY BIDS ──
	local function renderBids()
		local lim = market.limits or {}
		note(string.format("%d of %d bids out. Held from your money: %s million won (bids and deposits).", lim.bidding or 0, lim.bids or 20, num(market.held)))
		if #(market.myBids or {}) == 0 then
			note("No bids out. BROWSE and BID: your money is held, and comes straight back if someone beats you.")
		end
		for _, v in market.myBids or {} do
			local status
			if v.status == "pending" then
				status = '<font color="#9aa6c0">BEING PLACED...</font>'
			elseif v.status == "ending" then
				status = '<font color="#9aa6c0">ENDED: SETTLING</font>'
			elseif v.leading then
				status = string.format('<font color="#7ad68c">YOU LEAD</font> with %s', num(v.myBid))
			elseif v.outbid then
				status = string.format('<font color="#e2564c">OUTBID</font> · your %s came back · high bid %s', num(v.myBid), num(v.price))
			else
				status = string.format('<font color="#e2564c">OUTBID</font> (your %s is on its way back) · high bid %s', num(v.myBid), num(v.price))
			end
			card(nextOrder(), v, function(side)
				priceBlock(side, v)
				if v.status == "live" and v.mode == "auction" and not v.leading then
					button(side, "RAISE", MANA, true, function()
						askBid(v)
					end, 2, "Raise")
				end
			end, status)
		end
	end

	-- ── HISTORY ──
	local function renderHistory()
		if #(market.history or {}) == 0 then
			note("Nothing yet. What you win, sell and get back is kept here.")
		end
		for _, h in market.history or {} do
			local tag = WHY[h.why] or { string.upper(h.why or "?"), C.sub }
			local r = HunterUi.row(body, nextOrder(), tag[2])
			r.Name = "HistoryRow"
			new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = r })
			new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
			new("TextLabel", { Name = "Tag", Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, RichText = true, Text = string.format('<font color="#%s"><b>%s</b></font>  <font color="#9aa6c0">%s</font>', hex(tag[2]), tag[1], ago(h.ago)), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub, FontFace = F.display, TextSize = 12, LayoutOrder = 1, ZIndex = Z, Parent = r })
			new("TextLabel", { Name = "Text", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, TextWrapped = true, Text = h.text or "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.text, FontFace = F.uiMedium, TextSize = 13, LayoutOrder = 2, ZIndex = Z, Parent = r })
			if h.item and type(h.item.enchants) == "table" and #h.item.enchants > 0 then
				WeaponCard.chips(r, h.item.enchants, { order = 3, size = UDim2.new(1, 0, 0, 18) })
			end
		end
	end

	render = function()
		for _, c in body:GetChildren() do
			if not (c:IsA("UIListLayout") or c:IsA("UIPadding")) then
				c:Destroy()
			end
		end
		timers = {}
		orderN = 0
		if not market then
			note("Opening the Auction House...")
			return
		end
		local where
		if market.closed then
			where = '<font color="#e2564c"><b>CLOSED FOR A MOMENT</b></font>'
		elseif market.worldwide then
			where = '<font color="#7ad68c"><b>WORLDWIDE</b></font> · every server'
		else
			where = '<font color="#ffb050"><b>THIS SERVER ONLY</b></font> (offline mode: Roblox\'s stores can\'t be reached)'
		end
		sub.Text = string.format('%s  ·  Your money: <font color="#ffc85a"><b>%s million won</b></font>%s  ·  fee %s', where, num(market.money), if (market.held or 0) > 0 then string.format("  ·  held: %s", num(market.held)) else "", pct(market.fee))
		local lim = market.limits or {}
		local tabs = m.tabsBar
		pcall(function()
			(tabs:FindFirstChild("Tab_listings") :: TextButton).Text = string.format("MY LISTINGS (%d)", lim.listed or 0);
			(tabs:FindFirstChild("Tab_bids") :: TextButton).Text = string.format("MY BIDS (%d)", lim.bidding or 0)
		end)
		if market.closed then
			note("The Auction House can't reach Roblox's stores right now. Nothing of yours is lost: everything you have in it is kept, and it opens again by itself.", C.crimsonHi)
			return
		end
		if tab == "browse" then
			renderBrowse()
		elseif tab == "sell" then
			renderSell()
		elseif tab == "listings" then
			renderListings()
		elseif tab == "bids" then
			renderBids()
		else
			renderHistory()
		end
	end

	m.tab("browse", "BROWSE", function()
		tab = "browse"
		closeConfirm()
		render()
	end)
	m.tab("sell", "SELL", function()
		tab = "sell"
		closeConfirm()
		render()
	end)
	m.tab("listings", "MY LISTINGS", function()
		tab = "listings"
		closeConfirm()
		render()
	end)
	m.tab("bids", "MY BIDS", function()
		tab = "bids"
		closeConfirm()
		render()
	end)
	m.tab("history", "HISTORY", function()
		tab = "history"
		closeConfirm()
		render()
	end)
	m.tab("refresh", "REFRESH", function()
		m.setTab(tab)
		local payload = table.clone(q)
		act("mkOpen", payload, true)
	end)
	m.setTab("browse")
	render()
	-- the timers count down between fetches; a fetch now and then keeps the list fresh
	task.spawn(function()
		local ticks, idle = 0, 0
		while open == frame and frame.Parent and idle < 3 do
			local t0 = os.clock()
			task.wait(1)
			-- (a test's task.wait that doesn't wait would spin this forever)
			idle = if os.clock() - t0 < 0.25 then idle + 1 else 0
			ticks += 1
			for _, t in timers do
				if t.label.Parent then
					local l = t.left - (os.clock() - t.at)
					t.label.Text = string.format(t.fmt, left(l))
				end
			end
			if ticks % 30 == 0 and confirmFrame == nil and open == frame then
				search()
			end
		end
	end)
	task.spawn(function()
		local payload = table.clone(q)
		payload.catalog = true
		act("mkOpen", payload, true)
	end)
	-- (for the screen rig: drive it like a player)
	return {
		tab = function(id: string)
			tab = id
			m.setTab(id)
			closeConfirm()
			render()
		end,
		bid = function(index: number?)
			local rows = market and market.browse and market.browse.rows or {}
			for i, v in rows do
				if (index == nil and v.mode == "auction" and not v.mine) or i == index then
					askBid(v)
					return
				end
			end
		end,
		sell = function(index: number?, mode: string?)
			tab = "sell"
			m.setTab("sell")
			local s = market and market.sellables
			local v = s and s.weapons and s.weapons[index or 1]
			if v then
				pickToSell("weapon", v)
				if mode then
					form.mode = mode
					form.hours = if mode == "auction" then 24 else 48
					render()
				end
			end
		end,
		filter = function(key: string, value: any)
			setQ(key, value)
		end,
	}
end

return AuctionUI
