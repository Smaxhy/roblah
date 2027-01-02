--[[
	YOU DIED / KNOCKED OUT (BitLeveling: the live city, and the Gates walked into). Going down out
	there is said plainly, over the city, for a few seconds. Nothing of the fall itself is shown:
	a dark screen and plain words.

	A FALL IN A FIGHT ends the life (one life is one life). The screen says who, how and where,
	that this life is over, what stays behind with it (its money, rank, level, gear and people)
	and what carries on (the family name and its renown, perks, outfits, a legendary weapon in
	the family vault); then the life's own end plays (its last scene, its fate, the record,
	BEGIN A NEW LIFE).

	A KNOCK-OUT (no blow did it: a reset, a fall out of the world) is not a death: you wake at
	the clinic and pay its bill (Engine/HunterWorld.knockedOut), and the screen says so, and
	that a fall in a fight is different.

		FellScreen.show(parent, { kind? = "knockout", cause?, where = "city" | "dungeon", name?,
			age?, bill?, line?, hold? })
			-> the ScreenGui (gone by itself after `hold` seconds: 7 for a death, 4 for a knock-out)
		FellScreen.LINES        the words it says (tests read them)

	The server (server/HunterLive: `fell`, and the character's Died) sends { fx = "fell" } as
	the life ends (or { fx = "fell", kind = "knockout" }), then takes the Hunter out of the city
	after the same few seconds and sends the life's end (or puts them back on their feet).
]]

local Theme = require(script.Parent.Theme)
local Layers = require(script.Parent:WaitForChild("Layers")) :: any -- (one window at a time)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Emblem = require(script.Parent.Emblem)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local FellScreen = {}

FellScreen.LINES = {
	title = "YOU DIED",
	sub = "THIS LIFE IS OVER",
	city = "One life is one life: a fall in a fight ends it.",
	dungeon = "Nobody got you out of the Gate. One life is one life: this one ends here.",
	lostHead = "LEFT BEHIND",
	lost = "This life's money, rank, level, gear and people.",
	keptHead = "CARRIES ON",
	kept = "Your family name and its renown, your perks, your outfits and any legendary weapon.",
	next = "Next: how this life is remembered.",
	koTitle = "KNOCKED OUT",
	koSub = "NOT A DEATH",
	koLine = "You blacked out in the street and woke up at the clinic.",
	koWhy = "No monster did this, so the life goes on. Only a fall in a fight ends it.",
	koNext = "Back on your feet in a moment.",
}

local current: ScreenGui? = nil

local function screenWidth(): number
	local cam = workspace.CurrentCamera
	return if cam then cam.ViewportSize.X else 1280
end

