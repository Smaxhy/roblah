--[[
	WHO WALKS WITH A GRAVECALLER, IN ONE SMALL LINE (BitLeveling, client; client/Raised): RAISED, a mark for
	each that can be up, and the great one's name with its health. One line over the Monarch's own widget
	(UI/ReignHud); on touch under your own bars. Nothing of it asks to be pressed.

		RaisedHud.set(hud, v)    v: { n, max, near, great = { name, hp 0..1, back? }?, fresh? } or false
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local RaisedHud = {}
local JADE = Theme.tint.green
local frame: any, at: any = nil, nil

local function build(hud: any, v: any)
	if frame then
		frame:Destroy()
	end
	local touch = hud.touch == true
	frame = new("Frame", {
		Name = "Raised", BackgroundTransparency = 1,
		AnchorPoint = if touch then Vector2.zero else Vector2.new(0.5, 1),
		Position = if touch then UDim2.fromOffset(44, (hud.reserveY or 70) + 34) else UDim2.new(0.5, 0, 1, -(hud.m or 12) - 128),
		Size = UDim2.fromOffset(if touch then 230 else 420, 18),
		Parent = if touch then hud.vitals else hud.root,
	}, { Kit.list(7, Enum.FillDirection.Horizontal, if touch then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
	local strip = if touch then nil else hud.strip
	if strip then
		local mine = frame
		local function place()
			if mine.Parent and strip.Parent then
				mine.Position = UDim2.new(0.5, 0, 1, -(hud.m or 12) - (if strip.Visible then 158 else 128))
			end
		end
		place()
		strip:GetPropertyChangedSignal("Visible"):Connect(place)
	end
	local function word(name: string, text: string, order: number, tint: Color3): TextLabel
		return new("TextLabel", { Name = name, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), FontFace = F.title, TextSize = 13, TextColor3 = tint, TextStrokeTransparency = 0.55, Text = text, LayoutOrder = order, Parent = frame })
	end
	word("Label", "RAISED", 1, C.sub)
	at = { hud = hud, max = v.max, pips = {} }
	local row = new("Frame", { Name = "Pips", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 14), LayoutOrder = 2, Parent = frame }, { Kit.list(3, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
	for i = 1, v.max do
		at.pips[i] = new("Frame", { Name = "Pip" .. i, BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.fromOffset(7, 14), LayoutOrder = i, Parent = row }, { Kit.stroke(C.stroke, 1) })
	end
	at.name = word("Great", "", 3, Theme.tint.gold)
	at.name.TextTruncate = Enum.TextTruncate.AtEnd
	at.hold = new("Frame", { Name = "Hold", BackgroundTransparency = 1, Size = UDim2.fromOffset(if touch then 44 else 74, 7), LayoutOrder = 4, Parent = frame })
	at.bar = Kit.bar({ parent = at.hold, height = 7, color = Theme.tint.gold, value = 1 })
end

function RaisedHud.set(hud: any, v: any)
	-- (nothing raised and nothing to raise: no line)
	if not v or not hud or not hud.root or (v.n == 0 and (v.near or 0) == 0 and not v.great) then
		if frame then
			frame:Destroy()
			frame, at = nil, nil
		end
		return
	end
	if not at or not frame.Parent or at.hud ~= hud or at.max ~= v.max then
		build(hud, v)
	end
	for i, p in at.pips do
		p.BackgroundColor3 = if i <= v.n then JADE else C.panelLo
	end
	local g = v.great
	local name = if g then tostring(g.name) else ""
	-- (a long name in a narrow place: its first word)
	if #name > 18 then
		name = string.match(name, "^[^,]+") or name
	end
	at.name.Text = if g and g.back then string.format("%s, back in %d", name, g.back) else name
	at.hold.Visible = g ~= nil and g.back == nil
	if g then
		at.bar.set(g.hp or 0, true)
	end
end
return RaisedHud
