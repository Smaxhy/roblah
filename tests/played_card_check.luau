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
	  look       rings on the things in the picture, all of them in it and none over another; what one
	             tells you, the choice it opens, and no more looks than there's time for
	  hands      a thumb that plays it: held in the band, on the beat, along the line; the server
	             says the same as the screen; "Let it play out" does it without you
	  who first  faces and needs, the first stays on the card, the third is the one you didn't get to
	  street     somebody in the walked city: their card over the walk, what came of it said there, and
	             no other card out there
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

	-- ── looking round ──
	States.playOff(h)
	States.play(h, "tl_lights_1", 6)
	local look = card()
	local spots = h.findAll("Spot")
	check(#spots == 4, "look: a ring on each thing", #spots)
	local bx0, by0, bx1, by1 = rect(on("Scene"))
	for i, b in spots do
		local x0, y0, x1, y1 = rect(b)
		local name = tostring(b:GetAttribute("Label"))
		check(x0 >= bx0 and x1 <= bx1 and y0 >= by0 and y1 <= by1, "look: the ring on '" .. name .. "' is in the picture", string.format("%d..%d in %d..%d, %d..%d in %d..%d", x0, x1, bx0, bx1, y0, y1, by0, by1))
		check(x1 - x0 >= 44, "look: '" .. name .. "' is big enough for a thumb", x1 - x0)
		for j = i + 1, #spots do
			local u0, v0, u1, v1 = rect(spots[j])
			check(x1 <= u0 or u1 <= x0 or y1 <= v0 or v1 <= y0, "look: '" .. name .. "' and '" .. tostring(spots[j]:GetAttribute("Label")) .. "' don't lie on each other")
		end
	end
	local function eyes(): number
		local n = 0
		for _, d in on("Eyes"):GetChildren() do
			if d.Name == "Look" and d.Size.X.Offset > 7 then
				n += 1
			end
		end
		return n
	end
	check(#choices() == 1 and not h.choice("Knock on the wall"), "look: what you haven't found isn't a choice yet", #choices())
	check(eyes() == 2, "look: time for two", eyes())
	States.spot(h, "The wall")
	h.wait(0.6)
	check(card() == look, "look: the card stays where it is")
	check(on("LookTitle").Text == "THE WALL" and string.find(said(), "small crying", 1, true) ~= nil, "look: it tells you", said())
	check(#choices() == 2 and on("FoundTag") ~= nil, "look: and it opens a choice, marked", #choices())
	check(eyes() == 1, "look: time for one more", eyes())
	fits("look: ")
	States.spot(h, "The wall")
	check(eyes() == 1, "look: hearing it again costs nothing", eyes())
	if device == "pc" then
		-- (two choices are 1 and 2; the rings go on from there, from the left)
		key("Three")
		h.settle()
		h.wait(1)
	else
		States.spot(h, "The drawer")
	end
	check(on("LookTitle").Text == "THE DRAWER", "look: the second one", on("LookTitle").Text)
	check(#choices() == 3, "look: both together open another", #choices())
	check(eyes() == 0, "look: the time is up", eyes())
	for _, b in h.findAll("Spot") do
		if b:GetAttribute("Label") == "The clock" then
			h.press(b)
		end
	end
	h.settle()
	h.wait(0.4)
	check(on("LookTitle").Text == "THE DRAWER" and h.serverLife().play.seen.clock == nil, "look: there's no third look")
	check(press("Push the torch", 1.6), "look: the choice you found")
	check(h.serverLife().flags.tl_lights_torch == true, "look: and it happens")

	-- ── your hands ──
	-- (a thumb on the big button, or a finger on the board)
	local function down(b: any)
		States.touch(h, b, "InputBegan")
	end
	local function up(b: any)
		States.touch(h, b, "InputEnded")
	end
	local function over(tag: string): string
		local grade = nil
		h.waitFor(function()
			local box = on("Hands")
			grade = box and box:GetAttribute("Grade") or grade
			return grade ~= nil
		end, 25, tag .. "it never ended")
		h.wait(1.6)
		return grade
	end
	check(h.serverLife().pending == "tl_lights_2" and on("Hands") ~= nil, "beat: the next card is something to do", h.serverLife().pending)
	h.wait(2.5)
	check(on("Hands"):GetAttribute("Grade") == nil and #h.findAll("Beat") > 0, "beat: nothing starts until you do")
	fits("beat: ")
	local b = on("HandsButton")
	down(b)
	up(b)
	local ring = on("Ring")
	for _ = 1, 60 * 14 do
		h.wait(1 / 60)
		if not on("Hands") or on("Hands"):GetAttribute("Grade") then
			break
		end
		for _, d in on("Board"):GetChildren() do
			if d.Name == "Beat" and d.Visible and d.BackgroundTransparency == 0 and math.abs(d.Position.X.Scale - ring.Position.X.Scale) < 0.012 then
				down(b)
				up(b)
				break
			end
		end
	end
	check(over("beat: ") == "good", "beat: on every beat is good")
	local function last(): string
		-- (what the life's log says was chosen)
		local list = h.serverLife().log or {}
		for i = #list, 1, -1 do
			local en = list[i]
			if en.kind == "event" and en.choice then
				return en.choice
			end
		end
		return ""
	end
	check(last() == "She knocked back", "beat: and the server heard the same", last())

	States.playOff(h)
	States.play(h, "tl_drill_2", 16, nil, function(life)
		life.stats.strength = 40
	end)
	b = on("HandsButton")
	down(b)
	local held, was = true, on("Pin").Position.X.Scale
	for _ = 1, 6 * 14 do
		h.wait(1 / 6)
		local box = on("Hands")
		if not box or box:GetAttribute("Grade") then
			break
		end
		-- (a thumb, six times a second: where the mark is, and how fast it's going)
		local at = on("Pin").Position.X.Scale
		local speed = (at - was) * 6
		was = at
		local want = at + speed * 0.2 < on("Zone").Position.X.Scale
		if want ~= held then
			held = want
			if held then
				down(b)
			else
				up(b)
			end
		end
	end
	local grade = over("hold: ")
	check(grade ~= "poor", "hold: a thumb that follows the band holds the door", grade)
	check(last() == (if grade == "good" then "The door held" else "It held, just about"), "hold: and the server says the same", last())

	-- (left alone: it's done without you)
	States.playOff(h)
	States.play(h, "tl_drill_2", 16)
	h.wait(4)
	check(h.serverLife().pending == "tl_drill_2", "hold: it waits for you for as long as you like")
	check(press("Let it play out", 1.6), "hold: or it plays out")
	check(h.serverLife().pending ~= "tl_drill_2", "hold: without you")

	States.playOff(h)
	States.play(h, "tl_sign_1", 15)
	local pad = on("Board")
	local px0, _, px1 = rect(pad)
	local hx0, _, hx1 = rect(on("Hands"))
	check(px0 >= hx0 and px1 <= hx1, "trace: the pad is inside its box", string.format("%d..%d in %d..%d", px0, px1, hx0, hx1))
	local marks = {}
	for _, m in pad:GetChildren() do
		if m.Name == "Mark" then
			table.insert(marks, m)
		end
	end
	local function finger(kind: string, i: number)
		States.touch(h, pad, kind, marks[i].Position.X.Scale, marks[i].Position.Y.Scale)
	end
	finger("InputBegan", 1)
	for i = 2, #marks do
		finger("InputChanged", i)
		h.wait(1 / 60)
	end
	check(over("trace: ") == "good", "trace: along the line is good")
	check(h.serverLife().flags.tl_sign_neat == true, "trace: and the server saw the same line")

	-- ── who first ──
	States.playOff(h)
	States.play(h, "tl_drill_1", 16)
	local first = card()
	check(#choices() == 3 and #h.findAll("Need") == 3, "who first: three people and what they need", #choices())
	fits("who first: ")
	check(press("Ona"), "who first: one of them")
	check(card() == first and on("Been") ~= nil, "who first: she stays on the card, first")
	check(#choices() == 3 and not h.choice("Ona"), "who first: the other two, or only her", #choices())
	check(press("Ilho", 1.6), "who first: and then another")
	local due = nil
	for _, s in h.serverLife().scheduled do
		due = if string.sub(s.event, 1, 9) == "tl_drill_" then s.event else due
	end
	check(due == "tl_drill_tak", "who first: the one you didn't get to is a story for later", due)
	check(h.serverLife().pending == "tl_drill_2", "who first: and it goes on", h.serverLife().pending)

	-- ── a controller ──
	States.playOff(h)
	local real = uis.GetLastInputType
	uis.GetLastInputType = function()
		return Enum.UserInputType.Gamepad1
	end
	States.play(h, "tl_drill_2", 16)
	local gui = h.service("GuiService")
	check(gui.SelectedObject ~= nil and gui.SelectedObject.Name == "HandsButton", "controller: it starts on the thing to do", gui.SelectedObject and gui.SelectedObject.Name)
	local function pad1(kind: string)
		uis[kind]:Fire({ KeyCode = Enum.KeyCode.ButtonA, UserInputType = Enum.UserInputType.Gamepad1, UserInputState = Enum.UserInputState.Begin, Position = roblox.Vector3.new(0, 0, 0) }, true)
	end
	pad1("InputBegan")
	h.wait(0.6)
	pad1("InputEnded")
	h.wait(0.6)
	check(on("Pin").Position.X.Scale ~= 0.35, "controller: A holds it")
	for _, c in choices() do
		check(c.Selectable == false, "controller: the stick can't wander to '" .. tostring(c:GetAttribute("Label")) .. "' while it runs")
	end
	uis.GetLastInputType = real
	over("controller: ")

	-- ── reduced motion ──
	States.playOff(h)
	Motion.configure({ motion = "reduced" })
	States.play(h, "tl_ring_1", 27)
	check(said() ~= "" and on("Line").MaxVisibleGraphemes == -1, "reduced motion: the words are there at once")
	check(press("It is, a bit."), "reduced motion: it goes on")
	check(string.find(said(), "washing", 1, true) ~= nil, "reduced motion: and she answers", said())
	Motion.configure({ motion = "full" })
	States.playOff(h)

	-- ── in the street ── somebody you walked up to in the city (StreetTales): their card over the walk
	States.street(h, "tl_open_1", 34)
	check(h.street.layer[1] == true and card() ~= nil, "street: the card comes up over the walk")
	check(#h.findAll("Spot") == 4, "street: and it can be played there", #h.findAll("Spot"))
	fits("street: ")
	States.spot(h, "stairs")
	check(press("Go in, and call up", 1), "street: it can be answered there")
	check(not card() and h.street.layer[#h.street.layer] == false, "street: then the city has its screen back")
	check(h.street.told ~= nil and h.street.told.title == "Open Since Tuesday" and string.find(h.street.told.text, "There you are", 1, true) ~= nil, "street: and what came of it is said there", h.street.told and h.street.told.text)
	check(h.ui("TalkBox").isOpen(), "street: in a window of the city's own")
	h.press("Answer1")
	h.wait(0.4)
	check(not h.ui("TalkBox").isOpen(), "street: that goes with one press")
	local later = nil
	for _, q in h.serverLife().scheduled do
		later = later or (string.sub(q.event, 1, 8) == "tl_open_" and q.age > 37 and q or nil)
	end
	check(later ~= nil, "street: what you did comes back years from now")
	-- (an everyday card doesn't come out here: it's there when you're home)
	local lit = #h.street.layer
	h.serverLife().pending = "tl_ring_1"
	h.pushLife()
	h.wait(3)
	check(not card() and #h.street.layer == lit, "street: an everyday card waits till you're home")
	-- (home: the city gives the life its screens back, HunterLive.showLife)
	h.require(h.clientRoot.HunterLive).walking = false
	h.realPlayerGui:FindFirstChild("LifeSimModal").Enabled = true
	h.pushLife()
	h.wait(1.6)
	check(card() ~= nil, "street: and there it is")
	States.streetOff(h)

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
