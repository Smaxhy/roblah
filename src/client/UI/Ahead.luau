--[[
	WHAT IS COMING (BitLeveling, client): one quiet line by the +1 YEAR button, so there is always a reason to press it.
	The words come with the life (life.birthday.ahead, Games/BitLeveling/Birthday): the nearest first, { at, left, text, kind }.

		Ahead.build(hud, root) -> the strip (Hud:layout places it over the stats and the button)
		Ahead.set(hud, life)
		Ahead.next(life) -> string?     what the very next year brings, for the button's own second line

	A narrow screen shows the nearest one and a count; a wide one shows the nearest two, each under its when. A tap reads all of them.
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Tip = require(script.Parent:WaitForChild("Tip")) :: any
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local Ahead = {}
Ahead.H = 44
local SIGN = { gift = "act.gift", open = "act.key", story = "act.book", family = "thread.people" }

local function list(life: any): { any }
	local b = type(life) == "table" and life.alive ~= false and life.birthday
	return if type(b) == "table" and type(b.ahead) == "table" then b.ahead else {}
end
local function when(left: number): string
	return if left <= 1 then "Next year" else string.format("In %d years", left)
end
Ahead.when = when
function Ahead.next(life: any): string?
	local a = list(life)[1]
	return if a and a.left == 1 then string.upper(tostring(a.text)) else nil
end

function Ahead.build(hud: any, root: Instance): Frame
	local strip = new("TextButton", { Name = "Ahead", AutoButtonColor = false, Text = "", AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, Ahead.H), Visible = false, ClipsDescendants = true, Parent = root }, { Kit.corner(8) })
	Kit.stroke(C.stroke, 1, 0.3).Parent = strip
	Motion.attach(strip)
	Tip.attach(strip, "What's coming", function()
		local lines = {}
		for _, a in list(hud.life) do
			table.insert(lines, string.format("%s, at %d: %s", when(a.left), a.at, tostring(a.text)))
		end
		return table.concat(lines, "\n")
	end)
	hud.aheadStrip = strip
	return strip
end

function Ahead.set(hud: any, life: any)
	local strip = hud.aheadStrip
	if not strip then
		return
	end
	local all = list(life)
	local was = strip.Visible
	strip.Visible = #all > 0
	if was ~= strip.Visible and hud.layout then
		hud:layout()
	end
	local width = strip.AbsoluteSize.X
	local n = if width > 0 and width < 560 then 1 else math.min(2, #all)
	local key = tostring(n)
	for _, a in all do
		key ..= "|" .. tostring(a.left) .. tostring(a.text)
	end
	if hud.aheadKey == key then
		return
	end
	local first = all[1] and tostring(all[1].text) or ""
	local fresh = hud.aheadKey ~= nil and hud.aheadFirst ~= first
	hud.aheadKey, hud.aheadFirst = key, first
	if not hud.aheadWatch then
		hud.aheadWatch = strip:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			Ahead.set(hud, hud.life)
		end)
	end
	for _, c in strip:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for i = 1, math.min(n, #all) do
		local a = all[i]
		local cell = new("Frame", { Name = "Coming" .. i, BackgroundTransparency = 1, Position = UDim2.new((i - 1) / n, 0, 0, 0), Size = UDim2.new(1 / n, if i == n and #all > n then -40 else 0, 1, 0), Parent = strip })
		local soon = a.left <= 1
		local id = if Emblem.has(SIGN[a.kind]) then SIGN[a.kind] else "act.star"
		local sign = Emblem.make(id, 18, if soon then C.accentHi else C.sub, C.text)
		sign.AnchorPoint, sign.Position = Vector2.new(0, 0.5), UDim2.new(0, 10, 0.5, 0)
		sign.Parent = cell
		if i > 1 then
			new("Frame", { Name = "Cut", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.4, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 1, 1, -16), Parent = cell })
		end
		new("TextLabel", { Name = "When", BackgroundTransparency = 1, Position = UDim2.fromOffset(36, 5), Size = UDim2.new(1, -42, 0, 15), Text = string.upper(when(a.left)), FontFace = F.display, TextSize = Theme.type.small, TextColor3 = if soon then C.accentHi else C.sub, TextXAlignment = Enum.TextXAlignment.Left, Parent = cell })
		new("TextLabel", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(36, 20), Size = UDim2.new(1, -42, 0, 18), Text = tostring(a.text), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = cell })
	end
	if #all > n then
		new("TextLabel", { Name = "More", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 32, 1, 0), Text = "+" .. (#all - n), FontFace = F.display, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, Parent = strip })
	end
	if fresh and not Motion.reduced() then
		strip.BackgroundColor3 = C.panelHi
		Kit.tween(strip, 0.8, { BackgroundColor3 = C.panel })
	end
end

return Ahead
