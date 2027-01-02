--[[
	THE LOGO (BitLeveling): the name, the same everywhere it shows (the end of the opening, the
	title screen, the loading screen's curtain): one silver word, and nothing else in its place.

		local logo = Logo.build(parent, { size = 96, line = "Live a life. Become the Hunter."?, align = "center" | "left", z? })
		logo.frame, logo.word (the letters' row), logo.line
		logo.size(n)                a new letter height, in pixels
		logo.reveal(delay?)         the word comes, then the line
		logo.forge()                white-hot, and cools to silver (half a second)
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
	-- ONE word in ONE label. It was two ("BI" and "TLEVELING") in a row that measured itself, with a light between them: on
	-- the owner's screen they didn't meet, and the name couldn't be read
	local side = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	local a = make("TextLabel", { Name = "Letters", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = F.display, Text = "BITLEVELING", TextSize = h, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = side, TextWrapped = false, ZIndex = z }, row)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.text), ColorSequenceKeypoint.new(0.55, C.text), ColorSequenceKeypoint.new(1, C.strokeHi) }) }, a)
	-- (Roblox draws no text larger than 100: above that the label itself is made larger. At the end of the opening the
	-- word is half as large again as in the menu)
	local big = make("UIScale", { Scale = 1 }, a)
	local function fit()
		local s = math.max(1, h / 100)
		a.TextSize, big.Scale = h / s, s
		a.Size = UDim2.fromScale(1 / s, 1 / s)
		a.AnchorPoint, a.Position = Vector2.new(if left then 0 else 0.5, 0.5), UDim2.fromScale(if left then 0 else 0.5, 0.5)
	end
	fit()
	-- (on the left, the line starts under the B's own edge: a letter has a little air before it)
	local inset = if left then Logo.AIR else 0
	local line = make("TextLabel", { Name = "Line", BackgroundTransparency = 1, Position = UDim2.new(0, math.max(0, h * inset - 1), 0, h * 1.02), Size = UDim2.new(1, 0, 0, math.max(18, h * 0.26)), FontFace = F.uiMedium, Text = if opts.line == false then "" else (opts.line or Logo.LINE), TextSize = math.max(14, math.floor(h * 0.19)), TextColor3 = C.sub, TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center, ZIndex = z }, frame)

	local self: any = { frame = frame, word = row, line = line }
	-- (the word's width in the pixels it's laid out in: about 4.9 letter heights, until it's measured)
	function self.width(scale: number?): number
		local w = 0
		pcall(function()
			w = if big.Scale > 1 then 0 else a.TextBounds.X / (scale or 1)
		end)
		return if w > h then w else h * 4.9
	end
	function self.size(n: number)
		h = n
		frame.Size = UDim2.fromOffset(h * 6, h * 1.4)
		row.Size = UDim2.new(1, 0, 0, h)
		fit()
		line.Position = UDim2.new(0, math.max(0, h * inset - 1), 0, h * 1.02)
		line.Size = UDim2.new(1, 0, 0, math.max(18, h * 0.26))
		line.TextSize = math.max(14, math.floor(h * 0.19))
	end
	function self.show()
		a.TextTransparency, line.TextTransparency = 0, 0
	end
	function self.reveal(wait: number?)
		local d = wait or 0
		a.TextTransparency, line.TextTransparency = 1, 1
		tween(a, 0.6, { TextTransparency = 0 }, d + 0.1)
		tween(line, 0.7, { TextTransparency = 0 }, d + 0.5)
	end
	-- the end of the opening has half a second for it: the word is whole and readable from the first picture, a little large
	-- and white-hot, and cools to silver. Nothing lies over it or behind it
	function self.forge()
		self.show()
		line.TextTransparency = 1
		local scale = make("UIScale", { Scale = 1.12 }, frame)
		tween(scale, 0.5, { Scale = 1 })
		local hot = make("TextLabel", { Name = "Hot", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = a.FontFace, Text = a.Text, TextSize = a.TextSize, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = side, TextWrapped = false, ZIndex = z + 1 }, a)
		tween(hot, 0.55, { TextTransparency = 1 }, 0.14)
	end
	return self
end

return Logo
