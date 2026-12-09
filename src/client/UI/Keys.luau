--[[
	KEYS: the keys a computer player can use, and the little key caps that say so.

		Keys.shown() -> bool        a keyboard with a pointer (a computer): show key caps. Not on a
		                            phone or a tablet (no keys), not when a pad was used last.
		Keys.free(processed) -> bool  a key press the menus may take: not the game's, and no text box
		                            has the keyboard
		Keys.digit(input) -> n?     1-9 from the number row or the keypad
		Keys.cap(text, props?)      a small key cap ("1", "ESC", "SPACE") to sit on a button

	The caps are hints only: the button still works with a tap, and a phone never sees them.
]]

local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local C = Theme.colors
local F = Theme.fonts

local Keys = {}

function Keys.shown(): boolean
	local ok, yes = pcall(function()
		local last = UserInputService:GetLastInputType()
		if string.sub(last.Name, 1, 7) == "Gamepad" then
			return false
		end
		return UserInputService.KeyboardEnabled and not (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)
	end)
	return ok and yes == true
end

function Keys.free(processed: boolean?): boolean
	if processed then
		return false
	end
	local ok, box = pcall(function()
		return UserInputService:GetFocusedTextBox()
	end)
	return not (ok and box ~= nil)
end

local DIGITS = {
	One = 1, Two = 2, Three = 3, Four = 4, Five = 5, Six = 6, Seven = 7, Eight = 8, Nine = 9,
	KeypadOne = 1, KeypadTwo = 2, KeypadThree = 3, KeypadFour = 4, KeypadFive = 5,
	KeypadSix = 6, KeypadSeven = 7, KeypadEight = 8, KeypadNine = 9,
}
function Keys.digit(input: any): number?
	local code = input and input.KeyCode
	return code and DIGITS[code.Name] or nil
end

-- a key cap: light letters on a dark key with a thin edge, 18 px tall
function Keys.cap(text: string, props: any?): TextLabel
	local cap = Instance.new("TextLabel")
	cap.Name = "KeyCap"
	cap.BackgroundColor3 = C.shade or Color3.fromRGB(8, 10, 18)
	cap.BackgroundTransparency = 0.15
	cap.BorderSizePixel = 0
	cap.Size = UDim2.fromOffset(if #text <= 1 then 18 else 0, 18)
	cap.AutomaticSize = if #text <= 1 then Enum.AutomaticSize.None else Enum.AutomaticSize.X
	cap.Text = text
	cap.FontFace = F.uiBold
	cap.TextSize = 11
	cap.TextColor3 = C.text
	cap.TextTransparency = 0.1
	cap.ZIndex = 5
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = cap
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = C.accentHi or C.accent
	stroke.Transparency = 0.45
	stroke.Thickness = 1
	stroke.Parent = cap
	if #text > 1 then
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 5)
		pad.PaddingRight = UDim.new(0, 5)
		pad.Parent = cap
	end
	for k, v in props or {} do
		(cap :: any)[k] = v
	end
	return cap
end

return Keys