function FellScreen.show(parent: Instance, d: any?): ScreenGui
	local o = d or {}
	if current then
		pcall(function()
			(current :: ScreenGui):Destroy()
		end)
	end
	local ko = o.kind == "knockout"
	local L = FellScreen.LINES
	local hold = tonumber(o.hold) or (if ko then 4 else 7)
	-- (not "LifeSim...": walking hides those, and this is shown while you walk)
	local gui = new("ScreenGui", { Name = "HunterFell", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 80, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	gui:SetAttribute("Kind", if ko then "knockout" else "death")
	current = gui
	-- (it always goes, also when something in it breaks while it is drawn)
	task.delay(hold + 1, function()
		if gui.Parent then
			gui:Destroy()
		end
	end)
	Layers.clear() -- (nothing else over it, and nothing left behind it)
	-- (the game's own night blue, with the color of what happened coming up from below)
	local tone = if ko then C.accent else C.crimson
	local shade = new("Frame", { Name = "Shade", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Active = true, Parent = gui }, {
		new("UIGradient", { Name = "Night", Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.panelLo:Lerp(C.shade, 0.5)), ColorSequenceKeypoint.new(0.55, C.panelLo), ColorSequenceKeypoint.new(1, C.panelLo:Lerp(tone, 0.3)) }) }),
	})
	local box = new("Frame", {
		Name = "Box",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -32, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = shade,
	}, {
		new("UISizeConstraint", { MaxSize = Vector2.new(640, 10000) }),
		new("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local labels: { TextLabel } = {}
	local function line(name: string, text: string, font: any, size: number, color: Color3, order: number, into: Instance?): TextLabel
		local l = new("TextLabel", {
			Name = name,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = text,
			FontFace = font,
			TextSize = size,
			TextWrapped = true,
			TextColor3 = color,
			TextTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Center,
			LayoutOrder = order,
			Parent = into or box,
		})
		table.insert(labels, l)
		return l
	end
	local who = nil
	if type(o.name) == "string" and o.name ~= "" then
		who = o.name .. (if tonumber(o.age) then ", age " .. tostring(math.floor(tonumber(o.age) :: number)) else "")
	end
	local panels: { Frame } = {}
	local drawn: { Instance } = {}
	-- the mark over the words: what this is, before anybody reads
	local markColor = if ko then C.accentHi else C.crimsonHi
	local mark = new("Frame", { Name = "Mark", BackgroundTransparency = 1, Size = UDim2.fromOffset(92, 92), LayoutOrder = 0, Parent = box })
	new("Frame", { Name = "Seal", BackgroundColor3 = C.panelLo:Lerp(tone, 0.35), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60), Rotation = 45, Parent = mark }, { Kit.corner(8), Kit.stroke(markColor, 2, 0.15) })
	local sign = Emblem.make(if ko then "act.hospital" else "misc.skull", 40, markColor, C.text)
	sign.AnchorPoint, sign.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	sign.Parent = mark
	Kit.raise(sign, 3)
	table.insert(drawn, mark)
	-- how long this stays: a thin line that runs out
	local function runOut(order: number)
		local track = new("Frame", { Name = "Track", BackgroundColor3 = C.stroke, BorderSizePixel = 0, Size = UDim2.fromOffset(180, 3), LayoutOrder = order, ClipsDescendants = true, Parent = box }, { Kit.round() })
		table.insert(drawn, track)
		local fill = new("Frame", { Name = "Fill", BackgroundColor3 = markColor, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = track }, { Kit.round() })
		task.defer(function()
			if fill.Parent then
				Kit.tween(fill, hold, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
			end
		end)
	end
	if ko then
		line("Title", L.koTitle, F.display, 42, C.accentHi, 1)
		line("Sub", L.koSub, F.uiBold, 15, C.sub, 2)
		line("What", if type(o.line) == "string" and o.line ~= "" then o.line else L.koLine, F.uiMedium, 18, C.text, 3)
		line("Why", L.koWhy, F.ui, 15, C.sub, 4)
		line("Next", L.koNext, F.uiMedium, 14, C.accentHi, 5)
		runOut(6)
	else
		line("Title", L.title, F.display, 46, C.crimsonHi, 1)
		line("Sub", L.sub, F.uiBold, 15, C.crimsonHi, 2)
		if who then
			line("Who", who, F.uiBold, 18, C.text, 3)
		end
		line("Cause", if type(o.cause) == "string" and o.cause ~= "" then o.cause .. "." else "", F.uiMedium, 16, C.sub, 4)
		line("What", if o.where == "dungeon" then L.dungeon else L.city, F.uiMedium, 17, C.text, 5)
		-- what this costs, and what doesn't go: two cards, side by side where there's room
		local pair = new("Frame", { Name = "Pair", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 6, Parent = box }, {
			Kit.padding(8, 0, 4, 0),
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local wide = screenWidth() >= 600
		local function panel(name: string, head: string, body: string, color: Color3, icon: string, order: number)
			local p = new("Frame", {
				Name = name,
				BackgroundColor3 = C.panel:Lerp(color, 0.1),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = if wide then UDim2.new(0.5, -5, 0, 0) else UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = order,
				Parent = pair,
			}, {
				Kit.corner(8),
			})
			if wide then
				-- (side by side they are one height, whichever has more to say)
				new("UISizeConstraint", { MinSize = Vector2.new(0, 90), Parent = p })
			end
			local edge = Kit.stroke(color, 1, 0.55)
			edge.Parent = p
			table.insert(drawn, edge)
			local e = Emblem.make(icon, 28, color, C.text)
			e.Position = UDim2.fromOffset(14, 14)
			e.Parent = p
			table.insert(drawn, e)
			local words = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -66, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = p }, {
				Kit.padding(12, 0, 12, 0),
				new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			line(name .. "Head", head, F.uiBold, 14, color, 1, words).TextXAlignment = Enum.TextXAlignment.Left
			line(name .. "Text", body, F.ui, 15, C.text, 2, words).TextXAlignment = Enum.TextXAlignment.Left
			table.insert(panels, p)
		end
		panel("Lost", L.lostHead, L.lost, C.crimsonHi, "misc.skull", 1)
		panel("Kept", L.keptHead, L.kept, C.accentHi, "act.house", 2)
		line("Next", L.next, F.uiMedium, 14, C.accentHi, 8)
		runOut(9)
	end
	gui.Parent = parent
	pcall(Motion.sound, if ko then "hurt" else "death")
	-- (a dark screen: nothing behind it reads through the words)
	Kit.tween(shade, 0.6, { BackgroundTransparency = 0 })
	for _, p in panels do
		Kit.tween(p, 0.6, { BackgroundTransparency = 0 })
	end
	for i, l in labels do
		task.delay(0.15 + i * 0.2, function()
			if l.Parent then
				Kit.tween(l, 0.4, { TextTransparency = 0 })
			end
		end)
	end
	task.delay(math.max(0.5, hold - 0.4), function()
		if gui.Parent then
			-- (what is drawn from many pieces goes at once, the words fade)
			for _, e in drawn do
				(e :: any)[if e:IsA("UIStroke") then "Enabled" else "Visible"] = false
			end
			Kit.tween(shade, 0.4, { BackgroundTransparency = 1 })
			for _, p in panels do
				Kit.tween(p, 0.3, { BackgroundTransparency = 1 })
			end
			for _, l in labels do
				Kit.tween(l, 0.3, { TextTransparency = 1 })
			end
		end
	end)
	task.delay(hold + 0.2, function()
		if current == gui then
			current = nil
		end
		gui:Destroy()
	end)
	return gui
end

return FellScreen
