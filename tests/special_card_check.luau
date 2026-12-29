--[[
	A CARD THAT MATTERS LOOKS LIKE ONE (client/UI/SpecialCard, put on by client/UI/EventCard).
		lune run tests/special_card_check [pc|phone]
	The real client on the UI rig, on a PC and on a phone. For each kind (story, turn, family, loss,
	wonder, crown) and for a Gate's card that is one too:
	  - it has its roof with its own word, a crest, the line round it and the light on that line;
	  - its light comes first: until then the card isn't on the screen and a key does nothing;
	  - its own sound plays, once;
	  - nothing of its dress lies on a word, a picture or a choice, all of it is on the screen, and
	    every choice can be pressed;
	  - its lights stop when the card is gone;
	  - the same card put back (after the city) comes without the light and without the sound;
	  - with reduced motion it is there at once and nothing on it moves.
	An everyday card has none of it.
]]
local roblox = require("@lune/roblox")
local Enum = roblox.Enum
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"

local fails, checks = 0, 0
local function check(ok: any, what: string)
	checks += 1
	if not ok then
		fails += 1
		print("  FAIL  " .. what)
	end
end
local WORDS = { story = "YOUR STORY", turn = "TURNING POINT", family = "FAMILY", loss = "FAREWELL", wonder = "ONCE IN A LIFE", crown = "THE CROWN", rank = "YOUR RANK", gate = "TURNING POINT" }
local SOUNDS = { story = "cardStory", turn = "cardTurn", family = "cardFamily", loss = "cardLoss", wonder = "cardWonder", crown = "cardCrown", rank = "cardCrown", gate = "cardTurn" }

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

-- (each screen in a process of its own: the client is started once in a process)
local process = require("@lune/process")
if not process.args[1] then
	local bad = 0
	for _, device in { "pc", "phone" } do
		local r = process.exec("lune", { "run", "tests/special_card_check", device })
		print((string.gsub(r.stdout, "%s+$", "")))
		if not r.ok then
			bad += 1
			print(string.sub(r.stderr, 1, 1500))
		end
	end
	process.exit(if bad == 0 then 0 else 1)
end

