--[[
	ENTER THE GATE: the Gate's card, before you go in (BitLeveling; client/HunterLive opens it when
	the server asks: server/HunterLive/GateAccess's raidChoice).

		EnterGate.open(gui, d, call, say, lends?)      d = { gate, bring, crew, alone }
		EnterGate.build(list, gate, bring, onBring)    its lines alone
		EnterGate.with(names)                          who goes in with you: one line on the open card
		                                               (they pressed JOIN: server/HunterLive/WithFriends)

	GO IN and WAIT FOR A FRIEND stay at the foot; the rest scrolls on a small screen.

	gate  = { rank, danger, place, under = { stat, have, usual }?, holder = { name, short, color, logo, mine }?, fee?, keep?,
	          stake = { line, near?, skip?, leave? }? }
	bring = { max, guild, now = { key }, list = { { key, name, rank, class, role } } } or nil

	The Gate and its danger; WHO LIVES HERE: how many people, who of yours is near it, and whether
	somebody else would go. LEAVE IT leaves it to them, and what comes of it is in your life
	(server/HunterLive/CityOrder.leave); closing the card is no answer. Then the guild that holds it, by its crest, its fee and what you keep; and
	BRING: who of your own guild comes along. Nobody until you press a name; the server keeps the
	choice for the next Gate (Games/BitLeveling/GuildPeople.setBring).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local HunterUi = require(script.Parent.HunterUi)

local EnterGate = {}

local function new(cls: string, props: any, kids: any?): any
	local i = Instance.new(cls)
	for k, v in props do
		if k ~= "Parent" then
			(i :: any)[k] = v
		end
	end
	for _, c in kids or {} do
		c.Parent = i
	end
	i.Parent = props.Parent
	return i
end

local CLASS = { fighter = "Fighter", tanker = "Tanker", mage = "Mage", healer = "Healer", ranger = "Ranger", assassin = "Assassin" }

local function plate(parent: Instance, order: number, z: number): any
	local C = Theme.colors
	return new("Frame", { Name = "Plate", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = z, Parent = parent }, { Kit.corner(8), Kit.padding(10, 12, 10, 12) })
end

function EnterGate.build(list: any, gate: any, bring: any, onBring: (({ string }) -> ())?): any
	local C, F = Theme.colors, Theme.fonts
	local z = list.ZIndex + 1
	local letter = Theme.rankLetters[gate.rank] or "E"
	-- the Gate
	local top = new("Frame", { Name = "GateHead", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 1, ZIndex = z, Parent = list })
	new("TextLabel", { Name = "Rank", BackgroundColor3 = Theme.rankColor(gate.rank), BorderSizePixel = 0, Size = UDim2.fromOffset(44, 44), Text = letter, FontFace = F.title, TextSize = 28, TextColor3 = C.shade, ZIndex = z, Parent = top }, { Kit.corner(8) })
	Kit.text({ Name = "Place", Text = tostring(gate.place or "The Gate"), FontFace = F.uiBold, TextSize = 17, TextColor3 = C.text, Position = UDim2.fromOffset(56, 2), Size = UDim2.new(1, -56, 0, 20), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = top })
	Kit.text({ Name = "Danger", Text = string.format("%s-rank Gate · %s danger", letter, tostring(gate.danger or "Moderate")), FontFace = F.ui, TextSize = 14, TextColor3 = C.sub, Position = UDim2.fromOffset(56, 23), Size = UDim2.new(1, -56, 0, 18), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = top })
	-- (well under what this rank asks: said here, before the door)
	local u = gate.under
	if u then
		Kit.text({ Name = "Under", Text = string.format("Too strong for you yet: %s %d, most here have %d.", u.stat, u.have, u.usual), FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.red, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = z, Parent = list })
	end
	-- who lives there, who of yours is near it, and what's likely if you don't go
	local s = gate.stake
	if s and s.line then
		local p = plate(list, 2, z)
		p.Name = "Stake"
		Kit.list(4).Parent = p
		Kit.text({ Name = "Head", Text = "WHO LIVES HERE", FontFace = F.display, TextSize = 12, TextColor3 = C.accentHi, LayoutOrder = 1, ZIndex = z + 1, Parent = p })
		Kit.text({ Name = "People", Text = tostring(s.line), FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, LayoutOrder = 2, ZIndex = z + 1, Parent = p })
		if s.near then
			Kit.text({ Name = "Near", Text = tostring(s.near), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.gold or C.text, LayoutOrder = 3, ZIndex = z + 1, Parent = p })
		end
		if s.skip then
			Kit.text({ Name = "Skip", Text = "If you don't go: " .. string.lower(string.sub(tostring(s.skip), 1, 1)) .. string.sub(tostring(s.skip), 2), FontFace = F.ui, TextSize = 14, TextColor3 = C.sub, LayoutOrder = 4, ZIndex = z + 1, Parent = p })
		end
	end
	-- who holds it, and what that costs
	local h = gate.holder
	if h then
		local p = plate(list, 2, z)
		p.Name = "Holder"
		local crest = new("Frame", { Name = "Crest", BackgroundTransparency = 1, Size = UDim2.fromOffset(46, 46), ZIndex = z + 1, Parent = p })
		pcall(function()
			local Logo = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
			Logo.draw(crest, h.logo, { size = 46, z = z + 1 })
		end)
		local words = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -58, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = z + 1, Parent = p }, { Kit.list(3) })
		local name = string.gsub(tostring(h.name or h.short), "^the ", "The ")
		Kit.text({ Name = "Name", Text = if h.mine then "Your guild holds it" else name .. " holds it", FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, LayoutOrder = 1, ZIndex = z + 1, Parent = words })
		if gate.fee then
			Kit.text({ Name = "Fee", Text = "Fee: " .. gate.fee .. ", only if you clear it", FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, LayoutOrder = 2, ZIndex = z + 1, Parent = words })
			Kit.text({ Name = "Keep", Text = "You keep about " .. tostring(gate.keep) .. " and all you find", FontFace = F.ui, TextSize = 14, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = z + 1, Parent = words })
		elseif h.mine then
			Kit.text({ Name = "Fee", Text = "No fee for you.", FontFace = F.ui, TextSize = 14, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = z + 1, Parent = words })
		end
	end
	-- who comes along
	local api = { keys = {} :: { string } }
	if bring and #bring.list > 0 then
		Kit.section(list, "BRING", 3, if bring.max > 1 then "One or two of your guild" else "One of your guild")
		local on: { [string]: boolean } = {}
		for _, key in bring.now or {} do
			on[key] = true
			table.insert(api.keys, key)
		end
		local rows: { any } = {}
		local function paint()
			for _, r in rows do
				local lit = if r.key then on[r.key] == true else #api.keys == 0
				r.line.Transparency = if lit then 0 else 0.75
				r.line.Color = if lit then C.accentHi else C.strokeHi
				r.dot.BackgroundTransparency = if lit then 0 else 1
				r.b:SetAttribute("On", lit)
			end
		end
		local function press(key: string?)
			if not key then
				on, api.keys = {}, {}
			elseif on[key] then
				on[key] = nil
				table.remove(api.keys, table.find(api.keys, key) or 1)
			else
				-- (full: the one asked first makes room)
				while #api.keys >= bring.max do
					on[table.remove(api.keys, 1) :: string] = nil
				end
				on[key] = true
				table.insert(api.keys, key)
			end
			paint()
			if onBring then
				onBring(table.clone(api.keys))
			end
		end
		-- (each one's own face; a class mark for somebody the guilds' own list doesn't know)
		local function face(b: Instance, m: any)
			local box = new("Frame", { Name = "Face", BackgroundColor3 = C.panelLo, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 38, 0.5, 0), Size = UDim2.fromOffset(38, 38), ZIndex = z + 1, Parent = b }, { Kit.corner(8) })
			local drawn = false
			pcall(function()
				local P = (require(script.Parent:WaitForChild("GuildPage")) :: any).People()
				local who = P and P.byKey(m.key)
				local desc = if who then P.look(P.byId[who.guild], who) else m.look
				if desc then
					desc.name = m.name
					drawn = (require(script.Parent:WaitForChild("NpcProfile")) :: any).kit.portrait(box, desc, { size = UDim2.fromScale(1, 1), zIndex = z + 2, cornerRadius = 8 }) ~= nil
				end
			end)
			if not drawn then
				local mark = HunterUi.classIcon(m.class, 24, Theme.rankColor(m.rank or 1))
				mark.AnchorPoint = Vector2.new(0.5, 0.5)
				mark.Position = UDim2.fromScale(0.5, 0.5)
				mark.Parent = box
			end
		end
		local function option(key: string?, name: string, sub: string?, i: number, m: any?)
			local b = Kit.button({ text = "", plain = true, style = "secondary", size = UDim2.new(1, 0, 0, if m then 48 else 44), order = 4 + i, zIndex = z, parent = list, onClick = function()
				press(key)
			end })
			b.Name = "Bring_" .. tostring(key or "nobody")
			local line = Instance.new("UIStroke")
			line.Thickness = 1.5
			line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			line.Parent = b
			local ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(16, 16), ZIndex = z + 1, Parent = b }, { Kit.round(), Kit.stroke(C.sub, 1.5) })
			local dot = new("Frame", { Name = "Dot", BackgroundColor3 = C.accentHi, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8), ZIndex = z + 1, Parent = ring }, { Kit.round() })
			local left = if m then 86 else 40
			if m then
				face(b, m)
			end
			Kit.text({ Name = "Who", Text = name, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, left, 0.5, 0), Size = UDim2.new(0.62, -left, 0, 18), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = b })
			if sub then
				Kit.text({ Name = "What", Text = sub, FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0.38, -12, 0, 18), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = b })
			end
			table.insert(rows, { key = key, b = b, line = line, dot = dot })
		end
		option(nil, "Nobody", nil, 0)
		for i, m in bring.list do
			option(m.key, m.name, string.format("%s · %s", CLASS[m.class] or "Hunter", Theme.rankLetters[m.rank] or "E"), math.min(i, 6), m)
		end
		paint()
		api.press = press
	end
	return api
