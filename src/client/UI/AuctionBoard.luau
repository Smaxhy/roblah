--[[
	THE GATE-RIGHTS AUCTION BOARD (BitLeveling): the Association auctions the licences of the
	big and odd Gates. The rules are Games/BitLeveling/Guilds.luau's; server/HunterLive/
	GateAccess answers (gdView, gdBid, gdWait).

		AuctionBoard.open(gui, call, { tab? = "city" | "live", apply, toast })
		AuctionBoard.close()

	YOUR CITY: this life's lots (its own Gates, on the life's auction clock: days). LIVE: the
	live city's lots, the same for everyone on the server, on a real clock (seconds), also opened
	from the board at the Association HQ.
	Each lot is a card: a little 3D DIORAMA of the Gate (its portal in the reading's rank colour,
	the ground of what's inside: ice, ash, swamp, bone...), its badge (an odd reading drawn as a
	Double Dungeon's), where it is and what's inside, the RISK as five pips, the BID BAR (the
	reserve, the top bid, and the likely yield laid along it: what the licence costs against
	what the Gate should pay), the COUNTDOWN, the guilds bidding as their CRESTS (keen when it's
	their specialty, out when it's past what they'd pay, the one on top crowned, a rival marked),
	the last bids, and BID buttons. A bid is held in full as a deposit and comes back if you're
	outbid. WAIT A DAY moves the life's auction clock. Nothing is left to chance: the guilds bid
	what a Gate is worth to them, and the highest bid wins.
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local GuildUi = require(script.Parent:WaitForChild("GuildUi"))
local Format = require(script.Parent:WaitForChild("Format"))
-- money in words (Engine/Money): "12 million won", "1.25 billion won"
local function cash(n: number?): string
	return Format.money(n or 0)
end
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local AuctionBoard = {}
local open: Frame? = nil
local GOLD = Color3.fromRGB(255, 206, 110)
local RISK_COLORS = { Color3.fromRGB(122, 214, 150), Color3.fromRGB(200, 214, 120), Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 130, 90), Color3.fromRGB(255, 90, 100) }
local MOODS = { keen = Color3.fromRGB(255, 150, 90), steady = Color3.fromRGB(150, 190, 255), out = Color3.fromRGB(120, 124, 134) }
local LETTERS = { "E", "D", "C", "B", "A", "S" }
-- the ground of a Gate's diorama, by what's inside (its theme's words)
local GROUNDS = {
	{ { "ice", "snow", "frost" }, Color3.fromRGB(190, 214, 232), Color3.fromRGB(150, 220, 255) },
	{ { "fire", "ash", "desert", "volcan" }, Color3.fromRGB(86, 40, 30), Color3.fromRGB(255, 120, 60) },
	{ { "water", "swamp", "sea" }, Color3.fromRGB(34, 70, 72), Color3.fromRGB(90, 220, 200) },
	{ { "insect", "crawler", "hive" }, Color3.fromRGB(70, 74, 40), Color3.fromRGB(190, 220, 90) },
	{ { "undead", "grave", "bone" }, Color3.fromRGB(64, 58, 76), Color3.fromRGB(170, 150, 255) },
	{ { "demon", "dark" }, Color3.fromRGB(60, 24, 34), Color3.fromRGB(255, 80, 110) },
	{ { "wing", "wyvern", "drake" }, Color3.fromRGB(96, 92, 84), Color3.fromRGB(255, 200, 120) },
	{ { "strange" }, Color3.fromRGB(40, 36, 64), Color3.fromRGB(176, 150, 255) },
}
local function groundOf(theme: string?): (Color3, Color3)
	local t = string.lower(theme or "")
	for _, g in GROUNDS do
		for _, w in g[1] do
			if string.find(t, w, 1, true) then
				return g[2], g[3]
			end
		end
	end
	return Color3.fromRGB(70, 74, 84), Color3.fromRGB(120, 190, 255)
end

-- a Gate as a little 3D scene: the ground, the portal (the reading's rank colour), rocks and
-- crystals. A ViewportFrame draws no lights or particles: the portal is neon, the light tinted.
local function diorama(parent: Instance, lot: any, size: UDim2): ViewportFrame
	local rankC = Theme.rankColors[math.clamp(lot.rank or 1, 1, 6)]
	if lot.odd then
		rankC = Color3.fromRGB(176, 150, 255)
	end
	local ground, glow = groundOf(lot.theme)
	local vp = new("ViewportFrame", {
		Name = "Diorama",
		Size = size,
		BackgroundColor3 = ground:Lerp(Color3.new(0, 0, 0), 0.55),
		Ambient = Color3.fromRGB(120, 124, 140):Lerp(glow, 0.25),
		LightColor = Color3.fromRGB(255, 250, 240):Lerp(rankC, 0.3),
		LightDirection = Vector3.new(-0.3, -1, -0.4),
		Parent = parent,
	}, {
		Kit.corner(8),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 170)) }),
	})
	local model = new("Model", { Name = "Gate" })
	local function part(shape: Enum.PartType, sizeV: Vector3, cf: CFrame, color: Color3, neon: boolean?)
		local pt = Instance.new("Part")
		pt.Shape = shape
		pt.Anchored = true
		pt.Size = sizeV
		pt.CFrame = cf
		pt.Color = color
		pt.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		pt.Parent = model
		return pt
	end
	-- the ground
	part(Enum.PartType.Block, Vector3.new(16, 1, 9), CFrame.new(0, -3.6, -1), ground)
	-- the portal: a dark rim, the gate's colour, a lighter heart
	local face = CFrame.new(0, 0.2, -1) * CFrame.Angles(0, math.rad(90), 0)
	part(Enum.PartType.Cylinder, Vector3.new(0.5, 7.4, 7.4), face * CFrame.new(-0.15, 0, 0), rankC:Lerp(Color3.new(0, 0, 0), 0.6))
	part(Enum.PartType.Cylinder, Vector3.new(0.6, 6.4, 6.4), face, rankC, true)
	part(Enum.PartType.Cylinder, Vector3.new(0.7, 3.6, 3.6), face * CFrame.new(0.05, 0, 0), rankC:Lerp(Color3.new(1, 1, 1), 0.55), true)
	if lot.odd then
		-- a Double Dungeon's reading: a second ring inside the first
		part(Enum.PartType.Cylinder, Vector3.new(0.8, 1.6, 1.6), face * CFrame.new(0.1, 0, 0), Color3.fromRGB(30, 20, 50), true)
	end
	-- rocks and crystals about its foot (the same for the same lot)
	local seed = 0
	for i = 1, #tostring(lot.id or "") do
		seed = (seed * 31 + string.byte(tostring(lot.id), i)) % 9973
	end
	local function rnd(): number
		seed = (seed * 48271) % 2147483647
		return (seed % 1000) / 1000
	end
	for i = 1, 6 do
		local x = -6.5 + i * 1.9 + rnd() * 0.6
		if math.abs(x) > 1.6 then
			local sz = 0.8 + rnd() * 1.2
			part(Enum.PartType.Block, Vector3.new(sz, sz * 0.8, sz), CFrame.new(x, -3 + sz * 0.3, -0.2 + rnd() * 1.8) * CFrame.Angles(rnd(), rnd() * 2, rnd()), ground:Lerp(Color3.new(1, 1, 1), 0.12))
		end
	end
	for i = 1, 3 do
		local x = -4.6 + i * 2.6 + rnd()
		if math.abs(x) > 1.2 then
			part(Enum.PartType.Block, Vector3.new(0.35, 1.6 + rnd() * 1.2, 0.35), CFrame.new(x, -2.4, 1 + rnd()) * CFrame.Angles(0, rnd() * 3, (rnd() - 0.5) * 0.6), glow, true)
		end
	end
	model.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.CFrame = CFrame.lookAt(Vector3.new(3.2, 1.6, 12.5), Vector3.new(0, -0.4, -1))
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

