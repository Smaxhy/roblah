--[[
	THE GATE-RIGHTS AUCTION BOARD (BitLeveling): the Association auctions the licences of the
	big and odd Gates. The rules are Games/BitLeveling/Guilds.luau's; server/HunterLive/
	GateAccess answers (gdView, gdBid, gdWait).

		AuctionBoard.open(gui, call, { tab? = "city" | "live", apply, toast })
		AuctionBoard.close()

	YOUR CITY: this life's lots (its own Gates, on the life's auction clock: days). LIVE: the
	live city's lots, the same for everyone on the server, on a real clock (seconds), also opened
	from the board at the Association HQ.
	Each lot: the Gate's badge (an odd reading drawn as a Double Dungeon's), where it is, what's
	inside, the likely yield and the risk; the top bid and who holds it (yours lit); the time
	left; the NPC guilds bidding (keen when it's their specialty, out when it's past what they'd
	pay, and their rival); the last bids; and BID buttons. A bid is held in full as a deposit
	and comes back if you're outbid. WAIT A DAY moves the life's auction clock.
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local GuildUi = require(script.Parent:WaitForChild("GuildUi"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local AuctionBoard = {}
local open: Frame? = nil
local GOLD = Color3.fromRGB(255, 206, 110)
local RISK_COLORS = { Color3.fromRGB(122, 214, 150), Color3.fromRGB(200, 214, 120), Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 130, 90), Color3.fromRGB(255, 90, 100) }
local MOODS = { keen = Color3.fromRGB(255, 150, 90), steady = Color3.fromRGB(150, 190, 255), out = Color3.fromRGB(120, 124, 134) }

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
	local m = HunterUi.modal(gui, { name = "AuctionBoard", title = "GATE-RIGHTS AUCTION", color = GOLD, zIndex = 20, onClose = AuctionBoard.close })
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
		sub.Text = string.format("On hand: <b>%s</b> million won · a bid is held in full as a deposit, and comes back if you're outbid%s", num(view.money), if view.rank then "" else " · only licensed Hunters bid")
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

	local function lotCard(lot: any, order: number)
		local mineColor = if lot.mine then GOLD else nil
		local closed = lot.state ~= "open"
		local _, words = GuildUi.entry(body, order, mineColor or (if lot.odd then Color3.fromRGB(176, 150, 255) else nil), 44, function(slot)
			HunterUi.gateBadge(lot.rank or 1, if lot.odd then "double" else nil, 44).Parent = slot
		end)
		local letters = { "E", "D", "C", "B", "A", "S" }
		Kit.text({ Text = string.format("%s-RANK GATE · %s, %s", letters[math.clamp(lot.rank or 1, 1, 6)], tostring(lot.place), tostring(lot.city)), FontFace = F.display, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, Parent = words })
		local tags = GuildUi.buttonRow(words, 2)
		GuildUi.pill(tags, tostring(lot.theme), C.sub, 1)
		GuildUi.pill(tags, "Risk: " .. tostring(lot.riskName), RISK_COLORS[math.clamp(lot.risk or 1, 1, 5)], 2)
		if lot.odd then
			GuildUi.pill(tags, "Unusual reading", Color3.fromRGB(176, 150, 255), 3)
		end
		Kit.text({ Text = string.format("Likely yield %s to %s million won in crystals and drops · reserve %s", num(lot.yield and lot.yield[1]), num(lot.yield and lot.yield[2]), num(lot.reserve)), FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3, Parent = words })
		-- the top bid
		local top
		if closed then
			top = if lot.won then string.format("YOU WON IT · %s million won", num(lot.paid or lot.price)) elseif lot.winner then string.format("SOLD to %s · %s million won", tostring(lot.winner), num(lot.price)) else "UNSOLD · it went to the roster"
		elseif lot.holder then
			top = if lot.mine then string.format("YOU HOLD THE TOP BID · %s million won", num(lot.price)) else string.format("TOP BID %s million won · %s", num(lot.price), tostring(lot.holder))
		else
			top = string.format("NO BIDS YET · opens at %s million won", num(lot.reserve))
		end
		Kit.text({ Name = "Top", Text = top, FontFace = F.display, TextSize = 15, TextColor3 = if lot.mine or lot.won then GOLD else C.text, LayoutOrder = 4, Parent = words })
		local left
		if closed then
			left = "CLOSED"
		elseif lot.live then
			local s = lot.secondsLeft or 0
			left = string.format("%d:%02d LEFT", math.floor(s / 60), s % 60)
		else
			left = string.format("%d DAY%s LEFT", lot.left or 0, if (lot.left or 0) == 1 then "" else "S")
		end
		Kit.text({ Name = "Left", Text = left, FontFace = F.display, TextSize = 11, TextColor3 = if closed then C.faint else GuildUi.AMBER, LayoutOrder = 5, Parent = words })
		-- the guilds bidding
		if #(lot.bidders or {}) > 0 then
			local rivals = GuildUi.buttonRow(words, 6)
			for i, b in lot.bidders do
				local text = tostring(b.name) .. " · " .. string.upper(b.mood or "")
				if b.holds then
					text ..= " · TOP"
				end
				if b.rival then
					text ..= " · vs " .. tostring(b.rival)
				end
				GuildUi.pill(rivals, text, MOODS[b.mood or "steady"] or C.sub, i)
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
			Kit.text({ Text = "Last bids: " .. table.concat(list, " · "), FontFace = F.ui, TextSize = 11, TextColor3 = C.faint, LayoutOrder = 7, Parent = words })
		end
		if (lot.held or 0) > 0 then
			Kit.text({ Text = string.format("Your deposit held: %s million won", num(lot.held)), FontFace = F.uiMedium, TextSize = 12, TextColor3 = GOLD, LayoutOrder = 8, Parent = words })
		end
		if not closed then
			local buttons = GuildUi.buttonRow(words, 9)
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
