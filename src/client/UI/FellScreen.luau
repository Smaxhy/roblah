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

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local FellScreen = {}

FellScreen.LINES = {
	title = "YOU DIED",
	sub = "THIS LIFE IS OVER",
	city = "You fell in a fight in the city. One life is one life: a fall in a fight ends it.",
	dungeon = "You fell inside the Gate, and nobody got you out. One life is one life: this one ends here.",
	lostHead = "LEFT BEHIND",
	lost = "This life's money, rank, level, gear and people.",
	keptHead = "CARRIES ON",
	kept = "Your family name and its renown, your perks, your outfits, and any legendary weapon (in the family vault).",
	next = "Next: how this life is remembered.",
	koTitle = "KNOCKED OUT",
	koSub = "NOT A DEATH",
	koLine = "You blacked out in the street and woke up at the clinic.",
	koWhy = "No monster did this, so the life goes on. A fall in a fight is different: that ends the life.",
	koNext = "Back on your feet in a moment.",
}

local current: ScreenGui? = nil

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
	Layers.clear() -- (nothing else over it, and nothing left behind it)
	local shade = new("Frame", { Name = "Shade", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Active = true, Parent = gui })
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
	if ko then
		line("Title", L.koTitle, F.display, 42, C.accentHi, 1)
		line("Sub", L.koSub, F.uiBold, 15, C.sub, 2)
		line("What", if type(o.line) == "string" and o.line ~= "" then o.line else L.koLine, F.uiMedium, 18, C.text, 3)
		line("Why", L.koWhy, F.ui, 15, C.sub, 4)
		line("Next", L.koNext, F.uiMedium, 14, C.accentHi, 5)
	else
		line("Title", L.title, F.display, 46, C.crimsonHi, 1)
		line("Sub", L.sub, F.uiBold, 15, C.crimsonHi, 2)
		if who then
			line("Who", who, F.uiMedium, 16, C.text, 3)
		end
		line("Cause", if type(o.cause) == "string" and o.cause ~= "" then o.cause .. "." else "", F.uiMedium, 16, C.sub, 4)
		line("What", if o.where == "dungeon" then L.dungeon else L.city, F.uiMedium, 17, C.text, 5)
		-- what this costs, and what doesn't go: two plain boxes
		local function panel(name: string, head: string, body: string, color: Color3, order: number)
			local p = new("Frame", {
				Name = name,
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = order,
				Parent = box,
			}, {
				Kit.corner(8),
				Kit.padding(8, 12, 8, 12),
				new("UIListLayout", { Padding = UDim.new(0, 2), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			line(name .. "Head", head, F.uiBold, 13, color, 1, p)
			line(name .. "Text", body, F.ui, 15, C.text, 2, p)
			table.insert(panels, p)
		end
		panel("Lost", L.lostHead, L.lost, C.crimsonHi, 6)
		panel("Kept", L.keptHead, L.kept, C.accentHi, 7)
		line("Next", L.next, F.uiMedium, 14, C.accentHi, 8)
	end
	gui.Parent = parent
	pcall(Motion.sound, if ko then "hurt" else "death")
	-- (a dark screen: nothing behind it reads through the words)
	Kit.tween(shade, 0.6, { BackgroundTransparency = 0 })
	for _, p in panels do
		Kit.tween(p, 0.6, { BackgroundTransparency = 0.9 })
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
