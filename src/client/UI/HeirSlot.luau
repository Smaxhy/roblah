--[[
	AN HEIR'S OWN SLOT (BitLeveling, client; Hunter/Authority): one round slot at the left end of the moves, across from
	the awakened form's (UI/FormSlot), or one round button of the thumb's. It shows the one ability the key means, and its
	cooldown. A tap uses it. Held, it goes on to the next one, and the row over it shows all that are in your hands.

		local slot = HeirSlot.new(parent, { touch, size, position, anchor?, row = "up" | "left", press = fn(down),
		    pick = fn(n) })     from: where its row begins, from its own middle (else the row stands over it); over: how far above
		slot:paint({ n, left, of, key?, word?, dim? })      cheap: only what changed is written
		slot:row(list?, n)       the row: the abilities there are, and the one that is on; nil puts it away
		HeirSlot.sign(n) -> the drawing's id (UI/Emblem)     HeirSlot.key() -> what to press, in words
]]
local Theme = require(script.Parent:WaitForChild("Theme")) :: any
local Kit = require(script.Parent:WaitForChild("Kit")) :: any
local Emblem = require(script.Parent:WaitForChild("Emblem")) :: any
local Hunter = (game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim"):WaitForChild("Hunter")
local Data = require(Hunter:WaitForChild("Authority")) :: any
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local HeirSlot = {}
HeirSlot.__index = HeirSlot
local LINE = Color3.fromRGB(Data.HAND.line[1], Data.HAND.line[2], Data.HAND.line[3]) -- art: an heir's own violet
local TEXT = Color3.fromRGB(Data.HAND.text[1], Data.HAND.text[2], Data.HAND.text[3]) -- art: and the pale of it
local DEEP = Color3.fromRGB(Data.VIOLET[1], Data.VIOLET[2], Data.VIOLET[3]) -- art: the dark one

-- the five signs, on 24 by 24 like the rest: an eye; something off the ground; a voice struck out; a clock that runs
-- back; lines that come down on everything
do
	local function L(x1: number, y1: number, x2: number, y2: number, i: string?, w: string?): any
		return { t = "L", x1 = x1, y1 = y1, x2 = x2, y2 = y2, i = i or "l", w = w }
	end
	local function B(x: number, y: number, w: number, h: number, i: string, round: boolean?, outline: boolean?, r: number?): any
		return { t = "R", x = x, y = y, w = w, h = h, i = i, o = if round then 1 else nil, s = if outline then "n" else nil, r = r }
	end
	local c = { Data.HAND.line[1], Data.HAND.line[2], Data.HAND.line[3] }
	local SIGN = {
		read = { L(2.5, 12, 7, 7.4), L(7, 7.4, 12, 5.8), L(12, 5.8, 17, 7.4), L(17, 7.4, 21.5, 12), L(21.5, 12, 17, 16.6), L(17, 16.6, 12, 18.2), L(12, 18.2, 7, 16.6), L(7, 16.6, 2.5, 12), B(12, 12, 6, 6, "a", true) },
		lift = { L(12, 2.5, 17.5, 7.5), L(17.5, 7.5, 12, 12.5), L(12, 12.5, 6.5, 7.5), L(6.5, 7.5, 12, 2.5), L(8, 14.5, 8, 17.5, "a"), L(12, 15.5, 12, 18.5, "a"), L(16, 14.5, 16, 17.5, "a"), L(4, 21, 20, 21, "l", "b") },
		hush = { L(4, 9, 4, 15), L(8, 6, 8, 18), L(12, 9.5, 12, 14.5), L(16, 5, 16, 19), L(20, 9, 20, 15), L(3, 20, 21, 4, "a", "b") },
		back = { B(12.5, 12.5, 16, 16, "l", true, true), L(12.5, 12.5, 12.5, 7.5, "a", "b"), L(12.5, 12.5, 9, 14.5, "a", "b"), L(2.5, 4, 3.5, 9, "l", "b"), L(3.5, 9, 8.5, 8, "l", "b") },
		order = { L(3, 4, 21, 4, "a", "b"), L(5, 7.5, 5, 17), L(9.7, 7.5, 9.7, 21), L(14.3, 7.5, 14.3, 21), L(19, 7.5, 19, 17) },
	}
	for id, ops in SIGN do
		Emblem.add("heir." .. id, { c = c, ops = ops })
	end
end
function HeirSlot.sign(n: number): string
	return "heir." .. (Data.ABILITIES[n] or Data.ABILITIES[1]).id
end
local function mod(name: string): any
	local ok, got = pcall(function()
		return require((script.Parent :: any).Parent:FindFirstChild(name)) :: any
	end)
	return if ok then got else nil
end
function HeirSlot.key(): string
	local Input, Binds = mod("CombatInput"), mod("Binds")
	local kind = if Input and Input.kind then Input.kind() else "keys"
	if kind == "touch" then
		return "its button"
	elseif kind == "pad" then
		return "LT + R3"
	end
	local ok, key = pcall(function()
		return Binds.label("heir")
	end)
	return if ok and type(key) == "string" and key ~= "" then key else "4"
end

local function face(parent: Instance, n: number, size: number, z: number): any
	local m = Emblem.make(HeirSlot.sign(n), math.floor(size * 0.56), LINE, TEXT)
	m.Name = "Sign"
	m.AnchorPoint, m.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	m.Parent = parent
	Kit.raise(m, z)
	return m
end
-- (a hand of the clock's: what is still to come is dark, from the top round)
function HeirSlot.new(parent: Instance, o: any): any
	local size = o.size or 48
	local b = new("TextButton", {
		Name = if o.touch then "HeirButton" else "SlotHeir", AutoButtonColor = false, Text = "", BackgroundColor3 = DEEP:Lerp(C.panel, 0.55), BackgroundTransparency = 0.08, BorderSizePixel = 0,
		AnchorPoint = o.anchor or Vector2.zero, Position = o.position, Size = UDim2.fromOffset(size, size), ZIndex = 4, Parent = parent,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local stroke = new("UIStroke", { Color = TEXT, Thickness = 1.6, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	local shade = new("Frame", { Name = "Shade", BackgroundColor3 = C.shade, BackgroundTransparency = 0.3, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 6, Parent = b }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local word = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = F.title, TextSize = 18, TextColor3 = C.text, Text = "", ZIndex = 7, Parent = b }, { new("UIStroke", { Color = C.shade, Thickness = 1.5, Transparency = 0.3 }) })
	local key: any = nil
	if not o.touch then
		key = new("TextLabel", { Name = "Key", BackgroundColor3 = C.shade, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, -4, 0, -6), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), FontFace = F.title, TextSize = 12, TextColor3 = C.text, Text = "", ZIndex = 8, Parent = b }, {
			new("UICorner", { CornerRadius = Theme.round(5) }), new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
		})
	end
	local down = false
	b.MouseButton1Down:Connect(function()
		down = true
		o.press(true)
	end)
	for _, name in { "MouseButton1Up", "MouseLeave" } do
		(b :: any)[name]:Connect(function()
			if down then
				down = false
				o.press(false)
			end
		end)
	end
	return setmetatable({ button = b, stroke = stroke, shade = shade, word = word, key = key, size = size, o = o, was = {} }, HeirSlot) :: any
end

function HeirSlot:paint(v: any)
	local was = self.was
	if v.n ~= was.n then
		was.n = v.n
		if self.mark then
			self.mark:Destroy()
		end
		self.mark = face(self.button, v.n, self.size, 5)
	end
	local left = math.max(0, v.left or 0)
	local text = if v.word then v.word elseif left > 0 then tostring(math.ceil(left)) else ""
	if text ~= was.text then
		was.text = text
		self.word.Text = text
		self.word.TextSize = if #text > 3 then 11 else 18
	end
	-- (the dark goes down with the time that is left: a level, as in the form's slot)
	local share = if v.word or left <= 0 then 0 else math.clamp(left / math.max(0.1, v.of or left), 0, 1)
	share = math.ceil(share * 30) / 30
	if share ~= was.share then
		was.share = share
		self.shade.Visible = share > 0
		if not self.cut then
			self.cut = new("UIGradient", { Rotation = 90, Parent = self.shade })
		end
		local k = math.clamp(1 - share, 0.002, 0.997)
		self.cut.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(k, 0.55), NumberSequenceKeypoint.new(k + 0.002, 0), NumberSequenceKeypoint.new(1, 0) })
		self.stroke.Transparency = if share > 0 then 0.6 else 0.2
	end
	local hot = v.word ~= nil
	if hot ~= was.hot then
		was.hot = hot
		self.stroke.Color, self.stroke.Thickness = if hot then LINE else TEXT, if hot then 3 else 1.6
	end
	if self.key and v.key and v.key ~= was.key then
		was.key = v.key
		self.key.Text = v.key
	end
end

function HeirSlot:row(list: { number }?, n: number?)
	local id = if list then table.concat(list, ",") .. "|" .. tostring(n) else ""
	if id == self.rowId then
		return
	end
	self.rowId = id
	if self.rowFrame then
		self.rowFrame:Destroy()
		self.rowFrame = nil
	end
	if not list then
		return
	end
	local up = self.o.row ~= "left"
	local wide = #list * 46 + (#list - 1) * 4
	local f = new("Frame", {
		Name = "HeirRow", BackgroundTransparency = 1, ZIndex = 9, Parent = self.button,
		AnchorPoint = if up then Vector2.new(0.5, 1) else Vector2.new(1, 0.5), Position = if up then UDim2.new(0.5, if self.o.from then self.o.from + wide / 2 else 0, 0, -(self.o.over or 12)) else UDim2.new(0, -12, 0.5, -11), Size = UDim2.fromOffset(wide, 68),
	})
	new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.new(1, 80, 0, 18), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), FontFace = F.title, TextSize = 15, TextColor3 = TEXT, Text = (Data.ABILITIES[n or list[1]] or Data.ABILITIES[1]).name, ZIndex = 10, Parent = f }, { new("UIStroke", { Color = C.shade, Thickness = 1.5, Transparency = 0.25 }) })
	for i, k in list do
		local b = new("TextButton", { Name = "Pick" .. k, AutoButtonColor = false, Text = "", BackgroundColor3 = if k == n then DEEP else C.panel, BackgroundTransparency = 0.06, BorderSizePixel = 0, Position = UDim2.fromOffset((i - 1) * 50, 22), Size = UDim2.fromOffset(46, 46), ZIndex = 10, Parent = f }, {
			new("UICorner", { CornerRadius = UDim.new(1, 0) }), new("UIStroke", { Color = TEXT, Thickness = if k == n then 2.4 else 1, Transparency = if k == n then 0 else 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		})
		face(b, k, 44, 11)
		b.Activated:Connect(function()
			self.o.pick(k)
		end)
	end
	self.rowFrame = f
end
function HeirSlot:destroy()
	self.button:Destroy()
end

return HeirSlot
