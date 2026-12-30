--[[
	THE TWO WAYS ON, as cards on the results (BitLeveling, client). The same two that stand as doors in the cleared
	Gate (server/HunterLive/DungeonWays): each its own sign, its name, how dangerous it is and what lies in the chest at
	its end. A press on one is a press on its door.

		local cards = WayCards.new(foot, view.ways, { shape, z, pick = function(k) end })
			ways    server/HunterLive/NextGate.view: { { id, name, line, rank, word, risk, pay, color, fee }, x2 }
			shape   WayCards.shape(wide, w, h) -> { kind = "wide" | "flat" | "tall", card, high, foot }
			        wide  a computer: side by side, with a line about each
			        flat  a phone on its side: side by side, low, the other two buttons beside them where there is room
			        tall  an upright phone: one under the other
		WayCards.shows(view)         whether this Hunter gets them (NextGate.view)
		cards.frame
		cards:say(words, color?)     the line over them: who comes along, or why it didn't go
		cards:going(k?)              card k was pressed and is on its way (nil: neither)
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local C, F, T = Theme.colors, Theme.fonts, Theme.tint
local new = Kit.new

local WayCards = {}
WayCards.__index = WayCards
local WHITE = Color3.new(1, 1, 1)
local SAY = 20 -- (the line over them)

-- what a danger is worth in color: the same words as a Gate's card has
local RISK = { T.green, T.blue, T.gold, T.orange, T.red }

local Shapes: any = nil
local function shapes(): any
	if Shapes == nil then
		local ok, m = pcall(function()
			return require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.WayShapes) :: any
		end)
		Shapes = if ok then m else false
	end
	return Shapes
end
local function text(props: any): TextLabel
	local d: any = { BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = F.uiMedium, TextColor3 = C.sub, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" }
	for k, v in props do
		d[k] = v
	end
	return new("TextLabel", d)
end

-- the cards are for whoever picks: not for one who follows a leader, and not while somebody waits in the next Gate
function WayCards.shows(view: any): boolean
	return type(view) == "table" and type(view.ways) == "table" and #view.ways >= 2 and not view.gone and not view.me and not view.lead
end
function WayCards.shape(wide: boolean, w: number, h: number): any
	if h < 520 and w >= 560 then
		-- (a phone on its side: everything in one row where it is long enough)
		local row = w >= 740
		return { kind = "flat", high = 66, foot = SAY + 66 + (if row then 0 else 6 + 44), row = row }
	elseif w < 560 then
		return { kind = "tall", high = 68, foot = SAY + 68 * 2 + 6 + 8 + 44 }
	end
	-- (a smaller screen: narrower cards, and the pay may take two lines)
	local small = w < 720
	return { kind = "wide", small = small, high = if small then 126 else 112, foot = SAY + (if small then 126 else 112) + 8 + 44 }
end

-- the way's own sign, turned a little, in its color
local function sign(parent: any, id: string, color: Color3, size: number, z: number): any
	local box = new("Frame", { Name = "Sign", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromOffset(size, size), ZIndex = z, Parent = parent }, {
		Kit.corner(Theme.radius.tag),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(color:Lerp(C.panelLo, 0.5), color:Lerp(C.panelLo, 0.86)) }),
	})
	local lib = shapes()
	if not lib then
		return box
	end
	local view = new("ViewportFrame", { Name = "View", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(176, 180, 200), LightColor = Color3.fromRGB(255, 248, 236), LightDirection = Vector3.new(-0.5, -0.9, -0.7), ZIndex = z + 1, Parent = box }) -- art: daylight on the little sculpture
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(Vector3.new(2.6, 1.6, 11.4), Vector3.new(0, 0.05, 0))
	cam.Parent = view
	view.CurrentCamera = cam
	local ok, m = pcall(lib.build, id, color)
	if ok and m then
		m.Parent = view
	end
	return box
end

