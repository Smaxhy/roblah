--[[
	THE PEOPLE OF THE AUCTION HOUSE, drawn: the pieces client/UI/AuctionUI is built with that are
	about who sells a thing and what it does for you, on their own so the screen itself stays short.
		P.face(parent, who, px, z, order)     the head of whoever sells it (UI/AvatarView: an R6 head,
		                                      built when it's in sight); a player's own picture
		P.fit(v)                              what it does for you, in a few words, and its colour
		P.seller(parent, v, o)                one line: the face, the name, what they do, CITY
		P.sellerBox(parent, v, o)             the same, large, with why they sell it
		P.pick(parent, v, o)                  the best thing for you today, big, with one button
		P.offer(frame, v, o)                  talking about the price: three offers, their answer
		P.bidders(parent, v, o)               who is bidding: faces, what they say, how much
		P.ask(parent, ask, o)                 somebody wants what you listed: SELL or no thanks
		P.sells(parent, v, o)                 a thing of yours that sells well: who wants it, for what
		P.wants(parent, who, say, o)          who might want it, in a line
		P.way(parent, o)                      one of the ways to sell a thing, as a card you press
		P.sold(frame, h, o)                   the moment it's sold: who has it, what you got
		P.tale(parent, v, o)                  somebody with a story is here: the first card on the page
		P.talk(parent, v, o)                  their page: what they tell you, what they ask, what you
		                                      say, what they say to that, and the price
		P.said(frame, o)                      the last thing they say, when there's nothing to buy
	`v` is a listing as server/AuctionHouse sends it (rowOf): v.who is somebody of the city.
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local AvatarView = require(script.Parent:WaitForChild("AvatarView"))
local SpecialCard = require(script.Parent:WaitForChild("SpecialCard")) :: any
local Money = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Engine"):WaitForChild("Money"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local P = {}

local GOLD, GOOD, CITY = Theme.tint.gold, Theme.tint.green, Theme.tint.teal
local WHITE = Color3.new(1, 1, 1)

local function hex(c: Color3): string
	return string.format("%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
P.hex = hex

-- a line of words that wraps and grows
local function words(parent: Instance, name: string, text: string, size: number, color: Color3, font: any, order: number?, props: any?): TextLabel
	local l = new("TextLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		RichText = true,
		TextWrapped = true,
		Text = text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color,
		FontFace = font,
		TextSize = size,
		LayoutOrder = order or 0,
		ZIndex = if parent:IsA("GuiObject") then parent.ZIndex else 1,
		Parent = parent,
	})
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end
P.words = words
local function column(parent: Instance, name: string, pad: number, order: number?, size: UDim2?, at: UDim2?): Frame
	return new("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Size = size or UDim2.new(1, 0, 0, 0),
		Position = at or UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order or 0,
		ZIndex = if parent:IsA("GuiObject") then parent.ZIndex else 1,
		Parent = parent,
	}, { new("UIListLayout", { Padding = UDim.new(0, pad), SortOrder = Enum.SortOrder.LayoutOrder }) })
end
-- a small tag: one word on its own colour
local function tag(parent: Instance, name: string, text: string, color: Color3, order: number?): TextLabel
	return new("TextLabel", {
		Name = name,
		BackgroundColor3 = C.panel:Lerp(color, 0.22),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, 18),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = text,
		TextColor3 = color:Lerp(WHITE, 0.25),
		FontFace = F.display,
		TextSize = 12,
		LayoutOrder = order or 0,
		ZIndex = if parent:IsA("GuiObject") then parent.ZIndex + 1 else 1,
		Parent = parent,
	}, { Kit.corner(5), Kit.padding(0, 6, 0, 6) })
end
P.tag = tag

function P.face(parent: Instance, v: any, px: number, z: number, order: number?, at: UDim2?): Frame
	local who = v.who
	if type(who) == "table" and type(who.look) == "table" then
		local view = AvatarView.new({}, { size = UDim2.fromOffset(px, px), position = at, framing = "portrait", background = C.panelLo, zIndex = z, order = order or 0 })
		view.frame.Name = "Face"
		view.frame.Parent = parent
		view:set({ person = who.look, age = who.age })
		return view.frame
	end
	-- (a player: Roblox's own picture of them)
	local f = Kit.who({ name = v.seller or "Hunter", id = v.sellerId, size = px, order = order or 0, zIndex = z, parent = parent })
	if at then
		f.Position = at
	end
	return f
end

-- WHAT IT DOES FOR YOU, against what you hold or wear, in a few words (server: v.fit)
function P.fit(v: any): (string?, Color3, boolean?)
	local f = v.fit
	if type(f) ~= "table" then
		return nil, C.sub, nil
	elseif type(f.no) == "string" then
		return f.no, C.faint, nil
	end
	local up = f.up
	if type(up) ~= "number" then
		if v.kind == "crystals" or v.kind == "cores" then
			return "For the Forge", Theme.tint.blue, nil
		end
		return nil, C.sub, nil
	end
	if v.kind == "weapon" then
		if up > 0 then
			return string.format("+%d power for you", up), GOOD, true
		elseif up < 0 then
			return string.format("%d power less than yours", -up), C.faint, false
		end
		return "As strong as yours", C.sub, nil
	end
	if up > 0 then
		return if f.own == "room" then "Room for one more" elseif f.own then "You have none on" else "Better than yours", GOOD, true
	elseif up < 0 then
		return "Yours is better", C.faint, false
	end
	return "As good as yours", C.sub, nil
end

-- one line: the face, the name, what they do. o: { px, order, z, size, sub (false: only the name),
-- tight (a small card: CITY stands in the second line, so the name has the whole first one) }
function P.seller(parent: Instance, v: any, o: any): Frame
	local px = o.px or 28
	local z = o.z or (if parent:IsA("GuiObject") then parent.ZIndex else 1)
	local who = v.who
	local row = new("Frame", { Name = "Seller", BackgroundTransparency = 1, Size = o.size or UDim2.new(1, 0, 0, px), Position = o.position, AnchorPoint = o.anchor, LayoutOrder = o.order or 0, ZIndex = z, Parent = parent })
	P.face(row, v, px, z, 0)
	local tagW = 0
	if v.city and not o.tight then
		local t = tag(row, "CityTag", "CITY", CITY, 2)
		t.AnchorPoint = Vector2.new(1, 0)
		t.Position = UDim2.new(1, 0, 0, if px >= 26 then 0 else (px - 18) // 2)
		tagW = 42
	end
	local two = o.sub ~= false and px >= 26
	words(row, "SellerName", if v.mine then "You" else (v.seller or "A Hunter"), 12, C.text, F.uiBold, 1, {
		AutomaticSize = Enum.AutomaticSize.None,
		Position = UDim2.fromOffset(px + 7, 0),
		Size = UDim2.new(1, -(px + 7 + tagW), if two then 0 else 1, if two then px // 2 + 1 else 0),
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	if two then
		local job = if who then who.job or "" elseif v.mine then "Your listing" else "Another player"
		if v.city and o.tight then
			-- (a phone's card has no room for what they do: that's on their page)
			job = string.format('<font color="#%s"><b>CITY</b></font>', hex(CITY))
		end
		words(row, "SellerJob", job, 12, C.faint, F.ui, 2, {
			AutomaticSize = Enum.AutomaticSize.None,
			Position = UDim2.fromOffset(px + 7, px // 2 + 1),
			Size = UDim2.new(1, -(px + 7), 0, px // 2),
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
	end
	return row
end

-- the same, large, with why they sell it
function P.sellerBox(parent: Instance, v: any, o: any): Frame
	local who = v.who or {}
	local z = o.z or (if parent:IsA("GuiObject") then parent.ZIndex else 1)
	local px = o.px or 64
	local box = new("Frame", { Name = "SellerBox", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, px + 20), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, ZIndex = z, Parent = parent }, {
		Kit.corner(8),
	})
	P.face(box, v, px, z + 1, 0, UDim2.fromOffset(10, 10))
	local col = column(box, "Words", 3, 1, UDim2.new(1, -(px + 32), 0, 0), UDim2.fromOffset(px + 22, 9))
	new("UIPadding", { PaddingBottom = UDim.new(0, 9), Parent = col })
	local top = new("Frame", { Name = "NameRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 1, ZIndex = z, Parent = col }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
	})
	words(top, "SellerName", if v.mine then "You" else (v.seller or "A Hunter"), 14, C.text, F.uiBold, 1, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), TextWrapped = false })
	if v.city then
		tag(top, "CityTag", "CITY", CITY, 2)
	end
	if who.known then
		tag(top, "KnownTag", "CHEAPER FOR YOU", GOOD, 3)
	end
	words(col, "SellerJob", (who.job or "Another player") .. (if who.rank and who.rank ~= "" then " · " .. who.rank .. "-rank Hunter" else ""), 12, C.sub, F.uiMedium, 2)
	if who.line then
		words(col, "SellerLine", "“" .. who.line .. "”", 14, C.text, F.uiMedium, 3)
	end
	return box
end

-- THE BEST THING FOR YOU TODAY: the first thing on the page. o: { order, narrow, name (its name),
-- facts, color, item (for ItemPreview), left, timer(label), canPay, onOpen, onGo }
function P.pick(parent: Instance, v: any, o: any): Frame
	local z = if parent:IsA("GuiObject") then parent.ZIndex else 1
	local narrow = o.narrow
	local px = if narrow then 104 else 164
	local card = new("TextButton", {
		Name = "Pick",
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = C.panelHi,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, px + 20),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = o.order or 0,
		ZIndex = z,
		Parent = parent,
	}, {
		Kit.corner(10),
		Kit.stroke(C.accent, 1.2, 0.35),
	})
	card.Activated:Connect(function()
		Motion.run(card, o.onOpen)
	end)
	ItemPreview.item(card, o.item, { size = UDim2.fromOffset(px, px), position = UDim2.fromOffset(10, 10), zIndex = z + 1, corner = 8, speed = 0.5 })
	local sideW = if narrow then 0 else 216
	local col = column(card, "Words", 4, 1, UDim2.new(1, -(px + 32 + sideW), 0, 0), UDim2.fromOffset(px + 22, 10))
	words(col, "PickWord", "BEST FOR YOU TODAY", 12, C.accent:Lerp(WHITE, 0.2), F.display, 1)
	words(col, "ItemName", o.name, 17, o.color:Lerp(WHITE, 0.25), F.uiBold, 2)
	words(col, "Facts", o.facts, 12, C.sub, F.ui, 3)
	local fit, fitColor = P.fit(v)
	if fit then
		words(col, "Fit", fit, 14, fitColor, F.uiBold, 4)
	end
	if not narrow then
		P.seller(col, v, { px = 34, order = 5, z = z + 1, size = UDim2.fromOffset(240, 34) })
		if v.who and v.who.line then
			words(col, "SellerLine", "“" .. v.who.line .. "”", 13, C.text, F.uiMedium, 6)
		end
	end
	-- the price, its clock, and the one button
	local isBid = v.mode == "auction" and v.buyout == nil
	local cost = if isBid then v.minBid or v.price else v.buyout or v.price
	local side
	if narrow then
		side = column(card, "Side", 8, 2, UDim2.new(1, -20, 0, 0), UDim2.fromOffset(10, px + 20))
		new("UIPadding", { PaddingBottom = UDim.new(0, 10), Parent = side })
		P.seller(side, v, { px = 34, order = 1, z = z + 1 })
		if v.who and v.who.line then
			words(side, "SellerLine", "“" .. v.who.line .. "”", 13, C.text, F.uiMedium, 2)
		end
	else
		side = column(card, "Side", 4, 2, UDim2.fromOffset(sideW - 6, 0), UDim2.new(1, -(sideW + 4), 0, 16))
		words(side, "PriceWord", if isBid then "BID FROM" else "PRICE", 12, C.faint, F.display, 1, { TextXAlignment = Enum.TextXAlignment.Right })
		words(side, "Price", Money.say(cost), 22, GOLD, F.display, 2, { TextXAlignment = Enum.TextXAlignment.Right })
		local clock = words(side, "Timer", o.left, 12, C.sub, F.uiMedium, 3, { TextXAlignment = Enum.TextXAlignment.Right })
		o.timer(clock)
		new("Frame", { Name = "Gap", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 6), LayoutOrder = 4, ZIndex = z, Parent = side })
	end
	Kit.button({
		name = "PickGo",
		text = (if isBid then "BID" else "BUY") .. (if narrow then " · " .. string.upper(Money.say(cost)) else ""),
		style = "primary",
		textSize = 17,
		size = UDim2.new(1, 0, 0, 48),
		order = 5,
		enabled = o.canPay ~= false,
		zIndex = z + 1,
		parent = side,
		onClick = o.onGo,
	})
	return card
end

-- ── TALKING ABOUT THE PRICE ─────────────────────────────────────────────────
-- three offers under a price, each lower than the last: { { amount, word } }
function P.offers(price: number): { { any } }
	local out, had = {}, {}
	for _, s in { { 0.95, "SAFE" }, { 0.86, "BOLD" }, { 0.74, "CHEEKY" } } do
		local n = price * (s[1] :: number)
		-- (round numbers, the way people say them)
		local step = if n >= 20000 then 1000 elseif n >= 2000 then 100 elseif n >= 200 then 10 elseif n >= 60 then 5 else 1
		local a = math.max(1, math.floor(n / step) * step)
		if a >= price then
			a = price - 1
		end
		if a >= 1 and not had[a] then
			had[a] = true
			table.insert(out, { a, s[2] })
		end
	end
	return out
end

-- a window over the page: their face, what they say, three offers; then their answer, and BUY.
-- o: { z, narrow, name, ask(amount) -> { ok, r, line, price, error }, onBuy(price), onClose }
function P.offer(frame: Instance, v: any, o: any): Frame
	local z = o.z
	local scrim = new("TextButton", { Name = "Confirm", AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.3, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = frame }, { Kit.corner(12) })
	local panel = new("Frame", {
		Name = "Offer",
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.94, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.panel,
		ZIndex = z + 1,
		Parent = scrim,
	}, {
		new("UISizeConstraint", { MaxSize = Vector2.new(520, 680) }),
		Kit.corner(12),
		Kit.stroke(C.accent, 1.5, 0.25),
		Kit.padding(16, 16, 16, 16),
		new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	Motion.enter(panel)
	local who = v.who or {}
	local px = if o.narrow then 76 else 96
	local talk = new("Frame", { Name = "Talk", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, px), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = z + 2, Parent = panel })
	P.face(talk, v, px, z + 3, 0)
	local col = column(talk, "Words", 4, 1, UDim2.new(1, -(px + 12), 0, 0), UDim2.fromOffset(px + 12, 0))
	col.ZIndex = z + 2
	words(col, "SellerName", v.seller or "", 17, C.text, F.uiBold, 1)
	words(col, "SellerJob", who.job or "", 12, C.sub, F.uiMedium, 2)
	-- what they say, in a bubble of its own
	local bubble = new("Frame", { Name = "Bubble", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, ZIndex = z + 2, Parent = col }, { Kit.corner(8), Kit.padding(9, 11, 9, 11) })
	local line = words(bubble, "Says", string.format("“%s. That's the price.”", Money.say(v.price)), 14, C.text, F.uiMedium, 1)
	line.ZIndex = z + 3
	local body = column(panel, "Ask", 10, 2)
	body.ZIndex = z + 2
	local function clear()
		for _, c in body:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end
	local function done(price: number, r: string)
		clear()
		local cheaper = price < (v.price or price)
		words(body, "Result", if cheaper then string.format('<font color="#%s">%s</font>  →  <font color="#%s"><b>%s</b></font>', hex(C.faint), if o.narrow then Money.short(v.price) else Money.say(v.price), hex(GOLD), Money.say(price)) else string.format("Still <b>%s</b>.", Money.say(price)), 17, if cheaper then GOLD else C.text, F.uiBold, 1, { TextXAlignment = Enum.TextXAlignment.Center }).ZIndex = z + 3
		local _ = r
		Kit.button({ name = "OfferBuy", text = "BUY FOR " .. Money.say(price), style = "primary", textSize = 17, size = UDim2.new(1, 0, 0, 48), order = 2, enabled = o.money == nil or o.money >= price, zIndex = z + 3, parent = body, onClick = function()
			o.onBuy(price)
		end })
		Kit.button({ name = "OfferLater", text = "Not now", plain = true, style = "ghost", textSize = 14, size = UDim2.new(1, 0, 0, 40), order = 3, zIndex = z + 3, parent = body, onClick = o.onClose })
	end
	words(body, "AskWord", "What do you offer? You can ask once.", 14, C.sub, F.uiMedium, 1).ZIndex = z + 3
	local offers = P.offers(v.price or 1)
	local row = new("Frame", { Name = "Offers", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 2, ZIndex = z + 2, Parent = body }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, s in offers do
		local amount = s[1] :: number
		Kit.button({
			name = "Offer" .. i,
			text = string.format('%s\n<font size="12" color="#%s">%s</font>', Money.short(amount), hex(C.sub), s[2]),
			plain = true,
			style = "secondary",
			textSize = 17,
			size = UDim2.new(1 / #offers, -8 * (#offers - 1) / #offers, 1, 0),
			order = i,
			zIndex = z + 3,
			parent = row,
			onClick = function()
				local res = o.ask(amount)
				if not (panel.Parent and body.Parent) then
					return
				end
				if type(res) == "table" and res.ok then
					line.Text = "“" .. (res.line or "...") .. "”"
					Motion.bump(bubble)
					Motion.sound(if res.r == "no" then "deny" else "confirm")
					done(res.price or v.price, res.r or "no")
				else
					line.Text = "..."
					clear()
					words(body, "Result", (type(res) == "table" and res.error) or "No answer. Try again in a moment.", 14, C.sub, F.uiMedium, 1).ZIndex = z + 3
					Kit.button({ name = "OfferLater", text = "Back", plain = true, style = "ghost", textSize = 14, size = UDim2.new(1, 0, 0, 40), order = 3, zIndex = z + 3, parent = body, onClick = o.onClose })
				end
			end,
		})
	end
	Kit.button({ name = "OfferLater", text = "Not now", plain = true, style = "ghost", textSize = 14, size = UDim2.new(1, 0, 0, 40), order = 3, zIndex = z + 3, parent = body, onClick = o.onClose })
	Kit.tapOut(scrim, o.onClose)
	return scrim
end

-- ── WHO IS BIDDING ──────────────────────────────────────────────────────────
-- the last few, newest first: their face, what they say, how much (v.history, v.people)
function P.bidders(parent: Instance, v: any, o: any): Frame
	local z = o.z or (if parent:IsA("GuiObject") then parent.ZIndex else 1)
	local list = column(parent, "Bidders", 6, o.order)
	local h = v.history or {}
	local top = 0
	for i, e in h do
		if type(e) == "table" and e.a and not e.out then
			top = i
		end
	end
	local me: number? = nil
	pcall(function()
		me = ((game:GetService("Players") :: any).LocalPlayer :: any).UserId
	end)
	local n = 0
	for i = #h, math.max(1, #h - (o.most or 5) + 1), -1 do
		local e = h[i]
		if type(e) == "table" then
			n += 1
			local lead = i == top
			local row = new("Frame", { Name = "Bidder", BackgroundColor3 = if lead then C.panelHi else C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 46), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = n, ZIndex = z, Parent = list }, {
				Kit.corner(8),
				if lead then Kit.stroke(C.accent, 1, 0.4) else nil,
			})
			local who = type(v.people) == "table" and v.people[e.w]
			P.face(row, if who then { who = who } else { seller = if e.me then "You" else e.n, sellerId = if e.me then me else nil }, 34, z + 1, 0, UDim2.fromOffset(7, 6))
			local col = column(row, "Words", 1, 1, UDim2.new(1, -(50 + 124), 0, 0), UDim2.fromOffset(50, 6))
			new("UIPadding", { PaddingBottom = UDim.new(0, 7), Parent = col })
			words(col, "Name", if e.me then "You" else tostring(e.n or "Somebody"), 13, if e.me then GOOD elseif e.out then C.sub else C.text, F.uiBold, 1)
			if type(e.say) == "string" then
				words(col, "Say", "“" .. e.say .. "”", 12, C.sub, F.uiMedium, 2)
			elseif who and who.job then
				words(col, "Say", who.job, 12, C.faint, F.ui, 2)
			end
			local side = column(row, "Side", 1, 2, UDim2.fromOffset(118, 0), UDim2.new(1, -126, 0, 6))
			local right = { TextXAlignment = Enum.TextXAlignment.Right }
			if e.out then
				words(side, "Amount", "gives up", 12, C.faint, F.uiMedium, 1, right)
			else
				words(side, "Amount", Money.say(e.a or 0), 13, if lead then GOLD else C.sub, F.uiBold, 1, right)
				if lead then
					words(side, "Lead", "HIGHEST", 12, C.accent:Lerp(WHITE, 0.2), F.display, 2, right)
				end
			end
		end
	end
	return list
end

-- ── SOMEBODY WANTS WHAT YOU LISTED ──────────────────────────────────────────
-- a: { name, job, look, age, a = what they pay, gets = what is left for you, line, full, yes };
-- o: { order, z, canSell, onYes, onNo }
function P.ask(parent: Instance, a: any, o: any): Frame
	local z = o.z or (if parent:IsA("GuiObject") then parent.ZIndex else 1)
	local box = new("Frame", { Name = "Ask", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, ZIndex = z, Parent = parent }, {
		Kit.corner(8),
		Kit.stroke(C.accent, 1.2, 0.3),
		Kit.padding(10, 10, 10, 10),
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local px = 52
	local top = new("Frame", { Name = "Who", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, px), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = z, Parent = box })
	P.face(top, { who = a }, px, z + 1, 0)
	local col = column(top, "Words", 2, 1, UDim2.new(1, -(px + 10), 0, 0), UDim2.fromOffset(px + 10, 0))
	words(col, "Offers", string.format('%s offers <font color="#%s"><b>%s</b></font>%s', a.name or "Somebody", hex(GOLD), Money.say(a.a), if a.full then ": your price" else ""), 14, C.text, F.uiBold, 1)
	if a.line then
		words(col, "Says", "“" .. a.line .. "”", 13, C.text, F.uiMedium, 2)
	end
	words(col, "Gets", string.format("You get %s. That is after the house's fee, with your deposit back.", Money.say(a.gets or a.a)), 12, C.sub, F.uiMedium, 3)
	local row = new("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 2, ZIndex = z, Parent = box }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	Kit.button({ name = "AskSell", text = if a.yes then "SELLING..." else "SELL", style = "primary", textSize = 17, size = UDim2.new(0.6, -4, 1, 0), order = 1, enabled = o.canSell ~= false and not a.yes, zIndex = z + 1, parent = row, onClick = o.onYes })
	Kit.button({ name = "AskNo", text = "No thanks", plain = true, style = "ghost", textSize = 14, size = UDim2.new(0.4, -4, 1, 0), order = 2, enabled = not a.yes, zIndex = z + 1, parent = row, onClick = o.onNo })
	return box
end

-- ── WHO MIGHT WANT IT ───────────────────────────────────────────────────────
-- who: { name, job, look, age }; say: why; o: { px, order, z, size, position, word (over the name) }
function P.wants(parent: Instance, who: any, say: string?, o: any): Frame
	local z = o.z or (if parent:IsA("GuiObject") then parent.ZIndex else 1)
	local px = o.px or 34
	local row = new("Frame", { Name = "Wants", BackgroundTransparency = 1, Size = o.size or UDim2.new(1, 0, 0, px), Position = o.position, AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, ZIndex = z, Parent = parent })
	P.face(row, { who = who, seller = who.name }, px, z, 0)
	local col = column(row, "Words", 1, 1, UDim2.new(1, -(px + 8), 0, 0), UDim2.fromOffset(px + 8, 0))
	if o.word then
		words(col, "Word", o.word, 12, C.faint, F.display, 1)
	end
	words(col, "Name", if o.word then who.name .. (if who.job then string.format(' <font color="#%s">%s</font>', hex(C.faint), who.job) else "") else (who.first or who.name) .. " wants it", 13, C.text, F.uiBold, 2)
	if say then
		words(col, "Say", "“" .. say .. "”", 12, C.sub, F.uiMedium, 3)
	end
	return row
end

-- ── A THING OF YOURS THAT SELLS WELL ────────────────────────────────────────
-- v: a line of what you can sell ({ spare = why you'd never miss it, town = { keep, top, who, say } });
-- o: { order, size, narrow, name, color, item, who (the person), price (words), canSell, onGo }
function P.sells(parent: Instance, v: any, o: any): Frame
	local z = if parent:IsA("GuiObject") then parent.ZIndex else 1
	local narrow = o.narrow
	local card = new("Frame", {
		Name = "SellsWell",
		BackgroundColor3 = C.panelHi,
		BorderSizePixel = 0,
		Size = o.size or UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = o.order or 0,
		ZIndex = z,
		Parent = parent,
	}, {
		Kit.corner(10),
		Kit.stroke(C.accent, 1.2, 0.45),
		Kit.padding(8, 8, 8, 8),
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	-- (the model beside its words: the same on a phone and a PC, so the eye goes the same way)
	local px = if narrow then 84 else 88
	local top = new("Frame", { Name = "Thing", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, px), LayoutOrder = 1, ZIndex = z, Parent = card })
	ItemPreview.item(top, o.item, { size = UDim2.fromOffset(px, px), zIndex = z + 1, corner = 8, tag = false, speed = 0.5 })
	local col = column(top, "Words", 2, 1, UDim2.new(1, -(px + 10), 0, 0), UDim2.fromOffset(px + 10, 0))
	words(col, "ItemName", o.name, 14, o.color:Lerp(WHITE, 0.25), F.uiBold, 1)
	words(col, "Spare", v.spare or "You have it to spare", 12, C.sub, F.uiMedium, 2)
	words(col, "Brings", "YOU GET", 12, C.faint, F.display, 3)
	words(col, "Price", o.price, 14, GOLD, F.uiBold, 4)
	if o.who then
		-- (room for two lines of what they say, so the cards in a row stand level)
		local row = P.wants(card, o.who, v.town and v.town.say, { px = 34, order = 2, z = z })
		new("UISizeConstraint", { MinSize = Vector2.new(0, 42), Parent = row })
	end
	Kit.button({ name = "SellsWellGo", text = "LET THEM BID", style = "primary", textSize = 14, size = UDim2.new(1, 0, 0, 40), order = 3, enabled = o.canSell ~= false, zIndex = z + 1, parent = card, onClick = o.onGo })
	return card
end

-- ── ONE OF THE WAYS TO SELL IT ──────────────────────────────────────────────
-- o: { name, title, big, line, on, enabled, order, size, onPick }
function P.way(parent: Instance, o: any): TextButton
	local z = if parent:IsA("GuiObject") then parent.ZIndex else 1
	local b = new("TextButton", {
		Name = o.name,
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = (Kit.pickFace(o.on)),
		BorderSizePixel = 0,
		Size = o.size or UDim2.new(1, 0, 0, 84),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = o.order or 0,
		ZIndex = z,
		Parent = parent,
	}, {
		Kit.corner(8),
		Kit.stroke(if o.on then C.accent else C.strokeHi, if o.on then 1.6 else 1, if o.on then 0.15 else 0.7),
		Kit.padding(10, 12, 11, 12),
		new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local dim = o.enabled == false
	words(b, "Title", o.title, 14, if dim then C.faint else C.text, F.display, 1)
	words(b, "Big", o.big, 17, if dim then C.faint else GOLD, F.uiBold, 2)
	words(b, "Line", o.line, 12, if dim then C.faint else C.sub, F.uiMedium, 3)
	Motion.attach(b, { sound = "confirm" })
	Motion.setEnabled(b, not dim)
	b.Activated:Connect(function()
		if not dim then
			Motion.run(b, o.onPick)
		end
	end)
	return b
end

-- ── SOLD ────────────────────────────────────────────────────────────────────
-- h: a line of the history ({ item, money, dep?, by = { name, say, look, age, job } });
-- o: { z, item (for ItemPreview), name, color, narrow, onClose }
function P.sold(frame: Instance, h: any, o: any): Frame
	local z = o.z
	local scrim = new("TextButton", { Name = "Sold", AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.2, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = frame }, { Kit.corner(12) })
	local panel = new("Frame", {
		Name = "SoldPanel",
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.92, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.panel,
		ZIndex = z + 1,
		Parent = scrim,
	}, {
		new("UISizeConstraint", { MaxSize = Vector2.new(460, 640) }),
		Kit.corner(12),
		Kit.stroke(GOLD, 1.5, 0.25),
		Kit.padding(18, 18, 16, 18),
		new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	})
	Motion.enter(panel)
	local mid = { TextXAlignment = Enum.TextXAlignment.Center }
	words(panel, "SoldWord", "SOLD", 34, GOLD, F.display, 1, mid).ZIndex = z + 2
	local stage = new("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromOffset(if o.narrow then 110 else 140, if o.narrow then 110 else 140), LayoutOrder = 2, ZIndex = z + 2, Parent = panel })
	ItemPreview.item(stage, o.item, { size = UDim2.fromScale(1, 1), zIndex = z + 3, corner = 10, speed = 1.2 })
	words(panel, "ItemName", o.name, 14, o.color:Lerp(WHITE, 0.25), F.uiBold, 3, mid).ZIndex = z + 2
	words(panel, "Money", "+" .. Money.say(h.money or 0), 28, GOOD, F.display, 4, mid).ZIndex = z + 2
	local by = h.by
	if type(by) == "table" and by.name then
		local box = new("Frame", { Name = "By", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 68), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 5, ZIndex = z + 2, Parent = panel }, { Kit.corner(8) })
		P.face(box, { who = by, seller = by.name }, 52, z + 3, 0, UDim2.fromOffset(8, 8))
		local col = column(box, "Words", 3, 1, UDim2.new(1, -78, 0, 0), UDim2.fromOffset(70, 10))
		new("UIPadding", { PaddingBottom = UDim.new(0, 10), Parent = col })
		words(col, "Name", by.name .. " has it now", 14, C.text, F.uiBold, 1).ZIndex = z + 3
		if by.say then
			words(col, "Says", "“" .. by.say .. "”", 13, C.sub, F.uiMedium, 2).ZIndex = z + 3
		end
	end
	Kit.button({ name = "SoldOk", text = "GOOD", style = "primary", textSize = 17, size = UDim2.new(1, 0, 0, 46), order = 6, zIndex = z + 3, parent = panel, onClick = o.onClose })
	Kit.tapOut(scrim, o.onClose)
	Motion.sound("confirm")
	Motion.haptic("success")
	return scrim
end

-- ── SOMEBODY WITH A STORY (v.tale: server/AuctionHouse/Tales) ───────────────
-- the kind of story, as the glowing story cards have it: its word, its colour, its sound
function P.kindOf(v: any): any
	return SpecialCard.KINDS[v.tale and v.tale.special or "story"] or SpecialCard.KINDS.story
end
function P.kindColor(v: any): Color3
	return SpecialCard.color(P.kindOf(v))
end
-- an edge in the story's colour that breathes (a farewell's slowly, and less)
local function lit(card: Instance, def: any)
	local color = SpecialCard.color(def)
	local edge = Kit.stroke(color, 1.6, if def.quiet then 0.35 else 0.15)
	edge.Parent = card
	local loop = Motion.loop(edge, if def.quiet then 3.6 else 2.2, { Transparency = if def.quiet then 0.7 else 0.65 })
	card.Destroying:Connect(function()
		if loop then
			pcall(loop.stop)
		end
	end)
end
-- the colour from the left under the words, gone half way
local function washed(card: Instance, def: any, z: number)
	new("Frame", {
		Name = "Wash",
		BackgroundColor3 = SpecialCard.color(def),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
		Parent = card,
	}, {
		Kit.corner(10),
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if def.quiet then 0.88 else 0.8), NumberSequenceKeypoint.new(0.6, 0.97), NumberSequenceKeypoint.new(1, 1) }) }),
	})
end

-- the first card on the page: who is here, one line, LISTEN. o: { order, narrow, item (for
-- ItemPreview), onOpen }
function P.tale(parent: Instance, v: any, o: any): Frame
	local z = if parent:IsA("GuiObject") then parent.ZIndex else 1
	local def, narrow = P.kindOf(v), o.narrow
	local color = SpecialCard.color(def)
	local px = if narrow then 84 else 122
	local card = new("TextButton", {
		Name = "Tale",
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = C.panelHi,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, px + 20 + (if narrow then 56 else 0)),
		LayoutOrder = o.order or 0,
		ZIndex = z,
		Parent = parent,
	}, { Kit.corner(10) })
	lit(card, def)
	washed(card, def, z)
	card.Activated:Connect(function()
		Motion.run(card, o.onOpen)
	end)
	P.face(card, v, px, z + 1, 0, UDim2.fromOffset(10, 10))
	local side = if narrow then 0 else 330
	local col = column(card, "Words", 4, 1, UDim2.new(1, -(px + 32 + side), 0, 0), UDim2.fromOffset(px + 22, 10))
	col.ZIndex = z + 1
	words(col, "Kind", v.tale.word or def.word, 13, color:Lerp(WHITE, 0.35), F.display, 1)
	words(col, "Title", v.tale.title or "", if narrow then 17 else 22, C.text, F.title, 2)
	words(col, "Hook", "“" .. ((v.who and v.who.line) or "") .. "”", 14, C.text, F.uiMedium, 3)
	words(col, "Who", string.format('%s <font color="#%s">%s</font>', v.seller or "", hex(C.sub), (v.who and v.who.job) or ""), 12, C.text, F.uiBold, 4)
	local go = {
		name = "TaleGo", text = "LISTEN", style = "primary", textSize = 17, zIndex = z + 2, parent = card, onClick = o.onOpen,
		size = if narrow then UDim2.new(1, -20, 0, 46) else UDim2.fromOffset(186, 50),
	}
	local b = Kit.button(go)
	if narrow then
		b.Position = UDim2.fromOffset(10, px + 20)
	else
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -14, 0.5, 0)
		ItemPreview.item(card, o.item, { size = UDim2.fromOffset(px, px), position = UDim2.new(1, -(px + 210), 0, 10), zIndex = z + 1, corner = 8, tag = false, speed = 0.5 })
	end
	return card
end

-- their page. o: { order, narrow, cash (words for a price), money, onAnswer(choice), onBuy }
function P.talk(parent: Instance, v: any, o: any): Frame
	local z = if parent:IsA("GuiObject") then parent.ZIndex else 1
	local def, narrow, T = P.kindOf(v), o.narrow, v.tale
	local color = SpecialCard.color(def)
	local pale = color:Lerp(WHITE, 0.35)
	local card = new("Frame", { Name = "Talk", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, ZIndex = z, Parent = parent }, { Kit.corner(10) })
	lit(card, def)
	local inner = column(card, "Inner", 10, 1, UDim2.new(1, -28, 0, 0), UDim2.fromOffset(14, 14))
	new("UIPadding", { PaddingBottom = UDim.new(0, 14), Parent = inner })
	local px = if narrow then 84 else 132
	local top = new("Frame", { Name = "Who", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, px), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = z, Parent = inner })
	P.face(top, v, px, z + 1, 0)
	local col = column(top, "Words", 4, 1, UDim2.new(1, -(px + 14), 0, 0), UDim2.fromOffset(px + 14, 0))
	words(col, "Kind", v.tale.word or def.word, 13, pale, F.display, 1)
	words(col, "Title", T.title or "", 22, C.text, F.title, 2)
	words(col, "Who", string.format('%s <font color="#%s">%s</font>', v.seller or "", hex(C.sub), (v.who and v.who.job) or ""), 13, C.text, F.uiBold, 3)
	-- (what they tell you: beside the face on a PC, under it on a phone, so the lines stay long)
	local asked = T.choices ~= nil
	words(if narrow then inner else col, "Tells", "“" .. (T.text or "") .. "”", 14, if asked or T.back then C.text else C.sub, F.uiMedium, if narrow then 2 else 4)
	if asked then
		words(inner, "Asks", T.ask or "", 17, pale, F.uiBold, 3)
		local n = #T.choices
		local row = new("Frame", { Name = "Answers", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 0 else 62), AutomaticSize = if narrow then Enum.AutomaticSize.Y else Enum.AutomaticSize.None, LayoutOrder = 4, ZIndex = z, Parent = inner }, {
			new("UIListLayout", { FillDirection = if narrow then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, c in T.choices do
			local can = c.pay == nil or (o.money or 0) >= c.pay
			local b = new("TextButton", {
				Name = "Answer" .. i,
				AutoButtonColor = false,
				Text = "",
				BackgroundColor3 = (Kit.pickFace(false)),
				BorderSizePixel = 0,
				Size = if narrow then UDim2.new(1, 0, 0, 48) else UDim2.new(1 / n, -8 * (n - 1) / n, 1, 0),
				LayoutOrder = i,
				ZIndex = z + 1,
				Parent = row,
			}, { Kit.corner(8), Kit.stroke(color, 1.2, 0.45) })
			local line = c.text or ""
			if c.pay then
				line ..= string.format('\n<font size="13" color="#%s">%s</font>', hex(if can then GOLD else C.faint), o.cash(c.pay))
			end
			words(b, "Line", line, 14, if can then C.text else C.faint, F.uiBold, 1, {
				AutomaticSize = Enum.AutomaticSize.None,
				Position = UDim2.fromOffset(12, 0),
				Size = UDim2.new(1, -24, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
			}).ZIndex = z + 2
			Motion.attach(b, { sound = "confirm" })
			Motion.setEnabled(b, can)
			b.Activated:Connect(function()
				if can then
					Motion.run(b, function()
						o.onAnswer(c)
					end)
				end
			end)
		end
		words(inner, "Asking", string.format("The price is %s. What you say can change it.", o.cash(v.price)), 12, C.sub, F.uiMedium, 5)
		return card
	end
	if T.said then
		-- (what you said, and what they say to it)
		local bubble = new("Frame", { Name = "Said", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, ZIndex = z, Parent = inner }, {
			Kit.corner(8),
			Kit.padding(10, 14, 11, 14),
			new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		words(bubble, "Mine", string.format('<font color="#%s"><b>YOU</b></font>  %s', hex(C.faint), T.mine or ""), 13, C.sub, F.uiMedium, 1)
		words(bubble, "Theirs", T.said, 17, C.text, F.uiBold, 2)
		if o.fresh then
			Motion.bump(bubble)
		end
	end
	-- the price they made of it, and the one button
	local can = (o.money or 0) >= v.price
	local foot = new("Frame", { Name = "Foot", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 106 else 54), LayoutOrder = 6, ZIndex = z, Parent = inner })
	local cost = column(foot, "Cost", 2, 1, if narrow then UDim2.new(1, 0, 0, 0) else UDim2.new(1, -316, 0, 0), UDim2.fromOffset(0, 4))
	words(cost, "PriceWord", if v.full and v.full > v.price then "FOR YOU" else "THE PRICE", 12, C.faint, F.display, 1)
	words(cost, "Price", o.cash(v.price) .. (if v.full and v.full > v.price then string.format('  <font size="14" color="#%s">it was %s</font>', hex(C.faint), o.cash(v.full)) else ""), 22, GOLD, F.display, 2)
	local b = Kit.button({
		name = "Buy", text = if can then "BUY" else "NOT ENOUGH MONEY", style = "primary", textSize = 17, enabled = can, zIndex = z + 1, parent = foot, onClick = o.onBuy,
		size = if narrow then UDim2.new(1, 0, 0, 48) else UDim2.fromOffset(300, 50),
	})
	b.AnchorPoint = if narrow then Vector2.new(0, 1) else Vector2.new(1, 0.5)
	b.Position = if narrow then UDim2.fromScale(0, 1) else UDim2.fromScale(1, 0.5)
	return card
end

-- the last thing they say (you gave the money and took nothing; or: not today).
-- o: { z, narrow, v, say, line, onClose }
function P.said(frame: Instance, o: any): Frame
	local z, v = o.z, o.v
	local def = P.kindOf(v)
	local scrim = new("TextButton", { Name = "Confirm", AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.2, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = frame }, { Kit.corner(12) })
	local panel = new("Frame", {
		Name = "SaidPanel",
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.92, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.panel,
		ZIndex = z + 1,
		Parent = scrim,
	}, {
		new("UISizeConstraint", { MaxSize = Vector2.new(460, 640) }),
		Kit.corner(12),
		Kit.padding(18, 18, 16, 18),
		new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	})
	lit(panel, def)
	Motion.enter(panel)
	local mid = { TextXAlignment = Enum.TextXAlignment.Center }
	local px = if o.narrow then 108 else 132
	local stage = new("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromOffset(px, px), LayoutOrder = 1, ZIndex = z + 2, Parent = panel })
	P.face(stage, v, px, z + 3, 0)
	words(panel, "Who", v.seller or "", 14, C.text, F.uiBold, 2, mid).ZIndex = z + 2
	words(panel, "Says", o.say or "", 17, C.text, F.uiMedium, 3, mid).ZIndex = z + 2
	words(panel, "Line", o.line or "", 13, C.sub, F.uiMedium, 4, mid).ZIndex = z + 2
	Kit.button({ name = "SaidOk", text = "OK", style = "primary", textSize = 17, size = UDim2.new(1, 0, 0, 46), order = 5, zIndex = z + 3, parent = panel, onClick = o.onClose })
	Kit.tapOut(scrim, o.onClose)
	return scrim
end

local _ = HunterUi
return P
