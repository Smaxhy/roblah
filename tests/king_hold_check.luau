--[[
	THE FORM'S SLOT, HELD (client/KingHold, client/UI/FormSlot; what comes of it: tests/king_call_check): a short press
	is the form's, as ever; held for half a second it calls a Monarch, once, and the form stays as it was.
		lune run tests/king_hold_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local env = Stage.new({ device = "phone" })
env.load("UI", "Theme").apply({ style = "hunter" })
local FormSlot = env.load("UI", "FormSlot")
local KingHold = env.load("KingHold")
local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end
local gui = roblox.Instance.new("ScreenGui")
gui.Parent = env.workspace

local who: string? = nil
local forms, calls = 0, 0
local slot: any = nil
local H = KingHold.new({
	who = function()
		return who
	end,
	slot = function()
		return slot
	end,
	press = function()
		forms += 1
	end,
	call = function()
		calls += 1
	end,
})
local function fresh(touch: boolean)
	if slot then
		slot.button:Destroy()
	end
	slot = FormSlot.new(gui, { touch = touch, size = 46, position = roblox.UDim2.new(), color = roblox.Color3.new(1, 0.8, 0.3), press = function()
		forms += 1
	end, hold = H.button })
	forms, calls = 0, 0
end
local function finger(secs: number, off: boolean?)
	env.press(slot.button, "MouseButton1Down")
	env.run(secs)
	if off then
		env.press(slot.button, "MouseLeave")
	else
		env.press(slot.button, "MouseButton1Up")
		env.press(slot.button, "Activated")
	end
	env.run(0.3)
end
local function key(secs: number): boolean
	local down = true
	local took = H.key(function()
		return down
	end)
	env.run(secs)
	down = false
	env.run(0.3)
	return took
end

for _, touch in { true, false } do
	print(if touch then "a thumb" else "a mouse")
	fresh(touch)
	who = nil
	finger(1)
	check(forms == 1 and calls == 0, "nobody to call: however long it's held, it is the form's press", forms .. " " .. calls)
	who = "Marrowen"
	fresh(touch)
	finger(0.12)
	check(forms == 1 and calls == 0, "a short press is the form's, once", forms .. " " .. calls)
	fresh(touch)
	finger(0.8)
	check(forms == 0 and calls == 1, "held: she is called, once, and it is no press", forms .. " " .. calls)
	finger(0.12)
	check(forms == 1 and calls == 1, "and the next short press is the form's again", forms .. " " .. calls)
	fresh(touch)
	finger(0.2, true)
	check(forms == 0 and calls == 0, "slid off it before that: nothing at all", forms .. " " .. calls)
	fresh(touch)
	env.press(slot.button, "MouseButton1Down")
	env.run(0.25)
	local thick = slot.stroke.Thickness
	slot:paint({ share = 0.4, full = false })
	check(slot.holding == true and thick > 3 and slot.stroke.Thickness == thick, "its rim closes in while it's held", thick)
	env.press(slot.button, "MouseLeave")
	env.run(0.2)
	slot:paint({ share = 0.4, full = false })
	check(not slot.holding and slot.stroke.Thickness < 2, "and lets go with the finger", slot.stroke.Thickness)
end
print("a key")
fresh(false)
who = nil
check(key(0.1) == false and forms == 0, "nobody to call: the key isn't touched, client/Movement answers at once")
who = "Corrow"
check(key(0.1) and forms == 1 and calls == 0, "a tap: the form", forms .. " " .. calls)
check(key(0.9) and forms == 1 and calls == 1, "held: he is called", forms .. " " .. calls)
print("the line beside it")
check(H.line(true) == "Hold: call Corrow" and H.line(false) == nil, "only while a boss is up", H.line(true))
who = nil
check(H.line(true) == nil, "and only while there's one to call")
who = "Marrowen"
slot:paint({ share = 0.4, call = H.line(true) })
check(slot.line.Visible and slot.line.Text == "Hold: call Marrowen", "it stands where the form's own line stands", slot.line.Text)
slot:paint({ share = 0.4, on = true, left = 9, line = "Every blow is a crit.", call = H.line(true) })
check(slot.line.Text == "Every blow is a crit.", "and gives way to it", slot.line.Text)
check(#env.errors == 0, "no errors", env.errors[1])
print(if failures == 0 then "king_hold_check: all ok" else string.format("king_hold_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
