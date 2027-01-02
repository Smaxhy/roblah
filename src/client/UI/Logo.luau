--[[
	THE LOGO (BitLeveling): the name, the same everywhere it shows (the end of the opening, the
	title screen, the loading screen's curtain): eleven silver letters (a slit of light for the I read as "BILEVELING"), a Gate's light that opens
	behind the first I when the name arrives, and is gone again: standing there it read as a broken letter.

		local logo = Logo.build(parent, { size = 96, line = "Live a life. Become the Hunter."?, align = "center" | "left", z? })
		logo.frame, logo.word (the letters' row), logo.line
		logo.size(n)                a new letter height, in pixels
		logo.reveal(delay?)         the slit opens, the letters come out of it, then the line
		logo.forge()                out of a white flash: it stands in it white-hot, and cools to silver (half a second)
		logo.show()                 all of it, at once
		Logo.sizeFor(viewport) -> number
]]

local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)

local Logo = {}
Logo.LINE = "Live a life. Become the Hunter."
Logo.AIR = 0.067 -- how far in from its frame the B begins, in letter heights

-- the letters' height on a screen, in its real pixels: the opening's end and the title share it
Logo.I, Logo.LIT = 0.145, 1 -- (how far back from the T the I's middle is, in letter heights; how clear the light behind it is)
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
	local a = letters("BI", 1)
	-- the Gate: a light standing behind the I (never in its place: every letter of the name is a letter)
	local slot = make("Frame", { Name = "Slot", BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 2, ZIndex = z }, row)
	local GATE = Color3.fromRGB(120, 190, 255) -- art: the Gate's own blue
	local gate = make("Frame", { Name = "Gate", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, -h * Logo.I, 0.52, 0), Size = UDim2.new(0, h * 0.2, 0, h * 0.86), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = Logo.LIT, BorderSizePixel = 0, ZIndex = z - 1 }, slot)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, gate)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GATE), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, GATE) }) }, gate)
	local rim = make("UIStroke", { Color = GATE, Thickness = math.max(1, h * 0.022), Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, gate)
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
		gate.Position = UDim2.new(0, -h * Logo.I, 0.52, 0)
		gate.Size = UDim2.new(0, h * 0.2, 0, h * 0.86)
		rim.Thickness = math.max(1, h * 0.022)
		line.Position = UDim2.new(0, math.max(0, h * inset - 1), 0, h * 1.02)
		line.Size = UDim2.new(1, 0, 0, math.max(18, h * 0.26))
		line.TextSize = math.max(14, math.floor(h * 0.19))
	end
	function self.show()
		a.TextTransparency, b.TextTransparency, line.TextTransparency = 0, 0, 0
		gate.BackgroundTransparency, rim.Transparency = Logo.LIT, 1
	end
	function self.reveal(wait: number?)
		local d = wait or 0
		a.TextTransparency, b.TextTransparency, line.TextTransparency = 1, 1, 1
		local full = gate.Size
		gate.Size = UDim2.new(0, 2, 0, 0)
		rim.Transparency = 0
		tween(gate, 0.4, { Size = UDim2.new(0, full.X.Offset, 0, full.Y.Offset) }, d)
		gate.BackgroundTransparency = 0.5
		tween(rim, 0.6, { Transparency = 1 }, d + 0.4)
		tween(gate, 0.6, { BackgroundTransparency = 1 }, d + 0.4)
		tween(a, 0.5, { TextTransparency = 0 }, d + 0.22)
		tween(b, 0.7, { TextTransparency = 0 }, d + 0.22)
		tween(line, 0.7, { TextTransparency = 0 }, d + 0.7)
	end
	-- the end of the opening has half a second for it: the letters are whole from the first picture, in the white they come
	-- from, and the dark falls in round them
	function self.forge()
		self.show()
		line.TextTransparency = 1
		local WHITE, HEAT = Color3.new(1, 1, 1), Color3.fromRGB(176, 208, 255) -- art: what the tunnel's light leaves on them
		local scale = make("UIScale", { Scale = 1.18 }, frame)
		tween(scale, 0.5, { Scale = 1 })
		for _, l in { a, b } do
			local hot = make("TextLabel", {
				Name = "Hot", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = l.FontFace, Text = l.Text, TextSize = l.TextSize, TextColor3 = WHITE, TextXAlignment = l.TextXAlignment, ZIndex = z + 2,
			}, l)
			local glow = make("UIStroke", { Color = HEAT, Thickness = math.max(1.5, h * 0.05), Transparency = 0.35 }, hot)
			tween(hot, 0.55, { TextTransparency = 1 }, 0.14)
			tween(glow, 0.45, { Transparency = 1, Thickness = math.max(1, h * 0.012) }, 0.06)
		end
		local full = gate.Size
		gate.Size = UDim2.new(0, full.X.Offset * 2.2, 0, full.Y.Offset * 1.5)
		rim.Transparency = 0
		gate.BackgroundTransparency = 0.5
		tween(gate, 0.4, { Size = full, BackgroundTransparency = 1 })
		tween(rim, 0.4, { Transparency = 1 }, 0.05)
		-- (a thread of light through all of it, drawn out to nothing)
		local thread = make("Frame", { Name = "Gate", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, h * 0.52), Size = UDim2.fromOffset(h * 4, math.max(2, h * 0.05)), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z - 1 }, frame)
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.1), NumberSequenceKeypoint.new(1, 1) }) }, thread)
		tween(thread, 0.45, { Size = UDim2.fromOffset(h * 11, 1), BackgroundTransparency = 1 })
	end
	return self
end

return Logo