end

local shown: Instance? = nil -- (the open card's list)
function EnterGate.with(names: { string })
	local list = shown
	if not list or not list.Parent then
		return
	end
	local old = list:FindFirstChild("WithYou")
	if old then
		old:Destroy()
	end
	local n = #names
	if n == 0 then
		return
	end
	local who = if n == 1 then names[1] elseif n == 2 then names[1] .. " and " .. names[2] else string.format("%s and %d others", names[1], n - 1)
	local line = Kit.note(list, who .. (if n == 1 then " goes in with you." else " go in with you."), -1, Theme.colors.good)
	line.Name = "WithYou"
end

-- the window: closes itself after 35 seconds, when the server stops waiting for the answer
function EnterGate.open(gui: any, d: any, call: (string, any) -> any, say: (string, boolean?) -> (), lends: string?): any
	local old = gui:FindFirstChild("RaidOptions")
	if old then
		old:Destroy()
	end
	local C = Theme.colors
	local stake = d.gate and d.gate.stake
	local w = Kit.window({ parent = gui, name = "RaidOptions", title = "Enter the Gate", size = Vector2.new(480, (if d.bring then 560 elseif d.alone then 380 else 480) + (if stake then 90 else 0)), zIndex = 90 })
	local list = w.body
	shown = list
	local bring: { string }? = nil
	local function choose(mode: string, target: any)
		w.close()
		local r = call("raidChoice", { mode = mode, target = target, bring = bring })
		if not r or not r.ok then
			say((r and r.error) or "The Gate didn't open. Try again.", true)
		elseif r.waiting then
			say("Waiting for a teammate, 35 seconds")
		end
	end
	if d.gate then
		EnterGate.build(list, d.gate, d.bring, function(keys)
			bring = keys
		end)
	end
	if lends then
		-- (home, work, what somebody left you: before the names, so it's seen)
		local p = plate(list, 2, list.ZIndex + 1)
		p.Name = "FromHome"
		Kit.list(4).Parent = p
		Kit.text({ Name = "Head", Text = "WHAT YOUR LIFE GIVES YOU IN THERE", FontFace = Theme.fonts.display, TextSize = 12, TextColor3 = C.good, LayoutOrder = 1, ZIndex = p.ZIndex + 1, Parent = p })
		-- (one thing a line, with its own dot: four of them run together read as one long sentence on a phone)
		for i, one in string.split(lends, "\n") do
			local r = Instance.new("Frame")
			r.Name, r.BackgroundTransparency, r.Size, r.AutomaticSize, r.LayoutOrder, r.ZIndex, r.Parent = "Line", 1, UDim2.fromScale(1, 0), Enum.AutomaticSize.Y, 1 + i, p.ZIndex + 1, p
			Kit.text({ Name = "Dot", Text = "·", FontFace = Theme.fonts.uiBold, TextSize = 14, TextColor3 = C.good, Size = UDim2.fromOffset(10, 16), AutomaticSize = Enum.AutomaticSize.None, ZIndex = p.ZIndex + 1, Parent = r })
			Kit.text({ Name = "Text", Text = one, FontFace = Theme.fonts.ui, TextSize = 14, TextColor3 = C.text, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -12, 0, 0), ZIndex = p.ZIndex + 1, Parent = r })
		end
	end
	local foot = w.foot(72)
	-- (left to others: beside GO IN, and quieter)
	local leave = stake ~= nil and stake.leave == true
	local solo = Kit.button({ text = "GO IN", style = "primary", size = if leave then UDim2.new(0.62, -4, 0, 48) else UDim2.new(1, 0, 0, 48), order = 2, zIndex = foot.ZIndex + 1, parent = foot, onClick = function()
		choose("solo")
	end })
	solo.Name = "GoIn"
	if leave then
		local b = Kit.button({ text = "LEAVE IT", style = "secondary", size = UDim2.new(0.38, -4, 0, 48), order = 1, zIndex = foot.ZIndex + 1, parent = foot, onClick = function()
			w.close()
			local r = call("gateLeave", {})
			if r and r.ok then
				say(r.line or "You left it to others.")
			else
				say((r and r.error) or "Try again in a moment.", true)
			end
		end })
		b.Name = "LeaveIt"
	end
	if not d.alone then
		-- (somebody else is here: a friend, a guildmate)
		Kit.section(list, "OR WITH SOMEBODY HERE", 20)
		Kit.note(list, "You all play on the hardest difficulty any of you has.", 21)
		Kit.note(list, "Each friend: boss Health +50%, the rest +40%, your hits +10%.", 21)
		local function row(text: string, order: number, fn: () -> ())
			Kit.button({ text = text, plain = true, textSize = 14, style = "secondary", size = UDim2.new(1, 0, 0, 44), order = order, zIndex = list.ZIndex + 1, parent = list, onClick = fn })
		end
		row("Wait for a guildmate", 22, function()
			choose("guild")
		end)
		task.spawn(function()
			local Players = game:GetService("Players")
			local me = Players.LocalPlayer
			local n = 0
			for _, p in Players:GetPlayers() do
				if p ~= me then
					local ok, yes = pcall(function()
						return me:IsFriendsWithAsync(p.UserId)
					end)
					if not w.frame.Parent then
						return
					end
					if (ok and yes) or table.find(d.crew or {}, p.UserId) then
						n += 1
						row("Ask " .. p.DisplayName, 22 + n, function()
							choose("friend", p.UserId)
						end)
					end
				end
			end
			if n == 0 and w.frame.Parent then
				Kit.note(list, "No friends or crew in this server right now.", 23, C.faint)
			end
		end)
	end
	task.delay(35, function()
		if w.frame.Parent then
			w.close()
		end
	end)
	return w
end

return EnterGate
