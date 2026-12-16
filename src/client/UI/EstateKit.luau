--[[
	Small shared pieces for the Association and Assets screens (client/UI/AssociationUI,
	AssetsUI): the same heading, note, block and button the Forge screen draws, so the three
	read as one family. Drawn in the Hunter style (UI/HunterUi.modal, UI/Kit, UI/Motion).

		local k = EstateKit.on(body, narrow)
		k.clear()   k.heading(text, color?)   k.note(text, color?)
		k.block(edge, lines, function(side) k.button(side, text, color, enabled, onClick) end)
		k.why(text)   -> a "Can't yet: ..." line for a block
		EstateKit.cash(n)   "1.25 billion won"
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local EstateKit = {}

local okMoney, Money = pcall(function()
	return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim", 5):WaitForChild("Engine", 5):WaitForChild("Money", 5)) :: any
end)
function EstateKit.cash(n: number?): string
	if okMoney and Money then
		return Money.say(math.floor(n or 0))
	end
	return tostring(math.floor(n or 0)) .. " million won"
end
EstateKit.GOLD = Color3.fromRGB(255, 200, 90)
EstateKit.BLUE = Color3.fromRGB(143, 211, 255)
EstateKit.GREEN = Color3.fromRGB(140, 230, 170)

function EstateKit.on(body: Instance, narrow: boolean?): any
	local k: any = {}
	local orderN = 0
	local function nextOrder(): number
		orderN += 1
		return orderN
	end
	function k.clear()
		for _, ch in body:GetChildren() do
			if not (ch:IsA("UIListLayout") or ch:IsA("UIPadding")) then
				ch:Destroy()
			end
		end
		orderN = 0
	end
	function k.heading(text: string, color: Color3?)
		Kit.text({ Name = "Heading", Text = text, FontFace = F.display, TextSize = 15, TextColor3 = color or EstateKit.GOLD, LayoutOrder = nextOrder(), Parent = body })
	end
	function k.note(text: string, color: Color3?)
		Kit.text({ Name = "Note", Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = color or C.sub, LayoutOrder = nextOrder(), Parent = body })
	end
	function k.button(parent: Instance, text: string, color: Color3, enabled: boolean, onClick: () -> (), order: number?): TextButton
		local b = new("TextButton", {
			Name = "Act",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = if enabled then color else C.panelLo,
			Text = text,
			TextColor3 = if enabled then C.onAccent else C.faint,
			FontFace = F.display,
			TextSize = 12,
			LayoutOrder = order or 2,
			Parent = parent,
		}, { Kit.round(), Kit.padding(0, 14, 0, 14), Kit.stroke(if enabled then color else C.stroke, 1, 0.4) })
		Motion.attach(b, { sound = "confirm" })
		Motion.setEnabled(b, enabled)
		b.Activated:Connect(function()
			if enabled then
				Motion.run(b, onClick)
			end
		end)
		return b
	end
	function k.why(text: string?): any
		return { name = "Why", text = "Can't yet: " .. tostring(text), color = C.crimsonHi, size = 12 }
	end
	-- a row with a coloured edge: lines of text, then a strip of buttons
	function k.block(edge: Color3, lines: { any }, actions: ((Frame) -> ())?): Frame
		local r = HunterUi.row(body, nextOrder(), edge, nil)
		Kit.padding(8, 10, 8, 12).Parent = r
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
		for i, l in lines do
			Kit.text({
				Name = l.name or "Line",
				Text = l.text,
				FontFace = l.font or F.uiMedium,
				TextSize = l.size or 13,
				TextColor3 = l.color or C.sub,
				LayoutOrder = i,
				Size = UDim2.new(1, 0, 0, 0),
				Parent = r,
			})
		end
		if actions then
			local side = new("Frame", { Name = "Actions", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 100, Parent = r }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = if narrow then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			actions(side)
		end
		return r
	end
	return k
end

return EstateKit
