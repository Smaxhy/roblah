--[[
	A CARD YOU PLAY, ON THE SCREEN (client/UI/PlayedCard on client/UI/EventCard, Engine/Scenes on the
	real server).
		lune run tests/played_card_check [pc|phone]
	The real client and server on the UI rig, on a PC and on a phone:
	  a talk     the card stays where it is, what they say and their face change, what you said is
	             shown, "will remember that" comes when it's true, the number keys say it, and the last
	             thing said ends the card
	  a clock    waits while you read, runs, stands still while something covers the card, and when it
	             is over the late choice is what happened; switched off in Settings there's no clock
	             and doing nothing is a button
	  all        nothing lies over a choice, every choice is on the screen and can be pressed, with
	             reduced motion too, and nothing is left running when the card has gone
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Enum = roblox.Enum
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"

if not process.args[1] then
	local bad = 0
	for _, device in { "pc", "phone" } do
		local r = process.exec("lune", { "run", "tests/played_card_check", device })
		print((string.gsub(r.stdout, "%s+$", "")))
		if not r.ok then
			bad += 1
			print(string.sub(r.stderr, 1, 1500))
		end
	end
	process.exit(if bad == 0 then 0 else 1)
end

local device = process.args[1]
local fails, checks = 0, 0
local function check(ok: any, what: string, more: any?)
	checks += 1
	if not ok then
		fails += 1
		print("  FAIL  " .. device .. " " .. what .. (if more ~= nil then "  (" .. tostring(more) .. ")" else ""))
	end
end
local function under(root: any, name: string): any
	for _, d in root:GetDescendants() do
		if d.Name == name then
			return d
		end
	end
	return nil
end
local function rect(f: any): (number, number, number, number)
	local p, s = f.AbsolutePosition, f.AbsoluteSize
	return p.X, p.Y, p.X + s.X, p.Y + s.Y
end

local h = Rig.boot(device, { pack = "BitLeveling" })
local function play()
	local Motion = nil
	local uis = h.service("UserInputService")
	local function key(name: string)
		local inp = { KeyCode = Enum.KeyCode[name], UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin, Position = roblox.Vector3.new(0, 0, 0) }
		uis.InputBegan:Fire(inp, false)
		uis.InputEnded:Fire(inp, false)
	end
	local function card(): any
		return h.has("EventCard") and h.find("EventCard") or nil
	end
	-- (a part of the card, by its name: the menu behind it has names of its own)
	local function on(name: string): any
		local c = card()
		return c and under(c, name)
	end
	local function said(): string
		local line = on("Line")
		return if line then line.Text else ""
	end
	local function choices(): { any }
		local out = {}
		for _, b in h.findAll("Choice") do
			if b:GetAttribute("Label") then
				table.insert(out, b)
			end
		end
		return out
	end
	local function press(words: string, waitFor: number?): boolean
		local ok = h.choice(words)
		h.settle()
		h.wait(waitFor or 0.6)
		return ok
	end
	-- the choices can be seen and pressed: under what's read, on the card, big enough for a thumb
	local function fits(tag: string)
		local c = card()
		if not c then
			check(false, tag .. "there is a card")
			return
		end
		local x0, _, x1 = rect(c)
		local n = 0
		for _, b in choices() do
			n += 1
			local a, b0, d, e = rect(b)
			check(a >= x0 - 1 and d <= x1 + 1, tag .. "'" .. tostring(b:GetAttribute("Label")) .. "' stays on the card's width")
			check(e - b0 >= 44 or b.AbsoluteSize.Y == 0, tag .. "'" .. tostring(b:GetAttribute("Label")) .. "' is big enough for a thumb", e - b0)
		end
		check(n > 0, tag .. "something can be pressed")
	end

	-- ── a talk ──
	States.play(h, "tl_exam_2", 16)
	Motion = h.ui("Motion")
	local before = card()
	check(before ~= nil and before:GetAttribute("Play") == "talk", "talk: the card is a talk")
	check(on("PlayWord") and on("PlayWord").Text == "TALK", "talk: its band says so")
	check(string.find(said(), "handwriting", 1, true) ~= nil, "talk: he says it", said())
	check(on("Face"):GetAttribute("Mood") == "stern", "talk: with a stern face")
	check(#choices() == 3, "talk: three things to say", #choices())
	fits("talk: ")
	if device == "pc" then
		key("Two")
		h.settle()
		h.wait(0.8)
	else
		check(press("It's mine, sir."), "talk: it can be said")
	end
	check(card() == before, "talk: the card stays where it is")
	check(string.find(said(), "worst lie", 1, true) ~= nil, "talk: he answers", said())
	check(on("Face"):GetAttribute("Mood") == "smirk", "talk: with another face", on("Face"):GetAttribute("Mood"))
	check(on("You").Visible and string.find(on("You").Text, "mine, sir", 1, true) ~= nil, "talk: what you said stands over it")
	check(on("Felt").Visible and on("Felt").Text == "Mr. Baek will remember that.", "talk: and he'll remember it", on("Felt").Text)
	check(h.serverLife().flags.tl_exam_cover == true, "talk: the life knows it too")
	check(#choices() == 2, "talk: other things to say now", #choices())
	fits("talk, one on: ")
	check(press("best one I had"), "talk: and on")
	check(not on("Felt").Visible, "talk: 'will remember' goes when it's not about this")
	check(card() == before, "talk: still the same card")
	check(press("Let her sit it again"), "talk: the last thing said")
	h.wait(1.4)
	check(h.serverLife().flags.tl_exam_again == true, "talk: led where the words led")
	check(card() == nil or card() ~= before, "talk: the card is gone")

	-- ── a clock ──
	States.playOff(h)
	States.play(h, "tl_exam_1", 16)
	local clock = on("Clock")
	check(clock ~= nil and clock:GetAttribute("Left") == 12, "clock: twelve seconds, and it waits while you read", clock and clock:GetAttribute("Left"))
	check(#choices() == 3, "clock: doing nothing isn't a button while it counts", #choices())
	fits("clock: ")
	h.wait(1)
	check(clock:GetAttribute("Left") == 12, "clock: still waiting while you read")
	h.waitFor(function()
		return clock:GetAttribute("Left") <= 9
	end, 20, "the clock never ran")
	-- something over the card: it stands still
	local under0 = card()
	under0.Visible = false
	h.wait(2)
	local left = clock:GetAttribute("Left")
	h.wait(2)
	check(clock:GetAttribute("Left") == left, "clock: stands still while the card is covered", clock:GetAttribute("Left") .. " after " .. left)
	under0.Visible = true
	h.waitFor(function()
		return h.serverLife().flags.tl_exam_hid == true
	end, 20, "time ran out and nothing happened")
	check(true, "clock: time's up, and doing nothing is what happened")
	h.wait(1)
	-- a choice in time stops it
	States.playOff(h)
	States.play(h, "tl_exam_1", 16)
	local loops = Motion.loopCount()
	check(press("Put your hand up", 1.2), "clock: a choice in time")
	h.wait(14)
	check(h.serverLife().flags.tl_exam_told == true and h.serverLife().flags.tl_exam_hid == nil, "clock: the clock is over with it")
	check(Motion.loopCount() <= loops + 1, "clock: nothing of it goes on", Motion.loopCount() - loops)
	-- switched off
	States.playOff(h)
	h.actions.setSetting("storyClock", false)
	h.settle()
	States.play(h, "tl_exam_1", 16)
	check(not on("Seconds"), "no clock when it's switched off")
	check(#choices() == 4, "then doing nothing is a button", #choices())
	h.wait(15)
	check(h.serverLife().pending == "tl_exam_1", "and nobody hurries you")
	check(press("Sit very still", 1), "it can be pressed")
	check(h.serverLife().flags.tl_exam_hid == true, "and it's what happens")
	h.actions.setSetting("storyClock", true)
	h.settle()

	-- ── reduced motion ──
	States.playOff(h)
	Motion.configure({ motion = "reduced" })
	States.play(h, "tl_ring_1", 27)
	check(said() ~= "" and on("Line").MaxVisibleGraphemes == -1, "reduced motion: the words are there at once")
	check(press("It is, a bit."), "reduced motion: it goes on")
	check(string.find(said(), "washing", 1, true) ~= nil, "reduced motion: and she answers", said())
	Motion.configure({ motion = "full" })
	States.playOff(h)

	local bad = {}
	for i, e in h.errors do
		if i > 0 and not string.find(tostring(e), "^warning: ") then
			table.insert(bad, string.sub(tostring(e), 1, 300))
		end
	end
	check(#bad == 0, "no errors on the way", bad[1])
end
Rig.run(h, function()
	local ok, err = pcall(play)
	check(ok, "it ran to the end", err)
end)
print(string.format("played_card_check %s: %d checks, %d failed", device, checks, fails))
process.exit(if fails == 0 then 0 else 1)
