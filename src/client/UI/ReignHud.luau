--[[
	THE ONE SMALL WIDGET OF A MONARCH'S OWN THING (BitLeveling, client; Hunter/Reign.hud). Just over
	the move bar (on touch, under your own bars), in the fight HUD's root:

	  pips   BLADES  | | | | . .     one mark for each, bright when they are all there
	  bar    BARK    ======          how much; the word beside it says what it is doing

		ReignHud.set(hud, v)    v: { id, tier, n, max, word?, hot?, count? } from the server, or false
		ReignHud.taught         { [id] = true }: said once a session, the first time you hold it

	Words are only there when they ask something of you. It says the same with sound off.
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local ReignHud = { taught = {} :: { [string]: boolean } }
local Reign: any = nil
function ReignHud.use(mod: any)
	Reign = mod
end
local function rules(id: string): any
	if not Reign then
		pcall(function()
			Reign = require((game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter:FindFirstChild("Reign") :: any)
		end)
	end
	for _, r in (Reign and Reign.byId) or {} do
		if r.id == id then
			return r
		end
	end
	return nil
end

local frame: any, shown: any = nil, nil
local function build(hud: any, r: any, v: any)
	if frame then
		frame:Destroy()
	end
	local touch = hud.touch == true
	local color = Color3.fromRGB(r.hud.color[1], r.hud.color[2], r.hud.color[3])
	frame = new("Frame", {
		Name = "Reign",
		BackgroundTransparency = 1,
		AnchorPoint = if touch then Vector2.zero else Vector2.new(0.5, 1),
		Position = if touch then UDim2.fromOffset(44, (hud.reserveY or 70) + 15) else UDim2.new(0.5, 0, 1, -(hud.m or 12) - 108),
		Size = UDim2.fromOffset(260, 18),
		Parent = if touch then hud.vitals else hud.root,
	}, { Kit.list(6, Enum.FillDirection.Horizontal, if touch then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
	-- (over the key hints while they are there, over the moves once they are gone)
	local strip = if touch then nil else hud.strip
	if strip then
		local mine = frame
		local function place()
			if mine.Parent and strip.Parent then
				mine.Position = UDim2.new(0.5, 0, 1, -(hud.m or 12) - (if strip.Visible then 138 else 108))
			end
		end
		place()
		strip:GetPropertyChangedSignal("Visible"):Connect(place)
	end
	local function word(name: string, text: string, order: number, tint: Color3): TextLabel
		return new("TextLabel", { Name = name, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), FontFace = F.title, TextSize = 13, TextColor3 = tint, TextStrokeTransparency = 0.55, Text = text, LayoutOrder = order, Parent = frame })
	end
	word("Label", r.hud.label, 1, C.sub)
	shown = { id = v.id, tier = v.tier, max = v.max, color = color, pips = {}, bar = nil, hud = hud }
	if r.hud.kind == "pips" then
		local row = new("Frame", { Name = "Pips", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 14), LayoutOrder = 2, Parent = frame }, { Kit.list(3, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
		for i = 1, v.max do
			shown.pips[i] = new("Frame", { Name = "Pip" .. i, BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.fromOffset(5, 14), LayoutOrder = i, Parent = row }, { Kit.stroke(C.stroke, 1) })
		end
	elseif v.max > 0 then
		local hold = new("Frame", { Name = "Hold", BackgroundTransparency = 1, Size = UDim2.fromOffset(120, 8), LayoutOrder = 2, Parent = frame })
		shown.bar = Kit.bar({ parent = hold, height = 8, color = color, value = 0 })
	end
	shown.word = word("Word", "", 3, color)
end

function ReignHud.set(hud: any, v: any)
	if not v or not hud or not hud.root then
		if frame then
			frame:Destroy()
			frame, shown = nil, nil
		end
		return
	end
	local r = rules(v.id)
	if not r then
		return
	end
	if not shown or not frame.Parent or shown.id ~= v.id or shown.tier ~= v.tier or shown.max ~= v.max or shown.hud ~= hud then
		build(hud, r, v)
	end
	for i, p in shown.pips do
		p.BackgroundColor3 = if i <= v.n then (if v.hot then Color3.new(1, 1, 1) else shown.color) else C.panelLo
	end
	if shown.bar then
		shown.bar.set(v.n / math.max(1, v.max), true)
	end
	shown.word.Text = v.word or ""
	if not ReignHud.taught[v.id] and hud.setNote then
		ReignHud.taught[v.id] = true
		hud:setNote(string.upper(r.name) .. ": " .. table.concat(r.how, " "), 9, shown.color)
	end
end
return ReignHud