function WayCards.new(foot: any, ways: { any }, o: any): any
	local self = setmetatable({}, WayCards) :: any
	local s, z = o.shape, o.z or 21
	local flat, tall = s.kind == "flat", s.kind == "tall"
	self.frame = new("Frame", { Name = "Ways", BackgroundTransparency = 1, Size = if s.row then UDim2.new(1, -220, 1, 0) else UDim2.new(1, 0, 0, SAY + (if tall then s.high * 2 + 6 else s.high)), ZIndex = z, Parent = foot })
	self.head = text({ Name = "Say", Text = "", Size = UDim2.new(1, 0, 0, SAY - 4), FontFace = F.uiBold, TextSize = 12, TextColor3 = C.sub, ZIndex = z, Parent = self.frame })
	self.cards = {}
	for k, w in ways do
		if k > 2 then
			break
		end
		local col = Color3.fromRGB(w.color[1], w.color[2], w.color[3])
		local pad, pic = if flat then 7 elseif tall then 7 else 10, if s.small then 72 else s.high - (if flat or tall then 14 else 20)
		local b, enable = Kit.button({
			name = "Way" .. k, plain = true, text = "", cut = false, zIndex = z, parent = self.frame, ripple = true,
			bg = C.panelHi:Lerp(col, 0.1), strokeColor = col:Lerp(C.panelHi, 0.25),
			size = if tall then UDim2.new(1, 0, 0, s.high) else UDim2.new(0.5, -4, 0, s.high),
			position = if tall then UDim2.fromOffset(0, SAY + (k - 1) * (s.high + 6)) else UDim2.new((k - 1) * 0.5, (k - 1) * 4, 0, SAY),
			onClick = function()
				o.pick(k)
			end,
		})
		b:SetAttribute("Way", w.id)
		local pane = new("Frame", { Name = "In", BackgroundTransparency = 1, Position = UDim2.fromOffset(pad, pad), Size = UDim2.new(1, -2 * pad, 1, -2 * pad), ZIndex = z + 1, Parent = b })
		sign(pane, w.id, col, pic, z + 1)
		local t = new("Frame", { Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(pic + 10, 0), Size = UDim2.new(1, -pic - 10, 1, 0), ZIndex = z + 1, Parent = pane })
		local risk = RISK[math.clamp(math.floor(tonumber(w.risk) or 1), 1, 5)]
		local danger = string.format("%s-rank  ·  %s danger%s", tostring(w.rank), tostring(w.word), if type(w.fee) == "string" and not flat then "  ·  " .. w.fee else "")
		local name = text({ Name = "What", Text = string.upper(w.name), Size = UDim2.new(1, 0, 0, if flat or tall then 18 else 22), FontFace = F.display, TextSize = if flat then 14 elseif tall or (s.small and #w.name > 19) then 14 else 17, TextColor3 = col:Lerp(WHITE, 0.45), ZIndex = z + 2, Parent = t })
		if flat or tall then
			text({ Name = "Pay", Text = w.pay, Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 17), FontFace = F.uiBold, TextColor3 = T.gold, ZIndex = z + 2, Parent = t })
			text({ Name = "Danger", Text = danger, Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 16), TextColor3 = risk, ZIndex = z + 2, Parent = t })
		else
			text({ Name = "Line", Text = w.line, Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, 0, 0, 31), TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 2, Parent = t })
			text({ Name = "Pay", Text = w.pay, Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, if s.small then 32 else 18), FontFace = F.uiBold, TextSize = 13, TextWrapped = s.small, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.gold, ZIndex = z + 2, Parent = t })
			text({ Name = "Danger", Text = danger, Position = UDim2.fromOffset(0, if s.small then 90 else 75), Size = UDim2.new(1, 0, 0, 16), TextColor3 = risk, ZIndex = z + 2, Parent = t })
		end
		self.cards[k] = { button = b, enable = enable, name = name, words = string.upper(w.name) }
	end
	return self
end

function WayCards:say(words: string, color: Color3?)
	self.head.Text, self.head.TextColor3 = words, color or C.sub
end
function WayCards:going(k: number?)
	for i, c in self.cards do
		c.name.Text = if k == i then "GOING IN" else c.words
		c.enable(k == nil or k == i)
	end
end

return WayCards
