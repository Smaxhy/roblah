--[[
	YOU FELL (BitLeveling: the live city, and the Gates walked into). A fall in a fight ends the
	life: one life is one life. For a few seconds, over the city, before the life's own end plays
	(its last scene, its fate, the record, BEGIN A NEW LIFE), this says what happened and what it
	means. Nothing of the fall itself is shown: a dark screen and plain words.

		FellScreen.show(parent, { cause?, where = "city" | "dungeon", hold? })
			-> the ScreenGui (gone by itself after `hold` seconds, 4.5 by default)
		FellScreen.LINES        the words it says (tests read them)

	The server (server/HunterLive: `fell`) sends { fx = "fell" } as the life ends, then takes the
	Hunter out of the city after the same few seconds and sends the life's end.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local FellScreen = {}

FellScreen.LINES = {
	city = "You fell in the fight. One life is one life: this one ends here.",
	dungeon = "You fell inside the Gate, and nobody got you out. This life ends here.",
	carry = "Your family name, your Mana and everything you unlocked carry on to your next life.",
	next = "Next: how this life is remembered.",
}

local current: ScreenGui? = nil

function FellScreen.show(parent: Instance, d: any?): ScreenGui
	local o = d or {}
	if current then
		pcall(function()
			(current :: ScreenGui):Destroy()
		end)
	end
	local hold = tonumber(o.hold) or 4.5
	-- (not "LifeSim...": walking hides those, and this is shown while you walk)
	local gui = new("ScreenGui", { Name = "HunterFell", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 80, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	current = gui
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
		new("UIListLayout", { Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local function line(name: string, text: string, font: any, size: number, color: Color3, order: number): TextLabel
		return new("TextLabel", {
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
			Parent = box,
		})
	end
	local labels = {
		line("Title", "YOU FELL", F.display, 46, C.crimsonHi, 1),
		line("Cause", if type(o.cause) == "string" and o.cause ~= "" then o.cause else "", F.uiMedium, 16, C.sub, 2),
		line("What", if o.where == "dungeon" then FellScreen.LINES.dungeon else FellScreen.LINES.city, F.uiMedium, 18, C.text, 3),
		line("Carry", FellScreen.LINES.carry, F.ui, 15, C.sub, 4),
		line("Next", FellScreen.LINES.next, F.uiMedium, 14, C.accentHi, 5),
	}
	gui.Parent = parent
	pcall(Motion.sound, "death")
	Kit.tween(shade, 0.6, { BackgroundTransparency = 0.2 })
	for i, l in labels do
		task.delay(0.15 + i * 0.25, function()
			if l.Parent then
				Kit.tween(l, 0.4, { TextTransparency = 0 })
			end
		end)
	end
	task.delay(math.max(0.5, hold - 0.4), function()
		if gui.Parent then
			Kit.tween(shade, 0.4, { BackgroundTransparency = 1 })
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
