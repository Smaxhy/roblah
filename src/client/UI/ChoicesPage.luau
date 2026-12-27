--[[
	WHAT YOUR CHOICES DID (BitLeveling): a short page of a life. How many people are alive because
	of you and how many aren't, how the streets are and why, and the last few choices with what came
	of each. The numbers and the words are Games/BitLeveling/Fallout.luau's (api.view), sent with the
	life (life.loops.choices). Never empty: before the first Gate it says what will be written here.

		ChoicesPage.open(ctx, layer)                   the page (a row in the story tab opens it)
		ChoicesPage.fill(ctx, content, life)           the same, drawn into any list
		ChoicesPage.row(parent, order, life, onClick)  the row: a line of how it stands now
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Format = require(script.Parent:WaitForChild("Format"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local ChoicesPage = {}
ChoicesPage.TITLE = "What your choices did"

local LEVEL = { [0] = C.good, Theme.tint.orange, C.crimsonHi }
local WORD = { [0] = "Calm", "Uneasy", "Chaos" }

local function of(life: any): any?
	local v = life and type(life.loops) == "table" and life.loops.choices
	return if type(v) == "table" then v else nil
end

-- how it stands, in one line: "31 alive because of you, 4 lost. Your city is uneasy."
function ChoicesPage.line(life: any): string
	local v = of(life)
	if not v or v.empty then
		return "Who is alive because of you, and what came of it."
	end
	local s = string.format("%d alive because of you", v.alive or 0) .. (if (v.lost or 0) > 0 then string.format(", %d lost.", v.lost) else ".")
	local here = v.streets and v.streets[1]
	return s .. (if here and (here.level or 0) > 0 then string.format(" %s is %s.", here.name, if here.level == 2 then "in chaos" else "uneasy") else "")
end
function ChoicesPage.row(parent: Instance, order: number, life: any, onClick: () -> ()): GuiObject
	return Kit.row({ name = "Choices", parent = parent, order = order, icon = Emblem.make("act.pen", 22), title = ChoicesPage.TITLE, sub = Format.escape(ChoicesPage.line(life)), open = true, onClick = onClick })
end

function ChoicesPage.fill(ctx: any, content: Instance, life: any)
	for _, c in content:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local v = of(life)
	local order = 0
	local function at(): number
		order += 1
		return order
	end
	if not v then
		Kit.empty(content, "Your life is only just starting. What you choose is written here.", at(), "do")
		return
	end
	local here = (v.streets and v.streets[1]) or { name = "Your city", level = 0 }
	Kit.tiles(content, at(), {
		{ "act.heal", tostring(v.alive or 0), "alive because of you", if (v.alive or 0) > 0 then C.good else nil },
		{ "act.leaf", tostring(v.lost or 0), "died in Gates you let go", nil },
		{ "tab.city", WORD[here.level or 0] or "Calm", here.name, LEVEL[here.level or 0] },
	}, if Kit.sizeOf(content).X >= 520 then 3 else 2)

	Kit.section(content, "The streets", at())
	for _, s in v.streets or {} do
		local sub = Format.escape(s.line or "")
		if s.why and (s.level or 0) > 0 then
			sub ..= " Since " .. Format.escape(s.why) .. " broke."
		end
		Kit.row({ name = "Street", parent = content, order = at(), icon = Emblem.make("tab.city", 20, LEVEL[s.level or 0], LEVEL[s.level or 0]), title = Format.escape(s.name or ""), sub = sub, value = if s.given then "Given up" else WORD[s.level or 0], valueColor = LEVEL[s.level or 0] })
	end

	Kit.section(content, "Your last choices", at())
	if v.empty then
		Kit.empty(content, v.empty, at(), "gate")
		return
	end
	for _, d in v.last or {} do
		local tone = if d.tone == "good" then C.good elseif d.tone == "bad" then C.crimsonHi else C.sub
		local row = new("Frame", { Name = "Choice", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = at(), ZIndex = 3, Parent = content }, { Kit.corner(8), Kit.padding(12, 14, 12, 14), Kit.list(3) })
		new("Frame", { Name = "Edge", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1, ZIndex = 4, Parent = row }, {
			new("Frame", { Name = "Dot", BackgroundColor3 = tone, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(8, 8), ZIndex = 4 }, { Kit.round() }),
			new("TextLabel", { Name = "Age", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -16, 1, 0), Text = "At " .. tostring(d.age or 0), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }),
		})
		Kit.text({ Name = "Did", Text = Format.escape(d.did or ""), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, LayoutOrder = 2, ZIndex = 4, Parent = row })
		Kit.text({ Name = "Came", Text = Format.escape(d.came or ""), FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = 4, Parent = row })
	end
end

function ChoicesPage.open(ctx: any, layer: Instance): any
	local Sheets = require(script.Parent:WaitForChild("Sheets")) :: any
	local sheet = Sheets.open(layer, ChoicesPage.TITLE, nil, { wide = true, maxWidth = 760 })
	ChoicesPage.fill(ctx, sheet.content, ctx.state.life)
	sheet.hug()
	return sheet
end

return ChoicesPage
