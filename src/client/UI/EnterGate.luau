--[[
	ENTER THE GATE: what the card says before you go in (BitLeveling; client/HunterLive's window).

		EnterGate.build(list, gate, bring, onBring)

	gate  = { rank, danger, place, holder = { name, short, color, logo, mine }?, fee?, keep? }
	bring = { max, guild, now = { key }, list = { { key, name, rank, class, role } } } or nil

	The Gate and its danger; the guild that holds it, by its crest, its fee and what you keep; and
	BRING: who of your own guild comes along. Nobody until you press a name; the server keeps the
	choice for the next Gate (Games/BitLeveling/GuildPeople.setBring).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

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
	new("TextLabel", { Name = "Rank", BackgroundColor3 = Theme.rankColor(gate.rank), BorderSizePixel = 0, Size = UDim2.fromOffset(44, 44), Text = letter, FontFace = F.title, TextSize = 26, TextColor3 = C.shade, ZIndex = z, Parent = top }, { Kit.corner(8) })
	Kit.text({ Name = "Place", Text = tostring(gate.place or "The Gate"), FontFace = F.uiBold, TextSize = 16, TextColor3 = C.text, Position = UDim2.fromOffset(56, 2), Size = UDim2.new(1, -56, 0, 20), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = top })
	Kit.text({ Name = "Danger", Text = string.format("%s-rank Gate · %s danger", letter, tostring(gate.danger or "Moderate")), FontFace = F.ui, TextSize = 14, TextColor3 = C.sub, Position = UDim2.fromOffset(56, 23), Size = UDim2.new(1, -56, 0, 18), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = top })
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
		Kit.text({ Name = "Name", Text = if h.mine then "Your guild holds it" else name .. " holds it", FontFace = F.uiBold, TextSize = 15, TextColor3 = C.text, LayoutOrder = 1, ZIndex = z + 1, Parent = words })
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
		local function option(key: string?, name: string, sub: string?, i: number)
			local b = Kit.button({ text = "", plain = true, style = "secondary", size = UDim2.new(1, 0, 0, 44), order = 4 + i, zIndex = z, parent = list, onClick = function()
				press(key)
			end })
			b.Name = "Bring_" .. tostring(key or "nobody")
			local line = Instance.new("UIStroke")
			line.Thickness = 1.5
			line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			line.Parent = b
			local ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(16, 16), ZIndex = z + 1, Parent = b }, { Kit.round(), Kit.stroke(C.sub, 1.5) })
			local dot = new("Frame", { Name = "Dot", BackgroundColor3 = C.accentHi, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8), ZIndex = z + 1, Parent = ring }, { Kit.round() })
			Kit.text({ Name = "Who", Text = name, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 40, 0.5, 0), Size = UDim2.new(0.55, -40, 0, 18), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = b })
			if sub then
				Kit.text({ Name = "What", Text = sub, FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0.45, -12, 0, 18), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = b })
			end
			table.insert(rows, { key = key, b = b, line = line, dot = dot })
		end
		option(nil, "Nobody", nil, 0)
		for i, m in bring.list do
			option(m.key, m.name, string.format("%s · %s", CLASS[m.class] or "Hunter", Theme.rankLetters[m.rank] or "E"), math.min(i, 6))
		end
		paint()
		api.press = press
	end
	return api
end

return EnterGate
