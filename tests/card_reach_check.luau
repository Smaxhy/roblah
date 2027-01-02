--[[
	EVERY CARD CAN BE ANSWERED, on any screen (client/UI/EventCard). A short window: the card is taller than
	it, so it scrolls; MORE BELOW says so, and its last choice comes fully onto the screen and can be pressed.
	A light that breaks never keeps a card away.
		lune run tests/card_reach_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Enum, UDim2 = roblox.Enum, roblox.UDim2
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local fails = 0
local function check(ok: any, what: string)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then
		fails += 1
	end
end
local done = false
local h = Rig.boot({ name = "short", width = 800, height = 400, inset = 58, touch = true, keyboard = false, mouse = false }, { pack = "BitLeveling" })
Rig.run(h, function()
	h.startApp()
	local column = h.wrap(h.realPlayerGui:FindFirstChild("LifeSimModal"):FindFirstChildWhichIsA("Frame"))
	local EventCard, Special = h.ui("EventCard"), h.ui("SpecialCard")
	local function under(root: any, name: string): any
		for _, d in root:GetDescendants() do
			if d.Name == name then
				return d
			end
		end
		return nil
	end
	local function try(what: string, card: any)
		local picked = nil
		EventCard.show(h.ctx, column, card, function(i)
			picked = i
		end)
		-- (the offline engine doesn't say when a card grew: its height is given before it opens)
		local face = under(column, "EventCard")
		face.AutomaticSize = Enum.AutomaticSize.None
		face.Size = UDim2.new(face.Size.X.Scale, face.Size.X.Offset, 0, 900)
		h.wait(4)
		check(face.Position.X.Offset > -1000, what .. ": the card is on the screen")
		local box, more = under(column, "CardScroll"), under(column, "MoreBelow")
		check(box ~= nil and more ~= nil and more.Visible, what .. ": taller than the screen, and MORE BELOW says so")
		if not box then
			return
		end
		check(box.CanvasSize.Y.Offset >= 900 + 72 and box.CanvasSize.Y.Offset < 1100, what .. ": the page reaches past its last button (" .. box.CanvasSize.Y.Offset .. ")")
		h.press(more)
		h.wait(0.6)
		check(box.CanvasPosition.Y + box.AbsoluteSize.Y >= face.AbsoluteSize.Y + 16, what .. ": a press goes to the end")
		check(not more.Visible, what .. ": and MORE BELOW has gone")
		for _, d in face:GetDescendants() do
			if d.Name == "Choice" then
				h.press(d)
				break
			end
		end
		h.wait(1)
		check(picked ~= nil and under(column, "MoreBelow") == nil, what .. ": a choice can be pressed, and nothing stays behind")
	end
	try("story", States.SPECIAL.story)
	try("turn", States.SPECIAL.turn)
	local enter = Special.enter
	Special.enter = function()
		error("broken light")
	end
	try("a broken light", States.SPECIAL.crown)
	Special.enter = function() end
	try("a light that never ends", States.SPECIAL.family)
	Special.enter = enter
	done = true
end)
check(done, "the test ran to its end")
print(if fails == 0 then "card_reach_check: all ok" else fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
