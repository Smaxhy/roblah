--!strict
--[[
	WHEN NOTHING IS BEING SAVED. In Studio a game keeps its players' saves only if its place is published and
	lets Studio at its DataStores. With either missing everything plays as ever, and at Stop all of it is gone:
	a life, a Monarch from the mod menu, the settings. Only the Output window said so. Now the screen does, once
	a visit, with what to do; and the mod menu says it under every press (UI/AdminMenu).
	The server knows which it is (server/init notSaved, in its answer to hello): "publish" | "switch" | "internet".
	In the published game this is never shown.
		SaveNotice.show(parent, why)      SaveNotice.SHORT the mod menu's few words
]]
local SaveNotice = {}

SaveNotice.SHORT = "This place doesn't save: it is gone when you stop."

local TITLE = "NOTHING IS BEING SAVED"
local TEXT: { [string]: { line: string, steps: { string } } } = {
	publish = {
		line = "This place isn't published, and Roblox only saves in a place that is. Play as you like, but all of it is gone when you press Stop. To keep it, press Stop first, then:",
		steps = { "File: Publish to Roblox As. Pick the same game each time you open a new game file", "HOME tab: Game Settings, Security", "Enable Studio Access to API Services: ON, Save", "Play again" },
	},
	switch = {
		line = "Studio isn't allowed at this game's saves. Play as you like, but all of it is gone when you press Stop. To keep it, press Stop first, then:",
		steps = { "HOME tab: Game Settings, Security", "Enable Studio Access to API Services: ON", "Save, then Play again" },
	},
	internet = {
		line = "Roblox's servers can't be reached from this computer, so all of this is gone when you press Stop.",
		steps = { "Look at the internet connection", "Stop, then Play again" },
	},
}
SaveNotice.TEXT = TEXT

local shown = false
function SaveNotice.show(parent: Instance, why: string?): any
	local t = why and TEXT[why]
	if shown or not t then
		return nil
	end
	shown = true
	local Kit = require(script.Parent:WaitForChild("Kit")) :: any
	local Theme = require(script.Parent:WaitForChild("Theme")) :: any
	local C, F = Theme.colors, Theme.fonts
	local gui = Kit.new("ScreenGui", { Name = "SaveNotice", ResetOnSpawn = false, DisplayOrder = 121, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parent })
	local width = math.min(440, Kit.sizeOf(gui).X - 24)
	local card = Kit.new("Frame", {
		Name = "Card", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(width, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.panel, BorderSizePixel = 0, Parent = gui,
	}, { Kit.corner(10), Kit.stroke(C.bad, 1.4, 0.2), Kit.padding(14, 16, 14, 16), Kit.list(8) })
	local function line(name: string, text: string, face: any, size: number, color: Color3, order: number)
		Kit.new("TextLabel", {
			Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = text, FontFace = face, TextSize = size,
			TextColor3 = color, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order, Parent = card,
		})
	end
	line("Title", TITLE, F.title, 18, C.text, 1)
	line("Line", t.line, F.ui, 14, C.sub, 2)
	for i, step in t.steps do
		line("Step_" .. i, i .. ".  " .. step, F.uiBold, 14, C.text, 2 + i)
	end
	Kit.button({ name = "Got", text = "GOT IT", plain = true, style = "primary", textSize = 14, size = UDim2.new(1, 0, 0, 42), order = 9, parent = card, onClick = function()
		gui:Destroy()
	end })
	return gui
end

return SaveNotice
