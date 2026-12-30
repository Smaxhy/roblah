--[[
	A SLOT OPENS (BitLeveling, client): your Gate has just given you the Move, the Power, the Guard or the
	Ultimate (server/HunterLive/DungeonLesson). Its button wears NEW and rings go out from it until it is
	pressed once, or the time is up. The button itself never moves.

		SlotOpen.line(slot, name, touch, stone) -> string    the one line that is said
		SlotOpen.show(hud, slot, secs?)                      hud: UI/CombatHud (its slotUi)
		SlotOpen.used(slot)                                  it was pressed
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local C, F = Theme.colors, Theme.fonts
local new = Kit.new
local TweenService = game:GetService("TweenService")

local SlotOpen = {}
local NAME = { E = "MOVE", R = "POWER", T = "GUARD", G = "ULTIMATE" }
local live: { [string]: Frame } = {}

function SlotOpen.line(slot: string, name: string?, touch: boolean?, stone: boolean?): string
	local what = NAME[slot] or slot
	return (if touch then string.format("Your %s button is open", what) else string.format("%s is yours now, your %s", slot, if slot == "E" then "move" else what .. " move"))
		.. (if name then ": " .. name .. "." else ".") .. (if stone then " Try it on the stone one!" else "")
end
function SlotOpen.used(slot: string)
	local f = live[slot]
	live[slot] = nil
	if f then
		pcall(function()
			f:Destroy()
		end)
	end
end
function SlotOpen.show(hud: any, slot: string, secs: number?)
	SlotOpen.used(slot)
	local u = hud and hud.slotUi and hud.slotUi[slot]
	if not u or not u.button or not u.button.Parent then
		return
	end
	local b = u.button
	local round = u.round == true
	local f = new("Frame", { Name = "SlotOpen", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8, Parent = b })
	local tag = new("TextLabel", {
		Name = "New", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, if round then 2 else -4), Size = UDim2.fromOffset(44, 18),
		BackgroundColor3 = C.accent, BorderSizePixel = 0, Text = "NEW", FontFace = F.display, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), ZIndex = 9, Parent = f,
	})
	Kit.corner(Theme.radius.tag).Parent = tag
	live[slot] = f
	local till = os.clock() + (secs or 40)
	task.spawn(function()
		while live[slot] == f and f.Parent and os.clock() < till do
			local ring = new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7, Parent = f })
			new("UICorner", { CornerRadius = if round then UDim.new(1, 0) else Theme.round(8), Parent = ring })
			local edge = new("UIStroke", { Color = C.accentHi, Thickness = 3, Parent = ring })
			TweenService:Create(ring, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1.55, 1.55) }):Play()
			TweenService:Create(edge, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1 }):Play()
			task.wait(1.1)
			ring:Destroy()
		end
		if live[slot] == f then
			SlotOpen.used(slot)
		end
	end)
end

return SlotOpen
