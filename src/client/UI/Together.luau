--[[
	PLAY TOGETHER (BitLeveling, client): one screen for everything between players, in plain
	words. Opened from the menu ("Trade & party finder"), in the owner's guild panel look.

	  first        whoever waits for your answer: a rival's fight, a trade, a place in your party
	  a trade      open: both sides next to each other, what you put in (weapons to tap, money),
	               CONFIRM (it holds only for what you see: any change clears both), CANCEL
	  your party   what you want to do (a Gate, a guild war, the world boss, walking), and who
	               else is looking (ASK TO JOIN)
	  players here everyone on this server, one row each: go to a friend, trade with anyone

	Server: server/Together (tradeState, tradeAsk, tradeAnswer, tradeSet, tradeConfirm,
	tradeCancel, partyPost, partyUnpost, partyList, partyAsk, partyAnswer, spotState,
	spotAnswer) and meetFriend.

		Together.open(parent, call, toast)
		Together.onPush(parent, call, payload, toast)   a trade or an ask came in: refresh it
]]

local Together = {}

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local C = Theme.colors
local F = Theme.fonts
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview"))

local current: any = nil

function Together.open(parent: Instance, call: any, toast: any)
	local old = parent:FindFirstChild("Together")
	if old then
		old:Destroy()
		current = nil
		return
	end
	local w = Kit.window({ parent = parent, name = "Together", title = "Players here", size = Vector2.new(520, 640), zIndex = 85, onClose = function()
		current = nil
	end })
	local panel, list = w.frame, w.body
	local z = list.ZIndex + 1
	local order = 0
	local function at(): number
		order += 1
		return order
	end
	local function row(o: any)
		o.parent, o.order, o.height = list, at(), 60
		return Kit.row(o)
	end
	local function button(host: Instance, name: string, text: string, style: string, fn: () -> (), size: UDim2?, pos: UDim2?)
		Kit.button({ name = name, text = text, plain = true, textSize = 14, style = style, size = size or UDim2.new(1, 0, 0, 48), position = pos, order = at(), zIndex = z + 1, parent = host, onClick = fn })
	end
	local function close()
		w.close()
	end

	local busy = false
	local paint, asking
	local picked: { [string]: boolean } = {}
	local money = 0
	local function act(name: string, payload: any?)
		if busy then
			return nil
		end
		busy = true
		local d, why = Kit.good(call(name, payload or {}))
		busy = false
		if not panel.Parent then
			return nil
		end
		if not d then
			toast(why or "That didn't go through. Try again.")
		elseif d.toast then
			toast(d.toast)
		end
		asking.go()
		return d
	end

	-- a weapon's picture on a tile
	local function thing(host: Instance, id: any, px: number, o: any?)
		local stars = tonumber(string.match(tostring(id or ""), "_(%d)")) or 1
		local tile, picture = Kit.itemTile({ parent = host, name = o and o.name or "Tile", size = px, order = o and o.order or 0, zIndex = z + 1, color = ItemPreview.rarity(stars).color, selected = o and o.on, onClick = o and o.press })
		if id then
			ItemPreview.lazy(picture, id, { size = UDim2.fromScale(1, 1), frame = false, tag = false, spin = false, zIndex = z + 2 })
		end
		return tile
	end

	-- (what the page shows now: a weapon picked for a trade draws it again without asking)
	paint = function(d: any)
		local spot, tr, party = d.spot, d.tr, d.party
		local at0 = list.CanvasPosition
		w.clear()
		order = 0
		task.defer(function()
			if panel.Parent and asking.data == d then
				list.CanvasPosition = at0 -- (the page stays where it was)
			end
		end)

		-- WHOEVER WAITS FOR YOU
		local rival = spot.rival
		if rival and spot.asked then
			Kit.question({ parent = list, name = "RivalAsks", order = at(), who = rival, title = rival.name .. " wants a fight", sub = "Your rival, here in the street", yes = { "Fight", function()
				act("spotAnswer", { accept = true })
				close()
			end }, no = { "Not now", function()
				act("spotAnswer", { accept = false })
			end } })
		end
		for _, a in tr.asks or {} do
			Kit.question({ parent = list, name = "TradeAsk", order = at(), who = { id = a.userId, name = a.name }, title = a.name .. " wants to trade with you", sub = "Nothing changes hands until you both confirm", yes = { "Trade", function()
				picked, money = {}, 0
				act("tradeAnswer", { userId = a.userId, accept = true })
			end }, no = { "No thanks", function()
				act("tradeAnswer", { userId = a.userId, accept = false })
			end } })
		end
		for _, a in tr.partyAsks or {} do
			Kit.question({ parent = list, name = "PartyAsk", order = at(), who = { id = a.userId, name = a.name }, title = a.name .. " wants to join your party", sub = "Everyone gets their own drops", yes = { "Yes, come along", function()
				act("partyAnswer", { userId = a.userId, accept = true })
			end }, no = { "Not now", function()
				act("partyAnswer", { userId = a.userId, accept = false })
			end } })
		end

		-- A TRADE THAT IS OPEN: both sides, what you put in, the confirm
		local t = tr.trade
		if t then
			Kit.section(list, "Trade with " .. t.them.name, at(), if t.me.confirmed then "Waiting for them" elseif t.them.confirmed then "They confirmed" else nil)
			local both = Kit.new("Frame", { Name = "Trade", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = at(), ZIndex = z, Parent = list })
			for i, side in { t.me, t.them } do
				local card = Kit.new("Frame", { Name = if i == 1 then "Mine" else "Theirs", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Position = UDim2.new((i - 1) * 0.5, (i - 1) * 4, 0, 0), Size = UDim2.new(0.5, -4, 0, 132), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = z, Parent = both }, { Kit.corner(10), Kit.stroke(if side.confirmed then C.good else C.strokeHi, if side.confirmed then 1.6 else 1, if side.confirmed then 0.2 else 0.85), Kit.padding(12, 12, 12, 12), Kit.list(8) })
				Kit.text({ Name = "Who", Text = if i == 1 then "You give" else "You get", FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = z + 1, Parent = card })
				if (side.money or 0) > 0 then
					Kit.text({ Name = "Money", Text = tostring(side.money) .. " million won", FontFace = F.display, TextSize = 14, TextColor3 = C.money, LayoutOrder = 2, ZIndex = z + 1, Parent = card })
				end
				for n, it in side.items or {} do
					local line = Kit.new("Frame", { Name = "Thing", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 2 + n, ZIndex = z, Parent = card })
					thing(line, it.item and it.item.g, 44, nil)
					Kit.new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(52, 0), Size = UDim2.new(1, -52, 1, 0), Text = it.name, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 1, Parent = line })
				end
				if (side.money or 0) <= 0 and #(side.items or {}) == 0 then
					Kit.text({ Name = "Money", Text = if i == 1 then "Pick a weapon or type an amount." else "They are still choosing.", FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = z + 1, Parent = card })
				end
				if side.confirmed then
					Kit.text({ Name = "Confirmed", Text = "Confirmed", FontFace = F.uiBold, TextSize = 13, TextColor3 = C.good, LayoutOrder = 90, ZIndex = z + 1, Parent = card })
				end
			end
			-- what you put in
			Kit.section(list, "What you put in", at())
			if #(tr.mine or {}) > 0 then
				local shelf = Kit.new("Frame", { Name = "Shelf", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = at(), ZIndex = z, Parent = list }, {
					Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(60, 60), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
				})
				for i, weapon in tr.mine do
					local on = picked[weapon.gear] == true
					thing(shelf, weapon.gear, 60, { on = on, order = i, name = "Pick_" .. i, press = function()
						picked[weapon.gear] = not on
						paint(asking.data)
					end })
				end
			end
			local input = Kit.new("TextBox", { Name = "Money", Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.panelLo, BorderSizePixel = 0, TextColor3 = C.text, PlaceholderColor3 = C.faint, PlaceholderText = string.format("Money to give (you have %d million)", tr.money or 0), Text = if money > 0 then tostring(money) else "", FontFace = F.ui, TextSize = 14, ClearTextOnFocus = false, LayoutOrder = at(), ZIndex = z + 1, Parent = list }, { Kit.corner(8), Kit.stroke(C.strokeHi, 1, 0.8) })
			input.FocusLost:Connect(function()
				money = math.max(0, math.floor(tonumber(input.Text) or 0))
			end)
			button(list, "PutIn", "Put this in", "secondary", function()
				local items = {}
				for id, on in picked do
					if on then
						table.insert(items, { kind = "weapon", gear = id })
					end
				end
				act("tradeSet", { money = money, items = items })
			end)
			button(list, "Confirm", "Confirm this trade", "primary", function()
				act("tradeConfirm", { version = t.version })
			end, UDim2.new(1, 0, 0, 56))
			Kit.note(list, "Any change clears both confirms.", at()).TextXAlignment = Enum.TextXAlignment.Center
			button(list, "CancelTrade", "Cancel the trade", "ghost", function()
				act("tradeCancel", {})
			end)
			return
		end

		-- YOUR PARTY: what you are looking for, and who else is
		local goals = party.goals or {}
		if next(goals) ~= nil then
			Kit.section(list, "Look for a party for", at(), if party.mine then "You're on the board" else nil)
			local picks = Kit.new("Frame", { Name = "Goals", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 96), LayoutOrder = at(), ZIndex = z, Parent = list }, {
				Kit.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 44), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			for i, g in { { "gate", "A Gate" }, { "war", "A guild war" }, { "boss", "The world boss" }, { "walk", "A walk" } } do
				if goals[g[1]] then
					local on = party.mine == g[1]
					Kit.button({ name = "Goal_" .. g[1], text = g[2], plain = true, textSize = 14, style = if on then "primary" else "secondary", order = i, zIndex = z + 1, parent = picks, onClick = function()
						act(if on then "partyUnpost" else "partyPost", if on then {} else { goal = g[1] })
					end })
				end
			end
			if party.mine then
				Kit.note(list, "Everyone here can see it and ask to join you. Press it again to take it off.", at())
			end
			for _, p in party.posts or {} do
				row({ name = "Post_" .. p.userId, icon = Kit.who({ id = p.userId, name = p.name, size = 40 }), title = p.name .. " wants a party", sub = string.format("For %s. %s.", tostring(p.goalText), if (p.crew or 1) > 1 then "They are " .. p.crew .. " now" else "On their own now"), value = "Ask to join", valueWidth = 90, valueColor = C.accentHi, onClick = function()
					act("partyAsk", { userId = p.userId })
				end })
			end
		end

		-- EVERYONE HERE
		Kit.section(list, "Players here", at(), if #(tr.people or {}) > 0 then tostring(#tr.people) else nil)
		if rival and not spot.asked then
			row({ name = "Rival", icon = Kit.who({ id = rival.userId, name = rival.name, size = 40, ring = C.crimson }), title = rival.name .. ", your rival", sub = string.format("%s. You won %d, they won %d.", string.upper(string.sub(tostring(rival.class), 1, 1)) .. string.sub(tostring(rival.class), 2), rival.losses or 0, rival.wins or 0) })
		end
		-- (your friends first: how far, and GO THERE, CALL HERE or JOIN. client/FriendMarks)
		local friend = {}
		local Marks = require(script.Parent.Parent:WaitForChild("FriendMarks")) :: any
		local mates = Marks.list()
		for _, f in mates do
			friend[f.id] = true
		end
		for _, f in party.friends or {} do
			if not friend[f.userId] then
				friend[f.userId] = true
				table.insert(mates, { id = f.userId, name = f.name, here = true })
			end
		end
		for _, f in mates do
			Marks.row(list, at(), f, close)
		end
		for _, p in tr.people or {} do
			row({ name = "Trade_" .. p.userId, icon = Kit.who({ id = p.userId, name = p.name, size = 40 }), title = p.name, sub = if friend[p.userId] then "Swap weapons or money" else "Here on this server", value = "Trade", valueColor = C.accentHi, onClick = function()
				act("tradeAsk", { userId = p.userId })
			end })
		end
		if #(tr.people or {}) == 0 then
			Kit.empty(list, "The players on this server go here: trade, or fill your party.", at(), "invite")
		end
	end
	-- (one question for the whole page: three, one after the other, took three times as long on a slow server.
	-- A "no" is told, with TRY AGAIN: it used to read as "nobody is here")
	asking = Kit.ask({
		parent = list, shape = "rows", count = 6, go = false,
		closed = function()
			return not panel.Parent
		end,
		ask = function()
			local spot, why = Kit.good(call("spotState", { all = true }))
			if not spot then
				return nil, why
			end
			local out = { spot = spot, tr = spot.tr, party = spot.party }
			for key, name in { tr = "tradeState", party = "partyList" } do
				if not out[key] then
					local res, no = Kit.good(call(name, {}))
					if not res then
						return nil, no
					end
					out[key] = res
				end
			end
			return out
		end,
		show = paint,
	})
	current = { panel = panel, paint = asking.go }
	asking.go()
end

function Together.onPush(_parent: Instance, _call: any, payload: any, _toast: any)
	if current and current.panel.Parent and (payload.trade ~= nil or payload.tradeOffer or payload.partyAsk or payload.spotlight) then
		task.defer(function()
			if current and current.panel.Parent then
				current.paint()
			end
		end)
	end
end

return Together
