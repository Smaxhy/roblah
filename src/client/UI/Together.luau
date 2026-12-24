--[[
	PLAY TOGETHER (BitLeveling, client): one screen for everything between players, in plain
	words. Opened from the menu ("Trade & party finder"), in the owner's guild panel look.

	  YOUR RIVAL   (alone) who they are, your record; when they challenge you: FIGHT / NOT NOW
	  TRADE        someone asked you: ACCEPT / NO. A trade open: what each side puts in (your
	               weapons to tick, your money), each side's confirm, CONFIRM (it holds only for
	               what you see: any change clears both), CANCEL. Otherwise: who to ask.
	  PARTY FINDER what you want to do (a Gate, a guild war, the world boss, walking): post it;
	               who else is looking (ASK TO JOIN); who asked to join you (YES / NO); your
	               friends in this server (GO TO THEM).

	Server: server/Together (tradeState, tradeAsk, tradeAnswer, tradeSet, tradeConfirm,
	tradeCancel, partyPost, partyUnpost, partyList, partyAsk, partyAnswer, spotState,
	spotAnswer) and meetFriend.

		Together.open(parent, call, toast)
		Together.onPush(parent, call, payload, toast)   a trade or an ask came in: refresh it
]]

-- (icons are drawn from frames, never typed: a font may draw a typed tick as an empty box)
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local Together = {}

-- a drawn tick at the left edge of a row
local function tick(b: GuiObject, color: Color3?)
	pcall(function()
		local icon = Emblem.make("misc.check", 18, color)
		icon.Name = "Tick"
		icon.AnchorPoint = Vector2.new(1, 0.5)
		icon.Position = UDim2.new(1, -8, 0.5, 0)
		-- (above the row whichever way the screen orders its layers)
		for _, d in icon:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex += b.ZIndex + 1
			end
		end
		icon.ZIndex += b.ZIndex + 1
		icon.Parent = b
	end)
end

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local C = Theme.colors
-- (what a row is: "main" the thing to press, "warm" someone waiting on you, "bad" a way out)
local mint, warm, bad = "main", "warm", "bad"

local function make(class: string, props: any, par: Instance?): any
	local v = Instance.new(class)
	for k, x in props do
		v[k] = x
	end
	v.Parent = par
	return v
end

local current: any = nil

