--[[
	WHAT A CLASS IS, AT A GLANCE (BitLeveling, client): under the six class cards of the life creator,
	for the one you have picked: what it lives by, the moves it starts with (their marks and one line
	each, as Hunter/Abilities puts them on a new Hunter's keys) and the Monarchs it can end as.

		ClassGlance.draw(parent, class, { order, zIndex, narrow }) -> Frame?

	Everything in it is read from tables that came with the game: nothing here asks the server.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = script.Parent
local Theme = require(UI.Theme)
local Kit = require(UI.Kit)
local MoveIcon = require(UI.MoveIcon)
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local ClassGlance = {}

local SLOTS = { "Q", "E", "R", "T" }

-- the moves on a new Hunter's keys: { ab }
function ClassGlance.moves(class: string): { any }
	local out = {}
	pcall(function()
		local Abilities = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Abilities")) :: any
		local bar = Abilities.resolveBar(class, nil, {}, 1)
		for _, slot in SLOTS do
			local ab = bar[slot] and Abilities.byId[bar[slot]]
			if ab then
				table.insert(out, ab)
			end
		end
	end)
	return out
end

function ClassGlance.draw(parent: Instance, class: string?, o: any): Frame?
	local def = class and Theme.classes[class]
	if not def then
		return nil
	end
	local z = o.zIndex or 2
	local card = new("Frame", {
		Name = "ClassGlance",
		BackgroundColor3 = C.panelLo:Lerp(def.color, 0.05),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = o.order or 0,
		ZIndex = z,
		Parent = parent,
	}, { Kit.corner(10), Kit.stroke(def.color, 1, 0.6), Kit.padding(12, 14, 14, 14), Kit.list(8) })
	local function words(name: string, text: string, order: number, size: number, color: Color3, font: any)
		return Kit.text({ Name = name, Text = text, FontFace = font, TextSize = size, TextColor3 = color, LayoutOrder = order, ZIndex = z + 1, Parent = card })
	end
	words("Line", def.line, 1, 14, C.text, F.uiMedium)
	words("Stats", "Grows with " .. def.stats, 2, 12, def.color:Lerp(Color3.new(1, 1, 1), 0.25), F.uiMedium)
	local moves = ClassGlance.moves(class :: string)
	if #moves > 0 then
		Kit.section(card, "Your first moves", 3)
	end
	for i, ab in moves do
		local row = new("Frame", { Name = "Move_" .. tostring(ab.id), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if o.narrow then 48 else 38), LayoutOrder = 3 + i, ZIndex = z + 1, Parent = card })
		local seat = new("Frame", { Name = "Seat", BackgroundColor3 = C.panelHi:Lerp(def.color, 0.14), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(36, 36), ZIndex = z + 1, Parent = row }, { Kit.corner(8), Kit.stroke(C.stroke, 1, 0.4) })
		local icon = MoveIcon.make(ab.shape, 22, C.text, ab.kind)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = seat
		Kit.raise(icon, z + 2)
		Kit.text({ Name = "Name", Text = ab.name, FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(48, 1), Size = UDim2.new(1, -48, 0, 16), ZIndex = z + 1, Parent = row })
		Kit.text({ Name = "What", Text = ab.desc or "", FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, AutomaticSize = Enum.AutomaticSize.None, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(48, 18), Size = UDim2.new(1, -48, 1, -18), ZIndex = z + 1, Parent = row })
	end
	-- (who it can end as: its mark and its name; what each plays like is on the class page)
	pcall(function()
		local Crowns = require(UI.CrownCards) :: any
		local list = Crowns.of(class)
		if #list == 0 then
			return
		end
		Kit.section(card, "Who it can become", 20)
		local row = new("Frame", { Name = "Crowns", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 21, ZIndex = z + 1, Parent = card }, {
			new("UIGridLayout", { CellSize = UDim2.new(if o.narrow then 1 elseif #list > 3 then 1 / 2 else 1 / 3, if o.narrow then 0 else -6, 0, 40), CellPadding = UDim2.fromOffset(6, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i, c in list do
			local one = new("Frame", { Name = "Crown_" .. tostring(c.id), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = z + 1, Parent = row })
			local hue = c.color.core
			local mark = Crowns.emblem(c.id, 30, Color3.fromRGB(hue[1], hue[2], hue[3]))
			mark.AnchorPoint = Vector2.new(0, 0.5)
			mark.Position = UDim2.new(0, 2, 0.5, 0)
			mark.Parent = one
			Kit.raise(mark, z + 2)
			Kit.text({ Name = "Name", Text = c.title, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.text, AutomaticSize = Enum.AutomaticSize.None, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -40, 1, 0), ZIndex = z + 1, Parent = one })
		end
	end)
	return card
end

return ClassGlance
