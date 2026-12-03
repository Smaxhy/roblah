--[[
	THE HUNTERS' MARKET SCREEN (BitLeveling): buy weapons other players are selling, and sell
	your own. BROWSE lists every weapon on the server's market, strongest first, with its stars,
	its shine, its grade, what it does and its price. SELL lists your weapons (the one in your
	hand and your stash) with a price box (the broker's value is filled in) and your listings.
	The server does every check (server/HunterMarket). Drawn in the Hunter style
	(UI/HunterUi.modal): each weapon's grade is a rank badge, its stars and shine beside its name.
	(v0.20) An enchanted weapon's enchants are chips under it (UI/WeaponCard), and the market
	keeps a fee from every sale (shown on the SELL tab, and in what you're paid).
		MarketUI.open(gui, call, toast?)   MarketUI.close()
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local WeaponCard = require(script.Parent:WaitForChild("WeaponCard"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local MarketUI = {}
local open: Frame? = nil

local RARITY = {
	common = Color3.fromRGB(200, 200, 206),
	rare = Color3.fromRGB(110, 170, 255),
	epic = Color3.fromRGB(190, 120, 255),
	legendary = Color3.fromRGB(255, 200, 90),
	unreal = Color3.fromRGB(255, 110, 140),
}
local GOLD = RARITY.legendary

function MarketUI.close()
	if open then
		open:Destroy()
		open = nil
	end
end

function MarketUI.open(gui: ScreenGui, call: (string, any?) -> any, toast: ((string, Color3?) -> ())?)
	MarketUI.close()
	local m = HunterUi.modal(gui, { name = "Market", title = "HUNTERS' MARKET", color = GOLD, maxSize = Vector2.new(900, 700), zIndex = 25, onClose = MarketUI.close })
	local sub, body = m.sub, m.body
	open = m.frame
	-- (a narrow screen: the price and its button go under the weapon's lines, not beside them)
	local narrow = false
	pcall(function()
		narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
	end)

	local market: any = nil
	local tab = "browse"
	local render: () -> ()
	local function say(text: string?, good: boolean?)
		if text and toast then
			toast(text, if good then C.good else C.crimsonHi)
		end
	end
	local function act(action: string, payload: any)
		local res = call(action, payload)
		if res and res.market then
			market = res.market
		end
		if res then
			say(res.toast or res.error, res.ok)
		end
		render()
	end

	-- a weapon: its grade's badge, its name in its rarity's color with its stars (and SHINY), its
	-- family and power, what it does; the price or the price box and the button on the right
	local function row(order: number, v: any, right: (Frame) -> ())
		local color = RARITY[v.rarity or "common"] or C.text
		local enchanted = type(v.enchants) == "table" and #v.enchants > 0
		local extra = if enchanted then 20 else 0
		local r = HunterUi.row(body, order, if v.shiny then GOLD else color, (if narrow then 112 else 74) + extra)
		local textW = if narrow then UDim2.new(1, -54 - 10, 0, 20) else UDim2.new(1, -54 - 186, 0, 20)
		if v.shiny then
			HunterUi.glow(r, GOLD, 0.1)
		end
		local badge = HunterUi.rankBadge(v.grade or "E", 34)
		badge.Position = UDim2.fromOffset(10, 8)
		badge.Parent = r
		local stars = string.rep("★", v.stars or 1)
		new("TextLabel", {
			Name = "WeaponName",
			Position = UDim2.fromOffset(54, 7),
			Size = textW,
			BackgroundTransparency = 1,
			RichText = true,
			Text = string.format('%s%s%s', v.label or v.name, if v.equipped then '  <font color="#9aa6c0">(in hand)</font>' else "", if v.shiny then '  <font color="#ffc85a"><b>SHINY</b></font>' else ""),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = color,
			FontFace = F.uiBold,
			TextSize = 14,
			Parent = r,
		})
		new("TextLabel", {
			Name = "Facts",
			Position = UDim2.fromOffset(54, 28),
			Size = UDim2.new(textW.X.Scale, textW.X.Offset, 0, 16),
			BackgroundTransparency = 1,
			RichText = true,
			Text = string.format('<font color="#ffc85a">%s</font>  %s-grade %s · power %.1f%s', stars, v.grade or "?", string.lower(v.family or ""), v.power or 0, if v.seller then " · sold by " .. v.seller else ""),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = C.sub,
			FontFace = F.ui,
			TextSize = 12,
			Parent = r,
		})
		new("TextLabel", {
			Name = "Effect",
			Position = UDim2.fromOffset(54, 46),
			Size = UDim2.new(textW.X.Scale, textW.X.Offset, 0, 16),
			BackgroundTransparency = 1,
			Text = v.effect or "",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = C.faint,
			FontFace = F.ui,
			TextSize = 11,
			Parent = r,
		})
		if enchanted then
			WeaponCard.chips(r, v.enchants, { position = UDim2.fromOffset(54, 66), size = UDim2.new(textW.X.Scale, textW.X.Offset, 0, 18) })
		end
		local side = new("Frame", { Name = "Side", AnchorPoint = if narrow then Vector2.new(1, 1) else Vector2.new(1, 0.5), Position = if narrow then UDim2.new(1, -10, 1, -8) else UDim2.new(1, -10, 0.5, 0), Size = if narrow then UDim2.new(1, -20, 0, 34) else UDim2.fromOffset(176, 34), BackgroundTransparency = 1, Parent = r }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		right(side)
	end
	local function button(parent: Instance, text: string, color: Color3, onClick: () -> ())
		local b = new("TextButton", {
			Name = "Act",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = color,
			Text = text,
			TextColor3 = C.onAccent,
			FontFace = F.display,
			TextSize = 12,
			LayoutOrder = 2,
			Parent = parent,
		}, { Kit.round(), Kit.padding(0, 14, 0, 14) })
		b.MouseEnter:Connect(function()
			b.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.12)
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundColor3 = color
		end)
		b.Activated:Connect(onClick)
		return b
	end
	local function note(order: number, text: string)
		Kit.text({ Name = "Note", Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = order, Parent = body })
	end

	render = function()
		for _, c in body:GetChildren() do
			if not (c:IsA("UIListLayout") or c:IsA("UIPadding")) then
				c:Destroy()
			end
		end
		if not market then
			note(1, "Loading the market...")
			return
		end
		local odds = market.odds or {}
		local sw = odds.stars or { 70, 24, 6 }
		local total = sw[1] + sw[2] + sw[3]
		sub.Text = string.format(
			'Your money: <font color="#ffc85a"><b>%d million won</b></font>  ·  a drop\'s odds: ★ %d%%, ★★ %d%%, ★★★ %d%%, Shiny 1 in %d',
			market.money or 0,
			math.floor(sw[1] / total * 100 + 0.5),
			math.floor(sw[2] / total * 100 + 0.5),
			math.floor(sw[3] / total * 100 + 0.5),
			math.floor(1 / (odds.shiny or (1 / 60)) + 0.5)
		)
		if tab == "browse" then
			if #market.listings == 0 then
				note(1, "Nothing is for sale on this server right now. Weapons come out of Gates (raids, breaks, Red Gates and Double Dungeons drop better ones): sell yours on the SELL tab.")
			end
			for i, v in market.listings do
				row(i, v, function(side)
					new("TextLabel", { Name = "Price", Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = string.format("%d M won", v.price), TextColor3 = GOLD, FontFace = F.display, TextSize = 14, LayoutOrder = 1, Parent = side })
					if v.mine then
						button(side, "TAKE BACK", C.sub, function()
							act("mkCancel", { id = v.id })
						end)
					else
						button(side, "BUY", C.good, function()
							act("mkBuy", { id = v.id })
						end)
					end
				end)
			end
		else
			if not market.alive then
				note(1, "Start a life to sell its weapons.")
				return
			end
			if #market.mine == 0 then
				note(1, "You don't have any weapons. The workshops sell plain ones; Gates drop the rest.")
			else
				note(0, string.format("The price box starts at what the weapon is worth, enchants and all. The market keeps %d%% of a sale as its fee; you get the rest.", math.floor((market.fee or 0.1) * 100 + 0.5)))
			end
			for i, v in market.mine do
				row(i, v, function(side)
					local box = new("TextBox", {
						Name = "Price",
						Size = UDim2.fromOffset(74, 32),
						BackgroundColor3 = C.panelLo,
						Text = tostring(v.value or 1),
						PlaceholderText = "price",
						PlaceholderColor3 = C.faint,
						TextColor3 = C.text,
						FontFace = F.uiBold,
						TextSize = 13,
						ClearTextOnFocus = false,
						LayoutOrder = 1,
						Parent = side,
					}, { Kit.corner(8), Kit.stroke(GOLD, 1, 0.6) })
					button(side, "SELL", GOLD, function()
						local price = tonumber((string.gsub(box.Text, "[^%d]", "")))
						if not price then
							say("Type a price in million won.", false)
							return
						end
						act("mkSell", { gear = v.gear, price = price })
					end)
				end)
			end
			local mineListed = 0
			for _, v in market.listings do
				if v.mine then
					mineListed += 1
				end
			end
			if mineListed > 0 then
				note(500, string.format("You have %d weapon%s on the market (BROWSE to take one back).", mineListed, if mineListed == 1 then "" else "s"))
			end
		end
	end

	m.tab("browse", "BROWSE", function()
		tab = "browse"
		render()
	end)
	m.tab("sell", "SELL", function()
		tab = "sell"
		render()
	end)
	m.tab("refresh", "REFRESH", function()
		m.setTab(tab)
		act("mkOpen", nil)
	end)
	m.setTab("browse")
	render()
	task.spawn(act, "mkOpen", nil)
end

return MarketUI
