--[[
	WHO WALKS WITH A GRAVECALLER, IN ONE SMALL LINE (BitLeveling, client; client/Raised): RAISED, a mark for
	each that can be up, the first great one's name with its health (and how many more there are), the MP they ask each second, and the key that
	calls them or sends them back (on touch a button of its own: CombatHud setHost). One line over the
	Monarch's own widget (UI/ReignHud); on touch under your own bars.

		RaisedHud.set(hud, v)    v: { n, max, near, great = { name, hp 0..1, back?, more? }?, fresh?, mp?, up?, away?, tired?, kept? } or false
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
	at = { hud = hud, max = v.max, pips = {}, label = word("Label", "RAISED", 1, C.sub) }
	local row = new("Frame", { Name = "Pips", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 14), LayoutOrder = 2, Parent = frame }, { Kit.list(3, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
	for i = 1, v.max do
		at.pips[i] = new("Frame", { Name = "Pip" .. i, BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.fromOffset(7, 14), LayoutOrder = i, Parent = row }, { Kit.stroke(C.stroke, 1) })
	end
	at.name = word("Great", "", 3, Theme.tint.gold)
	at.name.TextTruncate = Enum.TextTruncate.AtEnd
	at.hold = new("Frame", { Name = "Hold", BackgroundTransparency = 1, Size = UDim2.fromOffset(if touch then 44 else 74, 7), LayoutOrder = 4, Parent = frame })
	at.bar = Kit.bar({ parent = at.hold, height = 7, color = Theme.tint.gold, value = 1 })
	-- (on a phone right after the squares: the name may be cut, the number may not)
	at.mp = word("Asks", "", if touch then 2 else 5, C.accentHi)
	if touch then
		row.LayoutOrder = 1
		at.label.LayoutOrder = 0
	end
	if not touch then
		at.key = new("TextLabel", { Name = "Key", BackgroundColor3 = C.shade, BackgroundTransparency = 0.1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(18, 18), FontFace = F.title, TextSize = 12, TextColor3 = C.text, LayoutOrder = 6, Parent = frame }, { Kit.corner(Theme.radius.tag), Kit.padding(0, 5, 0, 5), Kit.stroke(JADE, 1, 0.3) })
		at.what = word("What", "CALL", 7, C.sub)
		-- (the owner: "where do i equip the monsters": the way into UI/Barrow, always there for a Gravecaller)
		at.open = new("TextButton", { Name = "Lineup", BackgroundColor3 = C.accent, BackgroundTransparency = 0.1, BorderSizePixel = 0, AutoButtonColor = false, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(60, 20), FontFace = F.title, TextSize = 13, TextColor3 = C.text, Text = "LINEUP", LayoutOrder = 8, Parent = frame }, { Kit.corner(Theme.radius.tag), Kit.padding(0, 8, 0, 8) })
		at.open.Activated:Connect(function()
			if RaisedHud.open then
				RaisedHud.open()
			end
		end)
	end
end

function RaisedHud.set(hud: any, v: any)
	-- (nothing raised and nothing to raise: on touch no line; else only the way to the lineup)
	local some = v and (v.n > 0 or v.great ~= nil)
	if hud and hud.setHost then
		hud:setHost(if not some then nil elseif v.up then "back" else "call")
	end
	if not v or not hud or not hud.root or (hud.touch and not some and (v.near or 0) == 0) then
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
		-- (bright: up. Dim: under the ground, sent back or out of MP)
		p.BackgroundColor3 = if i <= v.n then (if v.up and i <= v.n - (v.tired or 0) then JADE else JADE:Lerp(C.panelLo, 0.6)) else C.panelLo
	end
	at.label.Text = if some and not v.up and v.away then "RESTING" elseif v.tired then "LOW MP" else "RAISED"
	at.mp.Visible = (v.mp or 0) > 0
	at.mp.Text = string.format("-%s MP/S", if (v.mp or 0) >= 10 then tostring(math.floor(v.mp + 0.5)) else tostring(v.mp or 0))
	if at.key then
		at.key.Visible, at.what.Visible = some == true, some == true
		at.key.Text = if hud.input == "pad" then "LT + L3" else (RaisedHud.key and RaisedHud.key("host") or "1")
		at.what.Text = if v.up then "SEND BACK" else "CALL"
		local k = if hud.input == "pad" then "" else (RaisedHud.key and RaisedHud.key("barrow") or "2")
		at.open.Text = if k == "" then "LINEUP" else k .. "  LINEUP"
	end
	local g = v.great
	local name = if g then tostring(g.name) else ""
	-- (a long name in a narrow place: its first word)
	if #name > 18 then
		name = string.match(name, "^[^,]+") or name
	end
	if hud.touch and #name > 11 then
		name = string.match(name, "^%S+ %S+") or name
	end
	at.name.Text = if g and g.back then string.format(if hud.touch then "%s %d s" else "%s, back in %d", name, g.back) else name
	if g and (g.more or 0) > 0 then
		at.name.Text ..= " +" .. g.more
	end
	at.hold.Visible = g ~= nil and g.back == nil
	if g then
		at.bar.set(g.hp or 0, true)
	end
end
return RaisedHud
