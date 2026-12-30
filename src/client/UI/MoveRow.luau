--[[
	ONE MOVE IN "YOUR MOVES" (BitLeveling, client). What it does in a plain sentence, all of it; then
	small tags for what it leaves on a foe and what it is for. Every row is as tall as its words, so
	nothing is cut off on a phone.

		local row = MoveRow.new({ parent, ab, col, unlocked, equipped, numbers, slot, why, order, onUse })
		(slot = nil: a phone has no keys, so the button says "Use here")
		MoveRow.read(ab) -> sentence, { tag }        (tests read this too)
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MoveIcon = require(script.Parent:WaitForChild("MoveIcon"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local MoveRow = {}
-- what a move is for (Hunter/SkillKit.JOBS), as a tag anybody understands
MoveRow.JOB = { open = "Gets you in", build = "Fills Focus", spend = "Uses all Focus", control = "Holds them", guard = "Protects", finish = "Ultimate" }
-- (what it leaves on a foe, when its own words don't say so already)
MoveRow.LEAVES = { marked = "Marks them", frozen = "Chills them", soaked = "Soaks them", burning = "Burns them", venomed = "Poisons them", broken = "Breaks guard" }
MoveRow.SHORT = { ["Throws them into the air"] = "Throws them up" }
MoveRow.FOE = { aloft = "airborne", broken = "guard-broken" }
local SAID = { marked = "mark", frozen = "chill", soaked = "soak", burning = "burn", venomed = "poison", broken = "guard" }

local kit: any = nil
local function skillKit(): any
	if not kit then
		kit = require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.SkillKit)
	end
	return kit
end

-- the sentence, and the tags: a description's own short endings ("Stuns.", "Knocks them back.") are
-- tags, whatever is longer stays in the sentence
function MoveRow.read(ab: any): (string, { string })
	local S = skillKit()
	local say, tags = {}, { MoveRow.JOB[S.jobOf(ab)] }
	local first = true
	-- (a full stop ends a sentence only before a space: "1.5 seconds" stays whole)
	for _, part in string.split((string.gsub(tostring(ab.desc or ""), "([%.!%?])%s+", "%1\n")), "\n") do
		local s = string.match(part, "^%s*(.-)%s*$") or ""
		local _, spaces = string.gsub(s, "%s+", "")
		if s ~= "" then
			local bare = (string.gsub(s, "[%.!%?]+$", ""))
			if first or (spaces >= 3 and not MoveRow.SHORT[bare]) then
				table.insert(say, s)
			else
				table.insert(tags, MoveRow.SHORT[bare] or bare)
			end
			first = false
		end
	end
	local up = S.setsUp(ab)
	if up and MoveRow.LEAVES[up] and not string.find(string.lower(tostring(ab.desc)), SAID[up], 1, true) then
		table.insert(tags, MoveRow.LEAVES[up])
	end
	local pays, seen = {}, {}
	for _, c in S.paysOff(ab) do
		local n = MoveRow.FOE[c.needs] or string.lower(S.STATES[c.needs].name)
		if not seen[n] and #pays < 2 then
			seen[n] = true
			table.insert(pays, n)
		end
	end
	if #pays > 0 then
		table.insert(tags, "Best on " .. table.concat(pays, " or ") .. " foes")
	end
	return table.concat(say, " "), tags
end

function MoveRow.new(o: any): Frame
	local ab, col = o.ab, o.col
	local Z = o.zIndex or 22
	local lit = if o.unlocked then col else C.faint
	local wide = Kit.sizeOf(o.parent).X >= 560
	local row = new("Frame", {
		Name = "Move_" .. ab.id, LayoutOrder = o.order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = Z, Parent = o.parent,
	}, {
		Kit.corner(8),
		new("UIStroke", { Color = if o.equipped then col:Lerp(C.text, 0.2) else C.strokeHi, Transparency = if o.equipped then 0.2 else 0.88 }),
		new("UIGradient", { Color = ColorSequence.new(C.panelHi:Lerp(lit, if o.equipped then 0.3 elseif o.unlocked then 0.16 else 0.02), C.panelHi:Lerp(C.panel, 0.3)) }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }),
		Kit.list(6),
	})
	-- its mark on a plate of its element's colour with its rank's letter, its name, its numbers
	-- (a narrow screen: the numbers have a line of their own, whole)
	local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 1, ZIndex = Z, Parent = row })
	local plate = new("Frame", { Name = "Plate", Size = UDim2.fromOffset(48, 48), BackgroundColor3 = C.panelLo:Lerp(lit, 0.22), BorderSizePixel = 0, ZIndex = Z + 1, Parent = top }, { Kit.corner(8), new("UIStroke", { Color = lit, Transparency = 0.45 }) })
	local icon = MoveIcon.make(ab.shape, 30, if o.unlocked then col:Lerp(C.text, 0.35) else C.faint, ab.kind)
	icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, 2, 0.5, 2)
	icon.Parent = plate
	Kit.raise(icon, Z + 2)
	new("TextLabel", { Name = "Rank", Position = UDim2.fromOffset(3, 1), Size = UDim2.fromOffset(16, 15), BackgroundTransparency = 1, Text = o.letter or "", TextColor3 = lit:Lerp(C.text, 0.5), FontFace = F.display, TextSize = 12, ZIndex = Z + 3, Parent = plate })
	new("TextLabel", { Name = "Name", Position = UDim2.fromOffset(60, if wide then 2 else 12), Size = UDim2.new(1, -172, 0, 24), BackgroundTransparency = 1, Text = ab.name, TextColor3 = if o.unlocked then C.text else C.sub, FontFace = F.title, TextSize = 17, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 1, Parent = top })
	new("TextLabel", { Name = "Numbers", LayoutOrder = 2, Position = UDim2.fromOffset(60, 26), Size = if wide then UDim2.new(1, -172, 0, 18) else UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = o.numbers, TextColor3 = lit:Lerp(C.text, 0.4), FontFace = F.uiBold, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 1, Parent = if wide then top else row })
	if o.unlocked then
		local b = Kit.button({ name = "Use", text = if o.equipped then "In use" elseif o.slot then "Use on " .. o.slot else "Use here", plain = true, style = if o.equipped then "secondary" else "primary", enabled = not o.equipped, textSize = 14, anchor = Vector2.new(1, 0.5), position = UDim2.new(1, 0, 0.5, 0), size = UDim2.fromOffset(98, 44), zIndex = Z + 1, parent = top, onClick = o.onUse })
		b.Parent = top
	else
		new("TextLabel", { Name = "Why", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(104, 48), BackgroundTransparency = 1, Text = o.why or "Locked", TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = Z + 1, Parent = top })
	end
	local say, tags = MoveRow.read(ab)
	local inset = if wide then 60 else 0
	new("TextLabel", { Name = "What", LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = say, TextColor3 = if o.unlocked then C.text else C.sub, FontFace = F.uiMedium, TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 1, Parent = row }, { new("UIPadding", { PaddingLeft = UDim.new(0, inset) }) })
	local line = new("Frame", { Name = "Tags", LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = Z, Parent = row }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingLeft = UDim.new(0, inset) }),
	})
	for i, t in tags do
		if i > 4 then
			break
		end
		new("TextLabel", { Name = "Tag", LayoutOrder = i, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.panelLo:Lerp(lit, if i == 1 then 0.24 else 0.08), BorderSizePixel = 0, Text = t, TextColor3 = if i == 1 then lit:Lerp(C.text, 0.6) else C.sub, FontFace = F.uiMedium, TextSize = 12, ZIndex = Z + 1, Parent = line }, { Kit.corner(5), new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })
	end
	return row
end

return MoveRow
