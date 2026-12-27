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
	`v` is a listing as server/AuctionHouse sends it (rowOf): v.who is somebody of the city.
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local AvatarView = require(script.Parent:WaitForChild("AvatarView"))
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
			job = string.format('<font color="#%s"><b>CITY</b></font> %s', hex(CITY), job)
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
		words(body, "Result", if cheaper then string.format('<font color="#%s">%s</font>  →  <font color="#%s"><b>%s</b></font>', hex(C.faint), Money.say(v.price), hex(GOLD), Money.say(price)) else string.format("Still <b>%s</b>.", Money.say(price)), 17, if cheaper then GOLD else C.text, F.uiBold, 1, { TextXAlignment = Enum.TextXAlignment.Center }).ZIndex = z + 3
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

local _ = HunterUi
return P
