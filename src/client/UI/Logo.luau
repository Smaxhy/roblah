--[[
	THE LOGO (BitLeveling): the name, the same everywhere it shows (the end of the opening, the
	title screen, the loading screen's curtain): silver letters, the first I a Gate standing open.

		local logo = Logo.build(parent, { size = 96, line = "Live a life. Become the Hunter."?, align = "center" | "left", z? })
		logo.frame, logo.word (the letters' row), logo.line
		logo.size(n)                a new letter height, in pixels
		logo.reveal(delay?)         the slit opens, the letters come out of it, then the line
		logo.show()                 all of it, at once
		Logo.sizeFor(viewport) -> number
]]

local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)

local Logo = {}
Logo.LINE = "Live a life. Become the Hunter."
Logo.AIR = 0.067 -- how far in from its frame the B begins, in letter heights

-- the letters' height on a screen, in its real pixels: the opening's end and the title share it
function Logo.sizeFor(vp: Vector2): number
	return math.floor(math.clamp(if vp.X < vp.Y * 1.1 then vp.X * 0.155 else math.min(vp.X * 0.068, vp.Y * 0.15), 30, 140))
end

local function make(cls: string, props: any, parent: Instance?): any
	local i = Instance.new(cls)
	for k, v in props do
		(i :: any)[k] = v
	end
	i.Parent = parent
	return i
end
local function tween(o: Instance, t: number, goal: any, delay: number?)
	TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, delay or 0), goal):Play()
end

function Logo.build(parent: Instance, o: any?): any
	local opts = o or {}
	local C, F = Theme.colors, Theme.fonts
	local z = opts.z or 2
	local left = opts.align == "left"
	local h = opts.size or 96
	local frame = make("Frame", { Name = "Logo", BackgroundTransparency = 1, AnchorPoint = if left then Vector2.new(0, 0) else Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(h * 6, h * 1.4), ZIndex = z }, parent)
	local row = make("Frame", { Name = "Word", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), ZIndex = z }, frame)
	row:SetAttribute("Says", "BITLEVELING")
	local list = make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = if left then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local function letters(text: string, order: number): TextLabel
		local l = make("TextLabel", { Name = "Letters" .. order, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), FontFace = F.display, Text = text, TextSize = h, TextColor3 = Color3.new(1, 1, 1), LayoutOrder = order, ZIndex = z }, row)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.text), ColorSequenceKeypoint.new(0.55, C.text), ColorSequenceKeypoint.new(1, C.strokeHi) }) }, l)
		return l
	end
	local a = letters("B", 1)
	-- the Gate: a slit of light where the I stands
	local slot = make("Frame", { Name = "Slot", BackgroundTransparency = 1, Size = UDim2.new(0, h * 0.24, 1, 0), LayoutOrder = 2, ZIndex = z }, row)
	local GATE = Color3.fromRGB(120, 190, 255) -- art: the Gate's own blue
	local gate = make("Frame", { Name = "Gate", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(0, h * 0.105, 0, h * 0.72), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z + 1 }, slot)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, gate)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GATE), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, GATE) }) }, gate)
	local rim = make("UIStroke", { Color = GATE, Thickness = math.max(1, h * 0.022), Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, gate)
	local b = letters("TLEVELING", 3)
	-- (on the left, the line starts under the B's own edge: a letter has a little air before it)
	local inset = if left then Logo.AIR else 0
	local line = make("TextLabel", { Name = "Line", BackgroundTransparency = 1, Position = UDim2.new(0, math.max(0, h * inset - 1), 0, h * 1.02), Size = UDim2.new(1, 0, 0, math.max(18, h * 0.26)), FontFace = F.uiMedium, Text = if opts.line == false then "" else (opts.line or Logo.LINE), TextSize = math.max(14, math.floor(h * 0.19)), TextColor3 = C.sub, TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center, ZIndex = z }, frame)

	local self: any = { frame = frame, word = row, line = line, gate = gate }
	-- (the word's width in the pixels it's laid out in: about 4.9 letter heights, until it's measured)
	function self.width(scale: number?): number
		local w = 0
		pcall(function()
			w = list.AbsoluteContentSize.X / (scale or 1)
		end)
		return if w > h then w else h * 4.9
	end
	function self.size(n: number)
		h = n
		frame.Size = UDim2.fromOffset(h * 6, h * 1.4)
		row.Size = UDim2.new(1, 0, 0, h)
		a.TextSize, b.TextSize = h, h
		slot.Size = UDim2.new(0, h * 0.24, 1, 0)
		gate.Size = UDim2.new(0, h * 0.105, 0, h * 0.72)
		rim.Thickness = math.max(1, h * 0.022)
		line.Position = UDim2.new(0, math.max(0, h * inset - 1), 0, h * 1.02)
		line.Size = UDim2.new(1, 0, 0, math.max(18, h * 0.26))
		line.TextSize = math.max(14, math.floor(h * 0.19))
	end
	function self.show()
		a.TextTransparency, b.TextTransparency, line.TextTransparency = 0, 0, 0
		gate.BackgroundTransparency, rim.Transparency = 0, 0.45
	end
	function self.reveal(wait: number?)
		local d = wait or 0
		a.TextTransparency, b.TextTransparency, line.TextTransparency = 1, 1, 1
		local full = gate.Size
		gate.Size = UDim2.new(0, 2, 0, 0)
		rim.Transparency = 0
		tween(gate, 0.4, { Size = UDim2.new(0, full.X.Offset, 0, full.Y.Offset) }, d)
		tween(rim, 0.9, { Transparency = 0.45 }, d + 0.3)
		tween(a, 0.5, { TextTransparency = 0 }, d + 0.22)
		tween(b, 0.7, { TextTransparency = 0 }, d + 0.22)
		tween(line, 0.7, { TextTransparency = 0 }, d + 0.7)
	end
	return self
end

return Logo