local function num(n: number?): string
	local s = tostring(math.floor(n or 0))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return out
end
AuctionBoard.num = num

function AuctionBoard.close()
	if open then
		open:Destroy()
		open = nil
	end
end

function AuctionBoard.isOpen(): boolean
	return open ~= nil
end

function AuctionBoard.open(gui: Instance, call: (string, any?) -> any, opts: any?)
	AuctionBoard.close()
	opts = opts or {}
	local m = HunterUi.modal(gui, { name = "AuctionBoard", title = "Gate licence auction", color = GOLD, zIndex = 20, onClose = AuctionBoard.close })
	local frame, sub, body = m.frame, m.sub, m.body
	open = frame
	sub.Text = "Loading the board..."
	local view: any = opts.view
	local tab = opts.tab or "city"
	local current: () -> () = function() end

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
			sub.Text = "Start a life to bid."
			return
		end
		sub.Text = string.format("On hand: <b>%s</b> · a bid is held in full as a deposit, and comes back if you're outbid%s", cash(view.money), if view.rank then "" else " · only licensed Hunters bid")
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
		if res.toast and opts.toast then
			opts.toast(res.toast)
		end
	end

	-- a guild's crest card (from the directory in the view)
	local function guildOf(id: string?): any?
		for _, g in (view and view.directory) or {} do
			if g.id == id then
				return g
			end
		end
		return nil
	end

	local function lotCard(lot: any, order: number)
		local narrow = false
		pcall(function()
			narrow = (gui :: any).AbsoluteSize.X > 1 and (gui :: any).AbsoluteSize.X < 700
		end)
		local closed = lot.state ~= "open"
		local rankI = math.clamp(lot.rank or 1, 1, 6)
		local rankC = Theme.rankColors[rankI]
		local edge = if lot.mine or lot.won then GOLD elseif lot.odd then Color3.fromRGB(176, 150, 255) else rankC
		local cardF = new("Frame", { Name = "Lot", BackgroundColor3 = C.panelHi, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = body }, {
			Kit.corner(12),
			Kit.stroke(edge, if lot.mine then 2 else 1, if lot.mine then 0.05 else 0.45),
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(176, 182, 202)) }),
			Kit.padding(10, 10, 10, 10),
		})
		-- the diorama, its badge on its corner
		local dw = if narrow then 0 else 220
		local dioramaH = if narrow then 150 else 168
		local stage = new("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = if narrow then UDim2.new(1, 0, 0, dioramaH) else UDim2.fromOffset(dw, dioramaH), Parent = cardF })
		diorama(stage, lot, UDim2.fromScale(1, 1))
		local badge = HunterUi.gateBadge(lot.rank or 1, if lot.odd then "double" else nil, 40)
		badge.Position = UDim2.fromOffset(6, 6)
		badge.Parent = stage
		Kit.raise(badge, 3)
		if lot.odd then
			new("TextLabel", { Name = "Odd", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 8), Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromRGB(176, 150, 255), Text = "UNUSUAL READING", TextColor3 = C.panelLo, FontFace = F.display, TextSize = 11, ZIndex = 3, Parent = stage }, { Kit.corner(4), Kit.padding(0, 6, 0, 6) })
		end
		-- the countdown, along the diorama's foot
		local leftText
		local frac = 1
		if closed then
			leftText = "CLOSED"
			frac = 0
		elseif lot.live then
			local secs = lot.secondsLeft or 0
			leftText = string.format("%d:%02d LEFT", math.floor(secs / 60), secs % 60)
			frac = math.clamp(secs / 300, 0, 1)
		else
			leftText = string.format("%d DAY%s LEFT", lot.left or 0, if (lot.left or 0) == 1 then "" else "S")
			frac = math.clamp((lot.left or 0) / 5, 0, 1)
		end
		local clock = new("Frame", { Name = "Countdown", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -6), Size = UDim2.new(1, -12, 0, 26), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, ZIndex = 3, Parent = stage }, { Kit.corner(6) })
		new("Frame", { Name = "Fill", BackgroundColor3 = if closed then C.faint else GuildUi.AMBER, BackgroundTransparency = 0.55, BorderSizePixel = 0, Size = UDim2.fromScale(frac, 1), ZIndex = 3, Parent = clock }, { Kit.corner(6) })
		new("TextLabel", { Name = "Left", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = leftText, FontFace = F.display, TextSize = 13, TextColor3 = if closed then C.faint else Color3.new(1, 1, 1), ZIndex = 4, Parent = clock })

		-- the words beside it (under it, on a phone)
		local words = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = if narrow then UDim2.fromOffset(0, dioramaH + 10) else UDim2.fromOffset(dw + 14, 0), Size = if narrow then UDim2.new(1, 0, 0, 0) else UDim2.new(1, -(dw + 14), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = cardF }, { Kit.list(5) })
		Kit.text({ Name = "Title", Text = string.format("%s-RANK GATE · %s, %s", LETTERS[rankI], tostring(lot.place), tostring(lot.city)), FontFace = F.display, TextSize = 15, TextColor3 = rankC:Lerp(Color3.new(1, 1, 1), 0.45), LayoutOrder = 1, Parent = words })
		-- what's inside, and the risk as five pips
		-- (what's inside and the risk share a line where they fit; a phone puts the risk under it)
		local facts = new("Frame", { Name = "Facts", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = words })
		local factsLayout = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = facts })
		pcall(function()
			(factsLayout :: any).Wraps = true
		end)
		GuildUi.pill(facts, tostring(lot.theme), C.sub, 1)
		local riskC = RISK_COLORS[math.clamp(lot.risk or 1, 1, 5)]
		local pips = new("Frame", { Name = "Risk", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = facts }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
		})
		new("TextLabel", { Name = "RiskWord", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = "RISK", FontFace = F.display, TextSize = 11, TextColor3 = C.faint, LayoutOrder = 0, Parent = pips }, { Kit.padding(0, 3, 0, 0) })
		for i = 1, 5 do
			local on = i <= (lot.risk or 1)
			new("Frame", { Name = "Pip", BackgroundColor3 = if on then riskC else C.panelLo, Size = UDim2.fromOffset(12, 12), LayoutOrder = i, Parent = pips }, { Kit.corner(3), Kit.stroke(riskC, 1, if on then 0.2 else 0.7) })
		end
		new("TextLabel", { Name = "RiskName", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = string.upper(tostring(lot.riskName or "")), FontFace = F.display, TextSize = 11, TextColor3 = riskC, LayoutOrder = 6, Parent = pips }, { Kit.padding(0, 0, 0, 3) })

		-- the bid bar: the reserve, the top bid, the likely yield along one line
		local y1 = (lot.yield and lot.yield[1]) or 0
		local y2 = (lot.yield and lot.yield[2]) or 0
		local price = lot.price or 0
		local reserve = lot.reserve or 0
		local top = math.max(y2, price, reserve, 1) * 1.1
		local barWrap = new("Frame", { Name = "BidBar", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 47), LayoutOrder = 3, Parent = words })
		local track = new("Frame", { Name = "Track", BackgroundColor3 = C.panelLo, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 12), Parent = barWrap }, { Kit.corner(6) })
		-- (the yield's stretch, green: a bid under it should pay)
		new("Frame", { Name = "Yield", BackgroundColor3 = GuildUi.GREEN, BackgroundTransparency = 0.7, BorderSizePixel = 0, Position = UDim2.fromScale(y1 / top, 0), Size = UDim2.fromScale(math.max(0.01, (y2 - y1) / top), 1), ZIndex = 2, Parent = track }, { Kit.corner(6) })
		local filled = math.clamp(math.max(price, if lot.holder then price else 0) / top, 0, 1)
		new("Frame", { Name = "Fill", BackgroundColor3 = if lot.mine then GOLD else MOODS.steady, BorderSizePixel = 0, Size = UDim2.fromScale(filled, 1), ZIndex = 3, Parent = track }, { Kit.corner(6) })
		new("Frame", { Name = "Reserve", AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Position = UDim2.new(reserve / top, 0, 0, -3), Size = UDim2.fromOffset(2, 18), ZIndex = 4, Parent = track })
		new("TextLabel", { Name = "YieldWord", BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0), Size = UDim2.new(1, 0, 0, 14), Text = string.format(if narrow then "YIELD %s–%s M" else "LIKELY YIELD %s–%s M", num(y1), num(y2)), TextXAlignment = Enum.TextXAlignment.Right, FontFace = F.display, TextSize = 11, TextColor3 = GuildUi.GREEN, Parent = barWrap })
		new("TextLabel", { Name = "ReserveWord", BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0), Size = UDim2.new(1, 0, 0, 14), Text = string.format("RESERVE %s", num(reserve)), TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.display, TextSize = 11, TextColor3 = C.faint, Parent = barWrap })
		-- the top bid
		local topText
		if closed then
			topText = if lot.won then string.format("YOU WON IT · %s", cash(lot.paid or lot.price)) elseif lot.winner then string.format("SOLD to %s · %s", tostring(lot.winner), cash(lot.price)) else "UNSOLD · it went to the roster"
		elseif lot.holder then
			topText = if lot.mine then string.format("YOU HOLD THE TOP BID · %s", cash(lot.price)) else string.format("TOP BID %s · %s", cash(lot.price), tostring(lot.holder))
		else
			topText = string.format("NO BIDS YET · opens at %s", cash(lot.reserve))
		end
		new("TextLabel", { Name = "Top", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 15), Text = topText, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.display, TextSize = 13, TextColor3 = if lot.mine or lot.won then GOLD else C.text, Parent = barWrap })

		-- the guilds bidding, as their crests
		if #(lot.bidders or {}) > 0 then
			local row = new("Frame", { Name = "Bidders", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, Parent = words })
			local l = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
			pcall(function()
				(l :: any).Wraps = true
			end)
			for i, b in lot.bidders do
				local moodC = MOODS[b.mood or "steady"] or C.sub
				-- (a phone: two across the card's width, so a guild's name and mood aren't cut short)
				local chipF = new("Frame", { Name = "Bidder", BackgroundColor3 = C.panelLo, Size = if narrow then UDim2.new(0.5, -3, 0, 40) else UDim2.fromOffset(160, 40), LayoutOrder = i, Parent = row }, {
					Kit.corner(8),
					Kit.stroke(if b.holds then GOLD else moodC, if b.holds then 1.5 else 1, if b.holds then 0.05 else 0.5),
				})
				local g = guildOf(b.id)
				if g then
					local cr = GuildUi.crest(g, 30)
					cr.Position = UDim2.fromOffset(5, 5)
					cr.Parent = chipF
				end
				new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 4), Size = UDim2.new(1, -44, 0, 16), Text = tostring(b.name), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.uiBold, TextSize = 12, TextColor3 = if b.mood == "out" then C.faint else C.text, Parent = chipF })
				local mood = string.upper(b.mood or "")
				if b.holds then
					mood = "ON TOP"
				elseif b.rival then
					mood ..= " · RIVAL"
				end
				new("TextLabel", { Name = "Mood", BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 20), Size = UDim2.new(1, -44, 0, 15), Text = mood, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = F.display, TextSize = 11, TextColor3 = if b.holds then GOLD else moodC, Parent = chipF })
			end
		end
		if #(lot.bids or {}) > 0 then
			local list = {}
			for i, b in lot.bids do
				if i > 4 then
					break
				end
				table.insert(list, string.format("%s %s", tostring(b.name), num(b.amount)))
			end
			Kit.text({ Name = "LastBids", Text = "Last bids: " .. table.concat(list, " · "), FontFace = F.ui, TextSize = 11, TextColor3 = C.faint, LayoutOrder = 5, Parent = words })
		end
		if (lot.held or 0) > 0 then
			Kit.text({ Name = "Held", Text = string.format("Your deposit held: %s", cash(lot.held)), FontFace = F.uiMedium, TextSize = 12, TextColor3 = GOLD, LayoutOrder = 6, Parent = words })
		end
		if not closed then
			local buttons = GuildUi.buttonRow(words, 7)
			local function bid(amount: number)
				task.spawn(function()
					local res = call("gdBid", { lot = lot.id, amount = amount })
					if res then
						apply(res)
						current()
					end
				end)
			end
			local minBid = lot.minBid or lot.reserve or 1
			local canBid = view and view.rank ~= nil and not lot.mine
			GuildUi.button(buttons, "Bid " .. num(minBid), "primary", 1, function()
				bid(minBid)
			end, canBid and (view.money or 0) + (lot.held or 0) >= minBid)
			local jump = math.max(minBid + 1, math.floor(minBid * 1.15))
			GuildUi.button(buttons, "Bid " .. num(jump), "secondary", 2, function()
				bid(jump)
			end, canBid and (view.money or 0) + (lot.held or 0) >= jump)
		end
		-- (the card is as tall as its taller side)
		new("Frame", { Name = "Spacer", BackgroundTransparency = 1, Size = UDim2.fromOffset(1, dioramaH), Parent = cardF })
	end

	local function showCity()
		clear()
		if not view then
			return
		end
		local lots = view.lots or {}
		if #lots == 0 then
			note("No licences are up for auction near you this year. The Association auctions the big Gates (A and S), the odd readings and the strange ones; an alert tells you when.")
			return
		end
		for i, lot in lots do
			lotCard(lot, i)
		end
		local anyOpen = false
		for _, lot in lots do
			if lot.state == "open" then
				anyOpen = true
			end
		end
		if anyOpen then
			local row = GuildUi.buttonRow(body, 100)
			GuildUi.button(row, "Wait a day", "secondary", 1, function()
				task.spawn(function()
					local res = call("gdWait")
					if res then
						apply(res)
						current()
					end
				end)
			end)
			Kit.text({ Text = "The guilds bid as the days pass. A lot closes when its days run out (or when the year ends).", FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 2, Parent = row })
		end
	end
	local function showLive()
		clear()
		local live = view and view.live
		if not live or not live.running then
			note("The live city isn't running. Its auction is held at the Association HQ while you walk the city.")
			return
		end
		if #live.lots == 0 then
			note("Nothing under the hammer in the live city right now. When a big Gate opens and the Association auctions it, the board at the HQ lights up, and everyone on the server can bid.")
			return
		end
		for i, lot in live.lots do
			lotCard(lot, i)
		end
	end
	m.tab("city", "YOUR CITY", function()
		tab = "city"
		current = showCity
		current()
	end)
	m.tab("live", "LIVE", function()
		tab = "live"
		current = showLive
		current()
	end)
	current = if tab == "live" then showLive else showCity
	m.setTab(tab)
	task.spawn(function()
		local res = if view then { guilds = view } else call("gdView")
		if not open then
			return
		end
		view = res and res.guilds
		header()
		current()
	end)
	-- the live board ticks
	task.spawn(function()
		local mine = frame
		while open == mine do
			task.wait(3)
			if open ~= mine or tab ~= "live" then
				continue
			end
			local res = call("gdView")
			if open == mine and res and res.guilds then
				view = res.guilds
				header()
				current()
			end
		end
	end)
end

return AuctionBoard
