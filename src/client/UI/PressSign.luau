--[[
	THE SIGN OF A BLOW'S BUTTON (BitLeveling, client): what to press, drawn, never a letter. Players read
	"L L R" as the keys L and R (L opened a menu; R is a skill), so a string is shown as what it is:

	  mouse       a small mouse with its left or its right button lit
	  controller  RB, RT on a cap
	  touch       ATK, HVY on a cap, as on the buttons themselves

		PressSign.make(input, kind, o?) -> Frame   input: "L" light, "H" heavy; kind: CombatInput.kind()
		                                           o: height (20), lit, dim, order, z, parent
		PressSign.paint(frame, "done" | "next" | "wait" | "plain")
		PressSign.word(input, kind) -> string      for a sentence: "LEFT CLICK", "RT", "ATK"
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local PressSign = {}
local GOLD = Color3.fromRGB(255, 206, 110)
local INK, BLACK, WHITE = Color3.fromRGB(14, 18, 28), Color3.new(0, 0, 0), Color3.new(1, 1, 1)
PressSign.CAPS = { pad = { L = "RB", H = "RT" }, touch = { L = "ATK", H = "HVY" } }
PressSign.WORDS = { keys = { L = "LEFT CLICK", H = "RIGHT CLICK" }, pad = { L = "RB", H = "RT" }, touch = { L = "ATK", H = "HVY" } }

function PressSign.word(input: string, kind: string?): string
	return (PressSign.WORDS[kind or "keys"] or PressSign.WORDS.keys)[input] or input
end
local function tintOf(input: string): Color3
	return if input == "H" then GOLD else C.accentHi
end

function PressSign.make(input: string, kind: string?, o: any?): Frame
	o = o or {}
	local h, z = o.height or 20, o.z or 2
	local caps = PressSign.CAPS[kind or "keys"]
	local tint = tintOf(input)
	if caps then
		local f = new("Frame", { Name = o.name or "Sign", BorderSizePixel = 0, Size = UDim2.fromOffset(math.floor(h * (if kind == "touch" then 1.7 else 1.25) + 0.5), h), LayoutOrder = o.order or 0, ZIndex = z, Parent = o.parent }, { new("UICorner", { CornerRadius = UDim.new(0, math.floor(h * 0.25)) }) })
		new("UIStroke", { Name = "Edge", Color = tint, Thickness = 1, Transparency = 0.35, Parent = f })
		new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = F.display, Text = caps[input] or input, TextSize = math.max(9, math.floor(h * 0.55)), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z + 1, Parent = f })
		f:SetAttribute("Press", input)
		PressSign.paint(f, o.state or "plain")
		return f
	end
	-- a mouse: one rounded shell, cut by a line across and one down between its two buttons
	local w = math.floor(h * 0.36 + 0.5) * 2
	local cut = math.max(1, math.floor(h * 0.06 + 0.5))
	local top = math.floor(h * 0.48 + 0.5)
	local half = math.floor((w - cut) / 2)
	local round = math.floor(h * 0.34)
	local f = new("Frame", { Name = o.name or "Sign", BorderSizePixel = 0, Size = UDim2.fromOffset(half * 2 + cut, h), LayoutOrder = o.order or 0, ZIndex = z, Parent = o.parent }, { new("UICorner", { CornerRadius = UDim.new(0, round) }) })
	-- (each button: its own rounded corner outside, square where it meets the cuts)
	for i, side in { "Left", "Right" } do
		local x = (i - 1) * (half + cut)
		local b = new("Frame", { Name = side, BorderSizePixel = 0, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(half, top), ZIndex = z + 1, Parent = f }, { new("UICorner", { CornerRadius = UDim.new(0, math.min(round, half)) }) })
		new("Frame", { Name = "Foot", BorderSizePixel = 0, Position = UDim2.fromScale(0, 0.55), Size = UDim2.fromScale(1, 0.45), ZIndex = z + 1, Parent = b })
		new("Frame", { Name = "Side", BorderSizePixel = 0, Position = UDim2.fromScale(if i == 1 then 0.55 else 0, 0), Size = UDim2.fromScale(0.45, 1), ZIndex = z + 1, Parent = b })
	end
	new("Frame", { Name = "Down", BackgroundColor3 = INK, BorderSizePixel = 0, Position = UDim2.fromOffset(half, 0), Size = UDim2.fromOffset(cut, top), ZIndex = z + 2, Parent = f })
	new("Frame", { Name = "Across", BackgroundColor3 = INK, BorderSizePixel = 0, Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 0, cut), ZIndex = z + 2, Parent = f })
	f:SetAttribute("Press", input)
	PressSign.paint(f, o.state or "plain")
	return f
end

-- done: pressed. next: press it now. wait: not yet. plain: just what it is
function PressSign.paint(f: any, state: string)
	local input = f:GetAttribute("Press")
	f:SetAttribute("State", state)
	local tint = tintOf(input)
	local word = f:FindFirstChild("Word")
	if word then
		f.BackgroundColor3 = if state == "done" then tint else tint:Lerp(BLACK, if state == "next" then 0.45 else 0.78)
		f.BackgroundTransparency = if state == "wait" then 0.35 else 0.05
		word.TextColor3 = if state == "done" then INK elseif state == "next" then WHITE else tint
		word.TextTransparency = if state == "wait" then 0.35 else 0
		f.Edge.Thickness = if state == "next" then 2 else 1
		return
	end
	local lit = if state == "next" then tint:Lerp(WHITE, 0.35) else tint
	local shell = if state == "done" then tint:Lerp(BLACK, 0.45) elseif state == "next" then Color3.fromRGB(118, 128, 152) else Color3.fromRGB(84, 92, 112)
	local clear = if state == "wait" then 0.5 else 0
	f.BackgroundColor3, f.BackgroundTransparency = shell, clear
	for _, side in { "Left", "Right" } do
		local mine = side == (if input == "H" then "Right" else "Left")
		local b = f:FindFirstChild(side)
		for _, p in { b, b.Foot, b.Side } do
			p.BackgroundColor3 = if mine then lit else shell
			p.BackgroundTransparency = if mine then clear * 0.8 else 1
		end
		if not mine then
			b.BackgroundTransparency = 1
		end
	end
end
return PressSign
