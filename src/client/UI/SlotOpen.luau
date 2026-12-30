--[[
	A SLOT OPENS (BitLeveling, client): your Gate has just given you the Move, the Power, the Guard or the
	Ultimate (server/HunterLive/DungeonLesson). Its button wears NEW and rings go out from it until it is
	pressed once, or the time is up. The button itself never moves.
	On a phone it wears its name (MOVE): that is what the line calls it, and nothing on the button said so.

		SlotOpen.line(slot, name, stone) -> string           the one line that is said
		                                                     ({E}: UI/CombatHud keyed writes the player's own key)
		SlotOpen.show(hud, slot, secs?, plain?)              hud: UI/CombatHud (its slotUi); plain: rings, no NEW
		SlotOpen.used(slot)                                  it was pressed
		SlotOpen.trying() -> string?                         a stone one stands there to try this slot on: every
		                                                     other lesson waits (UI/FirstTips, UI/StringsHud)
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local C, F = Theme.colors, Theme.fonts
local new = Kit.new
local TweenService = game:GetService("TweenService")

local SlotOpen = {}
local live: { [string]: Frame } = {}

function SlotOpen.line(slot: string, name: string?, stone: boolean?): string
	-- ({E}: your own key, or the button's name on a phone: UI/CombatHud keyed)
	return string.format("{%s} is yours", slot) .. (if name then ": " .. name .. "." else ".") .. (if stone then " Try it on the stone one!" else "")
end
local stone: any = nil
function SlotOpen.trying(): string?
	return if stone and os.clock() < stone.till then stone.slot else nil
end
function SlotOpen.stand(slot: string?)
	stone = if slot then { slot = slot, till = os.clock() + 45 } else nil
end
function SlotOpen.used(slot: string)
	if stone and stone.slot == slot then
		stone.till = math.min(stone.till, os.clock() + 1.5) -- (it falls: a breath)
	end
	local f = live[slot]
	live[slot] = nil
	if f then
		pcall(function()
			f:Destroy()
		end)
	end
end
function SlotOpen.show(hud: any, slot: string, secs: number?, plain: boolean?)
	if plain and live[slot] then
		return -- (it wears its NEW still)
	end
	SlotOpen.used(slot)
	local u = hud and hud.slotUi and hud.slotUi[slot]
	if not u or not u.button or not u.button.Parent then
		return
	end
	local b = u.button
	local round = u.round == true
	local f = new("Frame", { Name = "SlotOpen", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8, Parent = b })
	local called = hud.touch == true and hud.SLOT_NAME and hud.SLOT_NAME[slot] or nil
	local tag = new("TextLabel", {
		Name = "New", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, if round then 2 else -4), Size = UDim2.fromOffset(if called and #called > 5 then 78 else 48, 18),
		BackgroundColor3 = C.accent, BorderSizePixel = 0, Text = called or "NEW", FontFace = F.display, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), ZIndex = 9, Parent = f,
	})
	Kit.corner(Theme.radius.tag).Parent = tag
	tag.Visible = not plain or called ~= nil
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