for _, device in { process.args[1] } do
	local h = Rig.boot(device, { pack = "BitLeveling" })
	Rig.run(h, function()
		h.startApp()
		local Motion, UiSounds = h.ui("Motion"), h.require(h.clientRoot.UiSounds)
		local column = h.wrap(h.realPlayerGui:FindFirstChild("LifeSimModal"):FindFirstChildWhichIsA("Frame"))
		local EventCard = h.ui("EventCard")
		local function heard(name: string): number
			local n = 0
			for _, x in UiSounds.played do
				if x == name then
					n += 1
				end
			end
			return n
		end
		local uis = h.service("UserInputService")
		local function key(name: string)
			local inp = { KeyCode = Enum.KeyCode[name], UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin, Position = roblox.Vector3.new(0, 0, 0) }
			uis.InputBegan:Fire(inp, false)
			uis.InputEnded:Fire(inp, false)
		end
		local function show(card: any, picks: any?): any
			local close = EventCard.show(h.ctx, column, card, function(index)
				if picks then
					table.insert(picks, index)
				end
			end)
			return close
		end

		for kind, word in WORDS do
			local tag = device .. " " .. kind .. ": "
			local loops0, heard0 = Motion.loopCount(), heard(SOUNDS[kind])
			local close = show(States.SPECIAL[kind])
			local card = under(column, "EventCard")
			check(card ~= nil, tag .. "the card is made")
			-- the light comes first
			check(under(column, "SpecialLight") ~= nil, tag .. "its light comes")
			check(card.Position.X.Offset < -3000, tag .. "the card waits while its light comes")
			h.wait(1.6)
			check(under(column, "SpecialLight") == nil, tag .. "the light goes out")
			check(card.Position.X.Offset == 0, tag .. "the card comes")
			check(heard(SOUNDS[kind]) == heard0 + 1, tag .. "its own sound plays once (" .. (heard(SOUNDS[kind]) - heard0) .. ")")
			-- its dress
			local roof, crest, light = under(card, "Roof"), under(card, "Crest"), under(card, "Light")
			check(roof and under(roof, "Kind").Text == word, tag .. "its roof says " .. word)
			check(crest and #crest:GetChildren() > 0, tag .. "a crest stands on it")
			check(light and light:FindFirstChildOfClass("UIStroke") and light:FindFirstChildOfClass("UIStroke"):FindFirstChildOfClass("UIGradient"), tag .. "a light on the line round it")
			check(Motion.loopCount() > loops0, tag .. "the light moves")
			-- the card on the screen, with its roof
			local top = column.AbsolutePosition.Y
			local _, cy = rect(crest)
			check(cy >= top - 0.5, tag .. "the crest is on the screen (" .. math.floor(cy - top) .. ")")
			-- nothing of it lies on what is read or pressed
			local buttons = {}
			for _, d in card:GetDescendants() do
				if d:IsA("GuiButton") and d:GetAttribute("Label") ~= nil then
					table.insert(buttons, d)
				end
			end
			check(#buttons == #States.SPECIAL[kind].choices, tag .. "every choice is there")
			for _, part in under(card, "SpecialLayer"):GetChildren() do
				local solid = part.Name == "Roof" or part.Name == "Crest" or part.Name == "Corner"
				check(solid or part.BackgroundTransparency == 1, tag .. part.Name .. " is only a line")
				-- (everything on the card lies inside the card: what is outside it covers nothing)
				local x0, y0, x1, y1 = rect(card)
				local a, b, c, d = rect(part)
				if part.Name == "Roof" or part.Name == "Crest" then
					check(d <= y0 + 2, tag .. part.Name .. " hangs into the card (" .. math.floor(d - y0) .. " px)")
				elseif part.Name == "Corner" then
					local mx, my = (a + c) / 2, (b + d) / 2
					check((mx < x0 or mx > x1) and (my < y0 or my > y1), tag .. "a corner's mark lies on the card")
				end
			end
			close()
			h.wait(1)
			check(under(column, "EventCard") == nil, tag .. "the card goes")
			check(Motion.loopCount() <= loops0, tag .. "its lights stop with it (" .. Motion.loopCount() .. " of " .. loops0 .. ")")
		end

		-- a key pressed while the light comes answers nothing
		if device == "pc" then
			local picks = {}
			local other = table.clone(States.SPECIAL.turn)
			other.id = "shot_turn_2"
			local close = show(other, picks)
			h.wait(0.1)
			key("One")
			h.wait(0.2)
			check(#picks == 0, "a key pressed before the card is there chooses nothing")
			h.wait(1.4)
			key("One")
			h.wait(1.2)
			check(#picks == 1 and picks[1] == 1, "the same key chooses once it is there (" .. #picks .. ")")
			close()
			h.wait(1)
			-- put back after the city: no light, no sound
			local n = heard("cardTurn")
			local back = show(other)
			check(under(column, "SpecialLight") == nil, "the same card put back comes without its light")
			h.wait(0.6)
			check(under(column, "EventCard").Position.X.Offset == 0, "and it is there")
			check(heard("cardTurn") == n, "and without its sound")
			back()
			h.wait(1)
		end

		-- reduced motion: there at once, and nothing moves
		Motion.configure({ motion = "reduced" })
		local loops0 = Motion.loopCount()
		local still = table.clone(States.SPECIAL.wonder)
		still.id = "shot_still"
		local close = show(still)
		check(under(column, "SpecialLight") == nil, device .. " reduced motion: no light flies in")
		check(under(column, "EventCard").Position.X.Offset == 0, device .. " reduced motion: the card is there at once")
		check(under(column, "Roof") ~= nil and under(column, "Light") ~= nil, device .. " reduced motion: it still looks special")
		check(Motion.loopCount() <= loops0, device .. " reduced motion: nothing on it moves")
		close()
		h.wait(0.5)
		Motion.configure({})

		-- an everyday card
		local plain = table.clone(States.SPECIAL.turn)
		plain.id, plain.special = "shot_plain", nil
		close = show(plain)
		check(under(column, "SpecialLight") == nil and under(column, "SpecialLayer") == nil and under(column, "Wash") == nil, device .. ": an everyday card has none of it")
		check(under(column, "EventCard").Position.X.Offset == 0, device .. ": an everyday card is there at once")
		close()
		h.wait(0.5)
	end, nil, 900)
	for _, e in h.errors do
		if string.sub(e, 1, 9) ~= "warning: " then
			check(false, device .. " error: " .. string.sub(tostring(e), 1, 300))
		end
	end
end

print(string.format("special_card_check (%s): %d checks, %d failed", process.args[1], checks, fails))
process.exit(if fails == 0 then 0 else 1)