function Together.open(parent: Instance, call: any, toast: any)
	local old = parent:FindFirstChild("Together")
	if old then
		old:Destroy()
		current = nil
		return
	end
	local w = Kit.window({ parent = parent, name = "Together", title = "Players here", size = Vector2.new(480, 620), zIndex = 85, onClose = function()
		current = nil
	end })
	local panel, list = w.frame, w.body
	local order = 0
	local function row(txt: string, fn: any?, tone: string?, h: number?): any
		order += 1
		if fn then
			return (Kit.button({ text = txt, plain = true, textSize = 14, style = if tone == "main" then "primary" elseif tone == "bad" then "danger" else "secondary", size = UDim2.new(1, 0, 0, 44), order = order, zIndex = list.ZIndex + 1, parent = list, onClick = fn }))
		end
		if txt == "" then
			return make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, h or 40), BackgroundTransparency = 1, ZIndex = list.ZIndex + 1 }, list)
		end
		return Kit.note(list, txt, order, if tone == "warm" or tone == "main" then C.text else nil)
	end
	local function head(txt: string)
		order += 1
		Kit.section(list, txt, order)
	end
	local function close()
		w.close()
	end

	local busy = false
	local paint
	local picked: { [string]: boolean } = {}
	local money = 0
	local function act(name: string, payload: any?)
		if busy then
			return nil
		end
		busy = true
		local d = call(name, payload or {})
		busy = false
		if not panel.Parent then
			return nil
		end
		if not d or d.ok == false then
			toast(d and d.error or "Try again.")
		elseif d.toast then
			toast(d.toast)
		end
		paint()
		return d
	end

	paint = function()
		local spot, tr, party = call("spotState", {}), call("tradeState", {}), call("partyList", {})
		if not panel.Parent then
			return
		end
		w.clear()
		if not spot and not tr and not party then
			w.guard.fail()
			return
		end
		spot, tr, party = spot or {}, tr or {}, party or {}
		order = 0

		-- YOUR RIVAL
		if spot.rival then
			head("YOUR RIVAL")
			row(string.format("%s, %s. You won %d, they won %d.", spot.rival.name, spot.rival.class, spot.rival.losses or 0, spot.rival.wins or 0), nil, nil, 34)
			if spot.asked then
				row(spot.rival.name .. " wants a fight, here in the street.", nil, warm)
				row("Fight", function()
					act("spotAnswer", { accept = true })
					close()
				end, warm)
				row("Not now", function()
					act("spotAnswer", { accept = false })
				end)
			end
		end

		-- TRADE
		head("TRADE")
		for _, a in tr.asks or {} do
			row(a.name .. " wants to trade with you.", nil, warm, 34)
			row("Trade with " .. a.name, function()
				picked, money = {}, 0
				act("tradeAnswer", { userId = a.userId, accept = true })
			end, mint)
			row("No thanks", function()
				act("tradeAnswer", { userId = a.userId, accept = false })
			end)
		end
		local t = tr.trade
		if t then
			local function sideText(s: any): string
				local bits = {}
				if (s.money or 0) > 0 then
					table.insert(bits, tostring(s.money) .. " million won")
				end
				for _, it in s.items or {} do
					table.insert(bits, it.name)
				end
				return (if #bits > 0 then table.concat(bits, ", ") else "nothing yet") .. (if s.confirmed then ". Confirmed" else "")
			end
			local mineRow = row("You give: " .. sideText(t.me), nil, nil, 52)
			local theirRow = row(t.them.name .. " gives: " .. sideText(t.them), nil, nil, 52)
			if t.me.confirmed then
				tick(mineRow, C.good)
			end
			if t.them.confirmed then
				tick(theirRow, C.good)
			end
			-- what you put in
			local box = row("", nil, nil, 40)
			local input = make("TextBox", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.panelLo, TextColor3 = C.text, PlaceholderColor3 = C.faint, PlaceholderText = string.format("Money to give (you have %d)", tr.money or 0), Text = if money > 0 then tostring(money) else "", FontFace = Theme.fonts.ui, TextSize = 14, ZIndex = 88, ClearTextOnFocus = false }, box)
			make("UICorner", { CornerRadius = UDim.new(0, 8) }, input)
			input.FocusLost:Connect(function()
				money = math.max(0, math.floor(tonumber(input.Text) or 0))
			end)
			for _, w in tr.mine or {} do
				local on = picked[w.gear] == true
				local pick = row(w.name, function()
					picked[w.gear] = not on
					paint()
				end)
				if on then
					tick(pick, C.good)
				end
			end
			row("Put this in", function()
				local items = {}
				for id, on in picked do
					if on then
						table.insert(items, { kind = "weapon", gear = id })
					end
				end
				act("tradeSet", { money = money, items = items })
			end, mint)
			row("Confirm this trade (any change clears it)", function()
				act("tradeConfirm", { version = t.version })
			end, mint)
			row("Cancel trade", function()
				act("tradeCancel", {})
			end, bad)
		else
			for _, p in tr.people or {} do
				row("Ask " .. p.name .. " to trade", function()
					act("tradeAsk", { userId = p.userId })
				end)
			end
			if #(tr.people or {}) == 0 then
				order += 1
				Kit.empty(list, "Players you could trade with go here.", order, "invite")
			end
		end

		-- PARTY FINDER
		head("PARTY FINDER")
		for _, a in tr.partyAsks or {} do
			row(a.name .. " wants to join your party.", nil, warm, 34)
			row("Yes, invite " .. a.name, function()
				act("partyAnswer", { userId = a.userId, accept = true })
			end, mint)
			row("Not now", function()
				act("partyAnswer", { userId = a.userId, accept = false })
			end)
		end
		local goals = party.goals or {}
		if party.mine then
			row("You're on the board: " .. tostring(goals[party.mine] or party.mine), nil, mint, 30)
			row("Take me off the board", function()
				act("partyUnpost", {})
			end)
		else
			for _, g in { "gate", "war", "boss", "walk" } do
				if goals[g] then
					row("Looking for a party for " .. goals[g], function()
						act("partyPost", { goal = g })
					end)
				end
			end
		end
		for _, p in party.posts or {} do
			row(string.format("Ask to join %s for %s (party of %d)", p.name, tostring(p.goalText), p.crew or 1), function()
				act("partyAsk", { userId = p.userId })
			end, mint)
		end
		for _, f in party.friends or {} do
			row("Go to your friend " .. f.name, function()
				local d = act("meetFriend", { uid = f.userId })
				if d and d.ok ~= false then
					close()
				end
			end)
		end
		row("Gates you go into together: everyone gets their own drops, and the clear is shared.", nil, nil, 44)
	end
	current = { panel = panel, paint = paint }
	paint()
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
