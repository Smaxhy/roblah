--[[
	THE BUTTONS FEEL RIGHT, AND THE YEAR BUTTON IS SAFE TO HOLD.

	Boots the real server and client on the UI rig (tools/ui/rig.luau, on its virtual clock),
	plays a life to the HUD and presses things the way a player would (a pointer's InputBegan,
	MouseButton1Down/Up and Activated; a key's InputBegan/Ended on UserInputService):

	  - every Kit.button: lifts on hover (not under a finger), sinks on a press with a ripple
	    from the press point, comes back on release, lifts with a pad's or a key's focus, says
	    what kind of sound it makes; a disabled one does nothing, a loading one spins and takes
	    no presses; a press while its handler runs is dropped (no double submit); destroyed, it
	    lets go of everything it had (UI/Motion's count goes back down, no loops left)
	  - the HUD's buttons (the year button, the dock) have that motion; nothing idle keeps the
	    shared clock running
	  - the year button: a tap is one year (three quick presses are still one); a hold runs
	    2 or 5 years one at a time and stops at the first card; sliding off cancels; a tap while
	    years pass stops them; DECIDE puts a card that went missing back
	  - Space (and Enter, a pad's X): a year from the life screen, never while a box has the
	    keyboard, a sheet is open or the press was the game's; held, a hold; Esc lets it go
	  - a card: its choices lift; three presses answer once; the rest step back
	  - reduced motion: no loops, ripples, sweeps or rolls (and no shake); the numbers still land
	  - the odometer ends on the right number whichever way it rolls, with nothing left behind

		lune run tests/buttons_check                  pc and phone
		lune run tests/buttons_check -- --device pc   one device

	(The years with no card and the card in the third year are arranged on the server, as
	tools/ui/frames does for its pictures: what is pressed and checked is the real client.)
]]

local process = require("@lune/process")

local args = {}
do
	local i = 1
	local list = process.args
	while i <= #list do
		local a = list[i]
		if string.sub(a, 1, 2) == "--" then
			local key = string.sub(a, 3)
			local value = list[i + 1]
			if value == nil or string.sub(value, 1, 2) == "--" then
				args[key] = true
			else
				args[key] = value
				i += 1
			end
		end
		i += 1
	end
end

-- ── the parent: one child per device ───────────────────────────────────────
if not args.device then
	local failed = {}
	for _, device in { "pc", "phone" } do
		local r = process.exec("lune", { "run", "tests/buttons_check", "--", "--device", device }, { stdio = "inherit" })
		if not r.ok then
			table.insert(failed, device)
		end
	end
	if #failed > 0 then
		print("\nbuttons_check FAILED on: " .. table.concat(failed, ", "))
		process.exit(1)
	end
	print("\nbuttons_check: the buttons answer, and the year button holds safely.")
	return
end

-- ── a child: one device ─────────────────────────────────────────────────────
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local DEVICE = args.device :: string
States.pack = "BitLeveling"

local failures = 0
local function check(cond: any, label: string)
	if cond then
		print("  ok    " .. label)
	else
		print("  FAIL  " .. label)
		failures += 1
	end
end
local function section(name: string)
	print(name)
end
local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 0.01)
end

print(string.format("Buttons check on %s", DEVICE))
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local roblox = h.roblox
local Enum, Vector3, UDim2, Vector2 = roblox.Enum, roblox.Vector3, roblox.UDim2, roblox.Vector2
local TOUCH = h.device.touch == true

-- ── pressing things ──
local function input(kind: string, btn: any, fx: number?, fy: number?): any
	local pos, size = btn.AbsolutePosition, btn.AbsoluteSize
	return {
		UserInputType = Enum.UserInputType[kind],
		UserInputState = Enum.UserInputState.Begin,
		KeyCode = Enum.KeyCode.Unknown,
		Position = Vector3.new(pos.X + size.X * (fx or 0.5), pos.Y + size.Y * (fy or 0.5), 0),
	}
end
local function pointerDown(btn, fx, fy)
	h.fire(btn, "InputBegan", input(if TOUCH then "Touch" else "MouseButton1", btn, fx, fy))
	h.fire(btn, "MouseButton1Down", 0, 0)
end
local function pointerUp(btn, fx, fy, click: boolean?)
	h.fire(btn, "InputEnded", input(if TOUCH then "Touch" else "MouseButton1", btn, fx, fy))
	h.fire(btn, "MouseButton1Up", 0, 0)
	if click ~= false then
		h.fire(btn, "Activated")
		h.fire(btn, "MouseButton1Click")
	end
end
local function key(code: string, down: boolean, processed: boolean?)
	local uis = h.service("UserInputService")
	local inp = {
		UserInputType = if string.sub(code, 1, 6) == "Button" then Enum.UserInputType.Gamepad1 else Enum.UserInputType.Keyboard,
		UserInputState = if down then Enum.UserInputState.Begin else Enum.UserInputState.End,
		KeyCode = Enum.KeyCode[code],
		Position = Vector3.new(0, 0, 0),
	}
	if down then
		uis.InputBegan:Fire(inp, processed == true)
	else
		uis.InputEnded:Fire(inp, processed == true)
	end
end
local function tapKey(code: string, processed: boolean?)
	key(code, true, processed)
	h.wait(0.06)
	key(code, false, processed)
end

-- ── the server, arranged: years with no card in them, or a card in the year you want ──
local baseAdvance = nil
-- an everyday card this life can have now (the bully when it fits; it wants a school-age life)
local function cardFor(sim, life): string?
	local Conditions = h.require(h.sharedRoot.Engine.Conditions)
	local ids = {}
	for id, ev in sim.eventsById do
		local when = ev.when
		if string.sub(id, 1, 3) == "lf_" and type(ev.choices) == "table" and #ev.choices >= 2 and not ev.story and not ev.cutscene
			and not (when and (when.linked or when.linkedRough))
			and (when == nil or Conditions.check(when, life, sim.pack, { noChance = true })) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return if table.find(ids, "lf_bully") then "lf_bully" else ids[1]
end
local function arrange(quiet: number, cardAt: number?)
	local sim = h.S.sim
	baseAdvance = baseAdvance or sim.advance
	local seen = 0
	sim.advance = function(self, life, report)
		if report and report.__counted == nil and life.pending == nil then
			report.__counted = true
			seen += 1
			if cardAt and seen == cardAt then
				life.queue = { h.assert(cardFor(self, life), "no everyday card for this life") }
			elseif seen <= quiet or (cardAt and seen < cardAt) then
				life.queue = {}
			end
		end
		return baseAdvance(self, life, report)
	end
end
local function unarrange()
	if baseAdvance then
		h.S.sim.advance = baseAdvance
	end
end

-- counting the year presses: the app's (what the button calls) and the server's (what arrives)
local counts = { client = 0, server = 0, serverWhilePending = 0, choose = 0 }
local function countCalls()
	local actions = h.actions
	local ageUp = actions.ageUp
	actions.ageUp = function(...)
		counts.client += 1
		return ageUp(...)
	end
	local handlers = h.S.handlers
	local serverAge = handlers.ageUp
	handlers.ageUp = function(player, session, ...)
		counts.server += 1
		local life = session and session.profile and session.profile.Data and session.profile.Data.life
		if life and life.pending then
			counts.serverWhilePending += 1
		end
		return serverAge(player, session, ...)
	end
	local choose = handlers.choose
	handlers.choose = function(...)
		counts.choose += 1
		return choose(...)
	end
end
local function zero()
	counts.client, counts.server, counts.serverWhilePending, counts.choose = 0, 0, 0, 0
end

local function ready()
	h.closeSheets()
	h.clearPending()
	h.settle()
	h.quiet(20)
	h.wait(0.6)
end
local function age(): number
	return h.state.life and h.state.life.age or -1
end
local function waitChain(hud, seconds: number)
	h.waitFor(function()
		return hud.chain == nil and not h.state.busy and not h.state.applying
	end, seconds, "the run of years didn't end")
	h.wait(0.3)
end
local function labelsNamed(root: any, name: string): number
	local n = 0
	for _, d in (h.realOf[root] or root):GetDescendants() do
		if d.Name == name then
			n += 1
		end
	end
	return n
end

local finished = false
local function drive()
	-- ── to the life screen ──
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		local ok, err = pcall(s.run, h)
		pcall(h.dismissDaily)
		if not ok then
			check(false, "state " .. s.name .. ": " .. tostring(err))
		end
		if s.name == "birth" then
			break
		end
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(2)
	if h.has("SkipTutorial") then
		h.press("SkipTutorial")
		h.wait(0.4)
	end
	h.clearPending()
	h.liveYears(2)
	ready()
	countCalls()

	local Motion = h.ui("Motion")
	local Kit = h.ui("Kit")
	local Hud = h.ui("Hud")
	local hud = h.ctx.hud
	check(hud and hud.ageButton, "the HUD and its year button are up")
	local ageBtn = h.assert(h.find("AgeUp"), "no year button on screen")

	-- ── 1. a Kit.button, alone ──
	section("Kit.button")
	local gui = Kit.new("ScreenGui", { Name = "ButtonsCheck", ResetOnSpawn = false, Parent = h.gui })
	local frame = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 200), Size = UDim2.fromOffset(260, 400), Parent = gui })
	local liveBefore = Motion.live
	local loopsBefore = Motion.loopCount()
	local clicks = 0
	local btn, setEnabled, setLoading = Kit.button({ text = "Go", style = "primary", size = UDim2.fromOffset(220, 48), anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(120, 40), onClick = function()
		clicks += 1
	end })
	btn.Parent = frame -- (held by its middle, alone: this one lifts. In a row: below)
	h.wait(0.1)
	check(Motion.live == liveBefore + 1, "a new button is counted (" .. tostring(Motion.live - liveBefore) .. ")")
	local st = Motion.stateOf(btn)
	check(st ~= nil, "it has motion")
	check(st.kind == "confirm", "a primary button sounds a confirm (" .. tostring(st.kind) .. ")")
	check(st.ring == true, "it has the focus ring for a pad or a key")
	-- the kinds of sound, by what the button says and does
	local back = Kit.button({ text = "Back", size = UDim2.fromOffset(100, 40) })
	local danger = Kit.button({ text = "Give up", style = "danger", size = UDim2.fromOffset(100, 40) })
	local plain = Kit.button({ text = "Something", size = UDim2.fromOffset(100, 40) })
	check(Motion.stateOf(back).kind == "back", "BACK sounds back")
	check(Motion.stateOf(danger).kind == "danger", "a danger button sounds danger")
	check(Motion.stateOf(plain).kind == nil, "an everyday button keeps the plain click")
	back:Destroy()
	danger:Destroy()
	plain:Destroy()

	local scale = st.scale
	h.fire(btn, "MouseEnter")
	h.wait(0.3)
	if TOUCH then
		check(not Motion.stateOf(btn).hover and near(scale.Scale, 1), "no hover lift under a finger")
	else
		-- (nothing moves or grows under the mouse: it lights up)
		check(Motion.stateOf(btn).hover and Motion.stateOf(btn).lit ~= nil and near(scale.Scale, 1), string.format("hover lights it, and it keeps its size (%.3f, %s)", scale.Scale, tostring(Motion.stateOf(btn).lit)))
	end
	pointerDown(btn, 0.2, 0.7)
	h.wait(0.1)
	local s2 = Motion.stateOf(btn)
	check(s2.pressed and scale.Scale < 0.99, string.format("a press sinks it (%.3f)", scale.Scale))
	check(s2.ripples == 1, "a ripple comes from the press (" .. tostring(s2.ripples) .. ")")
	local ripple = h.realOf[btn]:FindFirstChild("Ripple", true)
	check(ripple ~= nil and ripple.Position.X.Scale < 0.4, "from where it was pressed (left of the middle)")
	pointerUp(btn, 0.2, 0.7)
	h.wait(0.4)
	check(clicks == 1, "the click runs once (" .. clicks .. ")")
	check(not Motion.stateOf(btn).pressed and scale.Scale > 0.995, string.format("released, it comes back up (%.3f)", scale.Scale))
	h.fire(btn, "MouseLeave")
	h.wait(0.3)
	check(near(scale.Scale, 1), string.format("left, it rests (%.3f)", scale.Scale))
	h.wait(0.4)
	check(h.realOf[btn]:FindFirstChild("Ripple", true) == nil, "the ripple is gone after")
	-- in a row (a list, a grid, a box that fits what it holds) it keeps its size, as Roblox counts
	-- a UIScale there and the neighbours would be pushed ("menu breaks and shifts"): it lights up
	do
		local row = Kit.new("Frame", { Size = UDim2.fromOffset(240, 60), Parent = frame }, { Kit.list(8, Enum.FillDirection.Horizontal) })
		local inRow = Kit.button({ text = "One", size = UDim2.fromOffset(100, 40), anchor = Vector2.new(0.5, 0.5) })
		inRow.Parent = row
		h.fire(inRow, "MouseEnter")
		h.wait(0.3)
		local r = Motion.stateOf(inRow)
		check(near(r.scale.Scale, 1) and (TOUCH or r.lit == "up"), "in a row it keeps its size under the pointer, and lights up")
		pointerDown(inRow)
		h.wait(0.1)
		r = Motion.stateOf(inRow)
		check(near(r.scale.Scale, 1) and r.lit == "down", "pressed there, it darkens and keeps its size")
		pointerUp(inRow)
		h.fire(inRow, "MouseLeave")
		h.wait(0.3)
		check(Motion.stateOf(inRow).lit == nil, "left, the light goes")
		row:Destroy()
	end
	-- focus (a pad's or a key's selection)
	h.fire(btn, "SelectionGained")
	h.wait(0.3)
	check(Motion.stateOf(btn).focused and near(scale.Scale, 1), "focus lights it like a hover, and it keeps its size")
	h.fire(btn, "SelectionLost")
	h.wait(0.3)
	check(not Motion.stateOf(btn).focused and near(scale.Scale, 1), "and lets it go")
	-- a key or a pad's press (Activated, no pointer): the same squash, from the middle
	h.wait(0.5)
	h.fire(btn, "Activated")
	h.wait(0.03)
	check(scale.Scale < 0.99, "a key's press squashes it too")
	h.wait(0.5)
	check(clicks == 2, "and clicks it")
	-- disabled: nothing
	setEnabled(false)
	h.wait(0.1)
	check(h.realOf[btn]:GetAttribute("Disabled") == true, "disabled, it says so (for its sound)")
	pointerDown(btn)
	h.wait(0.1)
	check(near(scale.Scale, 1), "disabled, a press doesn't sink it")
	pointerUp(btn)
	h.wait(0.3)
	check(clicks == 2, "disabled, a press doesn't click it")
	setEnabled(true)
	h.wait(0.1)
	check(h.realOf[btn]:GetAttribute("Disabled") == nil, "enabled again")
	-- one that is off from the start looks off (it was as bright as one you can press)
	do
		local function faceOf(b: any): any
			for _, f in h.realOf[b]:GetDescendants() do
				if f:GetAttribute("Face") then
					return f.BackgroundColor3
				end
			end
			return nil
		end
		local on = Kit.button({ text = "Buy", style = "primary", size = UDim2.fromOffset(200, 44), parent = frame })
		local off = Kit.button({ text = "Buy", style = "primary", enabled = false, size = UDim2.fromOffset(200, 44), parent = frame })
		h.wait(0.2)
		local a, b = faceOf(on), faceOf(off)
		check(a ~= nil and b ~= nil, "a main button has its plate")
		check(a and b and b.B < a.B - 0.1, "a main button that is off from the start is dim")
		on:Destroy()
		off:Destroy()
		-- the X: on a plate of its own, a thumb's size on a phone, and it lights without moving
		local x = Kit.closeButton(frame, function() end)
		h.wait(0.1)
		local ground = h.realOf[x]:FindFirstChild("Ground")
		check(ground ~= nil and ground.BackgroundTransparency < 0.6, "the X stands on a plate, whatever is behind it")
		check(x.AbsoluteSize.Y >= (if TOUCH then 44 else 40), "the X is " .. x.AbsoluteSize.Y .. " px to press")
		x:Destroy()
		h.wait(0.1)
	end
	-- cards: why not yet, longer than its card, keeps inside it (it ran over the next card)
	do
		local host = Kit.new("Frame", { Name = "Cards", Size = UDim2.fromOffset(620, 300), Parent = frame })
		local long = "Needs the Field License, and three clears of the practice Gate first."
		Kit.deals(host, 1, { { id = "a", title = "A job", state = long }, { id = "b", title = "A job", state = "Not yet" }, { id = "c", title = "A job", state = long } }, { cols = 3 })
		h.wait(0.2)
		local seen = 0
		for _, id in { "a", "b", "c" } do
			local card: any = h.realOf[host]:FindFirstChild("Deal_" .. id, true)
			local said: any = card and card:FindFirstChild("State", true)
			if said then
				seen += 1
				local c, t = h.wrap(card), h.wrap(said)
				check(t.AbsolutePosition.X >= c.AbsolutePosition.X - 1 and t.AbsoluteSize.X <= c.AbsoluteSize.X, "card " .. id .. ": why not yet stays inside it", t.AbsoluteSize.X .. " in " .. c.AbsoluteSize.X)
			end
		end
		check(seen == 3, "three cards say why not yet", seen)
		-- a long text gets a card as tall as it needs, and a long name isn't squeezed by its tag
		local prose = string.rep("You opened every drawer it had, and not one of them looked back. ", 4)
		local _, hand = Kit.deals(host, 2, { { id = "long", title = "The One Who Keeps Count", line = prose, tag = { "One in a lifetime", h.ui("Theme").colors.gold }, facts = { { "Lived 2 times" } }, buttons = { { "Go", function() end, "secondary", false, "Far" } } } }, { cols = 2 })
		h.wait(0.2)
		local long = hand.long
		local foot = h.wrap(h.realOf[long.frame]:FindFirstChild("Facts"))
		check(long.line.AbsolutePosition.Y + math.ceil(#prose / (long.line.AbsoluteSize.X / 6.8)) * 13 <= foot.AbsolutePosition.Y + 1, "a long text ends above the card's foot")
		check(h.realOf[long.frame]:FindFirstChild("Tag") == nil and h.realOf[long.frame]:FindFirstChild("Fact2", true) ~= nil, "a tag that would squeeze the name stands with the facts")
		check(long.Far ~= nil and h.realOf[long.Far]:GetAttribute("Disabled") == true, "a card's button has its name, and is off when it is given as off")
		host:Destroy()
		-- a row takes a sign by its name (the taxi's list stayed empty when it was given one)
		local okRow, row = pcall(Kit.row, { parent = frame, title = "Home", icon = "act.house" })
		check(okRow and h.realOf[row] ~= nil and #h.realOf[row]:GetChildren() > 2, "a row takes a sign by its name", tostring(row))
		if okRow then
			check(h.realOf[row]:FindFirstChild("Plate") ~= nil, "a row's sign stands on its plate")
			row:Destroy()
		end
		-- a low button: a thumb's height of it takes the press on a phone, and nothing over its own middle does
		local hit = 0
		local low = Kit.button({ name = "Low", text = "Low", size = UDim2.fromOffset(90, 28), parent = frame, cooldown = 0, onClick = function()
			hit += 1
		end })
		h.wait(0.1)
		local strips = 0
		for _, d in h.realOf[low]:GetDescendants() do
			if d.Name == "Reach" then
				local w = h.wrap(d)
				strips += w.AbsoluteSize.Y
				h.fire(w, "Activated")
				h.wait(0.05)
			end
		end
		check(if DEVICE == "phone" then strips + 28 >= 44 and hit == 2 else strips == 0, "a low button takes a thumb's height of presses on a phone, and only there", strips .. " more, " .. hit .. " presses")
		low:Destroy()
		-- one as wide as its page is 44 high on a phone, whatever height it was given
		local wideOne = Kit.button({ name = "Wide", text = "Wide", size = UDim2.new(1, 0, 0, 38), parent = frame, onClick = function() end })
		h.wait(0.1)
		check(wideOne.AbsoluteSize.Y == (if DEVICE == "phone" then 44 else 38), "a button as wide as its page is 44 high on a phone", tostring(wideOne.AbsoluteSize.Y))
		wideOne:Destroy()
		-- three tiles in two columns: the last one takes its whole row
		local tiles = Kit.tiles(frame, 3, { { "act.heal", "1", "one" }, { "act.heal", "2", "two" }, { "act.heal", "3", "three" } }, 2)
		h.wait(0.1)
		local first, last = h.wrap(h.realOf[tiles]:FindFirstChild("Tile_1")), h.wrap(h.realOf[tiles]:FindFirstChild("Tile_3"))
		check(last.AbsoluteSize.X > first.AbsoluteSize.X * 1.9, "a lone last tile takes its whole row", last.AbsoluteSize.X)
		tiles:Destroy()
		-- the main button of a Hunter's window is the game's blue one, whatever colour it is given
		local main = h.ui("NpcProfile").kit.button(frame, "CHOOSE", h.ui("Theme").colors.gold, function() end, { primary = true, size = UDim2.fromOffset(200, 44) })
		h.wait(0.1)
		local face
		for _, f in h.realOf[main]:GetDescendants() do
			if f:GetAttribute("Face") then
				face = f.BackgroundColor3
			end
		end
		check(face ~= nil and face.B > face.R + 0.2, "a Hunter's main button is blue")
		main:Destroy()
	end
	-- loading: a spinner, and presses wait
	local loopsNow = Motion.loopCount()
	setLoading(true)
	h.wait(0.1)
	check(h.realOf[btn]:FindFirstChild("Spinner", true) ~= nil, "loading shows a spinner")
	check(Motion.loopCount() == loopsNow + 1, "spinning (one loop)")
	h.fire(btn, "Activated")
	h.wait(0.3)
	check(clicks == 2, "a press while it loads does nothing")
	setLoading(false)
	h.wait(0.1)
	check(h.realOf[btn]:FindFirstChild("Spinner", true) == nil and Motion.loopCount() == loopsNow, "loaded: the spinner and its loop are gone")
	-- no double submit: presses while the click is still out are dropped
	local slowCalls = 0
	local slow = Kit.button({ text = "Send", style = "primary", size = UDim2.fromOffset(200, 44), onClick = function()
		slowCalls += 1
		h.vtask.wait(0.6)
	end })
	slow.Parent = frame
	h.wait(0.1)
	for _ = 1, 3 do
		h.fire(slow, "Activated")
		h.wait(0.02)
	end
	h.wait(0.3)
	check(Motion.stateOf(slow).running and h.realOf[slow]:FindFirstChild("Spinner", true) ~= nil, "a slow answer spins the button")
	h.fire(slow, "Activated")
	h.wait(0.6)
	check(slowCalls == 1, "four presses, one submit (" .. slowCalls .. ")")
	check(Motion.stateOf(slow).dropped == 3, "the other three were dropped (" .. tostring(Motion.stateOf(slow).dropped) .. ")")
	check(not Motion.stateOf(slow).running and h.realOf[slow]:FindFirstChild("Spinner", true) == nil, "answered: it lets go")
	h.fire(slow, "Activated")
	h.wait(0.7)
	check(slowCalls == 2, "and the next press goes")
	-- destroyed: everything it had goes with it
	local recBtn, recSlow = Motion.stateOf(btn), Motion.stateOf(slow)
	gui:Destroy()
	h.wait(0.2)
	check(Motion.stateOf(btn) == nil or Motion.stateOf(btn).cleaned, "destroyed, it cleans up")
	check(recBtn ~= nil and recSlow ~= nil, "(both were tracked)")
	check(Motion.live == liveBefore, "the live count is back (" .. tostring(Motion.live - liveBefore) .. ")")
	check(Motion.loopCount() == loopsBefore, "no loops left behind (" .. tostring(Motion.loopCount() - loopsBefore) .. ")")
	check(not Motion.clockRunning(), "the shared clock is stopped while nothing is held")

	-- ── 2. the HUD's buttons ──
	section("the HUD's buttons")
	local missing = {}
	local seen = 0
	for _, d in h.realPlayerGui:GetDescendants() do
		if d:IsA("GuiButton") and h.visible(d) and d:FindFirstChild("Press") and d:FindFirstChild("Press"):IsA("UIScale") then
			seen += 1
			if Motion.stateOf(h.wrap(d)) == nil then
				table.insert(missing, d.Name)
			end
		end
	end
	check(seen >= 1 and #missing == 0, string.format("every Kit button on screen has motion (%d%s)", seen, if #missing > 0 then "; not: " .. table.concat(missing, ", ") else ""))
	check(Motion.stateOf(ageBtn) ~= nil, "the year button has motion")
	local dockNames = if TOUCH then { "Nav_family", "Nav_story", "Nav_you" } else { "Tab_family", "Tab_story", "Tab_you" }
	for _, name in dockNames do
		local b = h.find(name)
		check(b ~= nil and Motion.stateOf(b) ~= nil, name .. " has motion")
	end
	local idleLoops = Motion.stateOf(ageBtn).loops
	check(idleLoops > 0 and idleLoops <= 4, "the year button breathes (its idle loops: " .. tostring(idleLoops) .. ")")
	check(hud.ageButton:FindFirstChild("KeyHint", true) ~= nil, "it carries its key")
	if not TOUCH then
		check(h.realOf[ageBtn]:FindFirstChild("KeyHint", true).Visible, "the key shows on a computer")
	end
	check(not Motion.clockRunning(), "an idle life screen runs no clock")
	check(string.find(hud:previewText(true), "AGE " .. tostring(age() + 1) .. " NEXT", 1, true) ~= nil, "the preview says the age next (" .. hud:previewText(true) .. ")")

	-- ── 3. the year button: a tap ──
	section("a tap")
	arrange(40, nil)
	zero()
	local a0 = age()
	pointerDown(ageBtn, 0.3, 0.6)
	h.wait(0.08)
	check(scale ~= nil and Motion.stateOf(ageBtn).pressed, "it sinks under the press")
	pointerUp(ageBtn, 0.3, 0.6)
	h.settle()
	h.wait(1.2)
	check(age() == a0 + 1, string.format("a tap is one year (%d -> %d)", a0, age()))
	check(counts.client == 1 and counts.server == 1, string.format("one press, one call (%d, %d)", counts.client, counts.server))
	local dial = hud.subDials.age
	check(Motion.odometerText(dial) == tostring(age()), "the age dial lands on " .. tostring(age()) .. " (" .. Motion.odometerText(dial) .. ")")
	check(labelsNamed(dial.frame, "Next") == 0, "nothing left mid-roll")
	if hud.stageAge then
		check(Motion.odometerText(hud.stageAge) == tostring(age()), "and the stage's")
	end
	-- three quick presses are one year
	zero()
	a0 = age()
	for _ = 1, 3 do
		h.fire(ageBtn, "Activated")
	end
	h.settle()
	h.wait(1.0)
	check(age() == a0 + 1 and counts.server == 1, string.format("three quick presses: one year (%d calls, +%d)", counts.server, age() - a0))

	-- ── 4. a hold: the years stop at the card ──
	section("a hold")
	arrange(2, 3)
	zero()
	a0 = age()
	pointerDown(ageBtn, 0.5, 0.5)
	h.wait(0.5)
	check(hud.hold ~= nil and hud.hold.level == 1, "held a moment: still one year")
	check(hud.ageFill.Visible, "the fill shows the hold")
	check(Motion.clockRunning(), "the shared clock runs while it's held")
	h.wait(0.4)
	check(hud.hold and hud.hold.level == 2, "held longer: two years")
	h.wait(0.7)
	check(hud.hold and hud.hold.level == 5, "held to the end: five years")
	check(string.find(hud.ageLabel.Text, "5 YEARS", 1, true) ~= nil, "it says so (" .. hud.ageLabel.Text .. ")")
	pointerUp(ageBtn, 0.5, 0.5) -- (with the Activated a release sends: the hold's, not a tap)
	h.wait(0.2)
	check(hud.chain ~= nil and hud.chain.want == 5, "let go: a run of five starts")
	check(not Motion.clockRunning(), "the hold's clock stopped with it")
	h.wait(0.3)
	check(string.find(hud.ageLabel.Text, "/5", 1, true) ~= nil, "it counts the years (" .. hud.ageLabel.Text .. ")")
	waitChain(hud, 30)
	local last = hud.lastChain or {}
	check(age() == a0 + 3, string.format("three years passed, then the card (%d -> %d)", a0, age()))
	check(last.why == "card" and last.done == 3, "the run stopped at the card (" .. tostring(last.why) .. ", " .. tostring(last.done) .. ")")
	check(h.state.life.pending ~= nil, "the card is waiting")
	check(counts.server == 3 and counts.serverWhilePending == 0, string.format("one call a year, none past the card (%d, %d)", counts.server, counts.serverWhilePending))
	h.wait(0.6)
	check(string.find(hud.ageLabel.Text, "DECIDE", 1, true) ~= nil, "the button says DECIDE (" .. hud.ageLabel.Text .. ")")
	-- DECIDE: a card that went missing comes back
	local ds = h.actions.decisionState()
	if ds.cardOnScreen then
		local card = h.find("EventCard")
		if card then
			h.realOf[card]:Destroy()
		end
		h.wait(0.05)
	end
	check(not h.actions.decisionState().cardOnScreen, "(the card taken off the screen)")
	h.fire(ageBtn, "Activated")
	h.wait(0.5)
	check(h.actions.decisionState().cardOnScreen, "DECIDE puts the card back")
	check(age() == a0 + 3, "and doesn't pass a year")
	unarrange()

	-- ── 5. the card ──
	section("the card")
	local choices = {}
	for _, c in h.findAll("Choice") do
		local real = h.realOf[c]
		if real.TextTransparency < 0.01 and real:GetAttribute("Clash") ~= true then
			table.insert(choices, c)
		end
	end
	check(#choices >= 1, "a choice to press (" .. #choices .. ")")
	if #choices >= 1 then
		local pick = choices[1]
		check(Motion.stateOf(pick) ~= nil, "the choice has motion")
		if not TOUCH then
			h.fire(pick, "MouseEnter")
			h.wait(0.25)
			check(Motion.stateOf(pick).lit == "up" and near(Motion.stateOf(pick).scale.Scale, 1), "a choice lights up under the pointer, and keeps its size")
		end
		zero()
		for _ = 1, 3 do
			h.fire(pick, "Activated")
		end
		h.wait(0.08)
		local dimmed = 0
		for _, c in h.realPlayerGui:GetDescendants() do
			if c.Name == "Dim" and c:IsA("Frame") and c.BackgroundTransparency < 0.9 then
				dimmed += 1
			end
		end
		check(dimmed >= 1, "the others step back (" .. dimmed .. ")")
		h.settle()
		h.wait(0.5)
		check(counts.choose == 1, "three presses, one answer (" .. counts.choose .. ")")
		h.clearPending()
	end

	-- ── 6. a hold: two years, and letting go of it ──
	section("hold for two, cancel, stop")
	ready()
	arrange(40, nil)
	zero()
	a0 = age()
	pointerDown(ageBtn, 0.5, 0.5)
	h.wait(0.85)
	check(hud.hold and hud.hold.level == 2, "held for two")
	pointerUp(ageBtn, 0.5, 0.5)
	waitChain(hud, 20)
	check(age() == a0 + 2 and (hud.lastChain or {}).done == 2, string.format("two years (%d -> %d)", a0, age()))
	-- sliding off cancels
	zero()
	a0 = age()
	pointerDown(ageBtn, 0.5, 0.5)
	h.wait(0.9)
	h.fire(ageBtn, "MouseLeave")
	h.wait(0.05)
	pointerUp(ageBtn, 0.5, 0.5, false) -- (let go off the button: no click)
	h.wait(1.2)
	check(hud.hold == nil and hud.chain == nil, "sliding off lets the hold go")
	check(age() == a0 and counts.client == 0, "and no year passes")
	h.wait(0.4)
	check(not hud.ageFill.Visible, "the fill is put away")
	-- a tap while the years pass stops them
	zero()
	a0 = age()
	pointerDown(ageBtn, 0.5, 0.5)
	h.wait(1.6)
	pointerUp(ageBtn, 0.5, 0.5)
	h.waitFor(function()
		return hud.chain ~= nil and hud.chain.done >= 1
	end, 10, "the run didn't start")
	h.wait(0.45) -- (a press straight after letting go is the release's own)
	check(string.find(hud.ageLabel.Text, "STOP", 1, true) ~= nil or string.find(hud.ageLabel.Text, "/5", 1, true) ~= nil, "the button offers to stop")
	h.fire(ageBtn, "Activated")
	waitChain(hud, 20)
	local stopped = hud.lastChain or {}
	check(stopped.why == "stopped" and stopped.done < 5, "a tap stops the run (" .. tostring(stopped.why) .. " after " .. tostring(stopped.done) .. ")")
	check(age() == a0 + (stopped.done or -1), "the years it passed are the years it counted")
	-- something opened over the HUD while the years pass (the party screen, the Auction House...)
	-- stops them too
	ready()
	a0 = age()
	pointerDown(ageBtn, 0.5, 0.5)
	h.wait(1.6)
	pointerUp(ageBtn, 0.5, 0.5)
	h.waitFor(function()
		return hud.chain ~= nil and hud.chain.done >= 1
	end, 10, "the run didn't start")
	local cover = Kit.new("Frame", { Name = "SomethingOver", Size = UDim2.fromScale(1, 1), Parent = h.wrap(h.realPlayerGui:FindFirstChild("LifeSimParty")) })
	waitChain(hud, 20)
	local over = hud.lastChain or {}
	check(over.why == "overlay" and over.done < 5 and age() == a0 + over.done, "a screen opened over it stops the run (" .. tostring(over.why) .. " after " .. tostring(over.done) .. ")")
	cover:Destroy()

	-- ── 7. the keys ──
	if not TOUCH then
		section("the keys")
		ready()
		zero()
		a0 = age()
		check(h.actions.overlayOpen() == nil, "nothing is over the life screen (" .. tostring(h.actions.overlayOpen()) .. ")")
		tapKey("Space")
		h.settle()
		h.wait(0.8)
		check(age() == a0 + 1, "Space is a year")
		zero()
		a0 = age()
		tapKey("Space", true)
		h.settle()
		h.wait(0.5)
		check(age() == a0 and counts.client == 0, "not when the game took the key")
		local uis = h.service("UserInputService")
		uis.GetFocusedTextBox = function()
			return {}
		end
		tapKey("Space")
		h.settle()
		h.wait(0.5)
		check(age() == a0 and counts.client == 0, "not while a box has the keyboard")
		uis.GetFocusedTextBox = nil
		local Sheets = h.ui("Sheets")
		local fake = function() end
		table.insert(Sheets.stack, fake)
		tapKey("Space")
		h.settle()
		h.wait(0.5)
		check(age() == a0 and counts.client == 0, "not with a sheet open")
		table.remove(Sheets.stack, table.find(Sheets.stack, fake))
		-- Esc is Roblox's own menu (a game cannot stop it): the sheet's close key is Backspace
		local shut = 0
		local fakeClose = function()
			shut += 1
		end
		local L = h.ui("Layers")
		local fakeFrame = h.ui("Kit").new("Frame", { Name = "FakeSheet", Size = UDim2.fromOffset(300, 300), Parent = h.gui:FindFirstChildWhichIsA("ScreenGui") })
		local fakeOn = L.open(fakeFrame, { close = fakeClose })
		tapKey("Escape")
		h.settle()
		check(shut == 0, "Esc leaves the sheet alone (Roblox's menu has that key)")
		tapKey("Backspace")
		h.settle()
		check(shut == 1, "Backspace closes the sheet on top")
		uis.GetFocusedTextBox = function()
			return {}
		end
		tapKey("Backspace")
		h.settle()
		check(shut == 1, "not Backspace while a box has the keyboard")
		uis.GetFocusedTextBox = nil
		fakeOn.drop()
		fakeFrame:Destroy()
		-- the Auction House (a whole-screen window of its own, not a sheet)
		h.actions.openAuctionHouse()
		h.settle()
		h.wait(0.3)
		local auctionUp = h.ui("AuctionUI").isOpen()
		tapKey("Space")
		h.settle()
		h.wait(0.5)
		check(auctionUp and age() == a0 and counts.client == 0, string.format("not with the Auction House open (open %s, +%d, over: %s)", tostring(auctionUp), age() - a0, tostring(h.actions.overlayOpen())))
		h.ui("AuctionUI").close()
		h.wait(0.2)
		check(h.actions.overlayOpen() == nil, "closed, nothing is over the life screen again (" .. tostring(h.actions.overlayOpen()) .. ")")
		local gs = h.service("GuiService")
		gs.SelectedObject = h.realOf[ageBtn]
		tapKey("Return")
		h.settle()
		h.wait(0.5)
		check(age() == a0, "Enter presses the selected button, not the year")
		gs.SelectedObject = nil
		tapKey("Return")
		h.settle()
		h.wait(0.8)
		check(age() == a0 + 1, "Enter is a year when nothing is selected")
		zero()
		a0 = age()
		tapKey("ButtonX")
		h.settle()
		h.wait(0.8)
		check(age() == a0 + 1, "a pad's X is a year")
		-- held: a hold, and Esc lets it go
		zero()
		a0 = age()
		key("Space", true)
		h.wait(0.9)
		check(hud.hold and hud.hold.source == "key" and hud.hold.level == 2, "Space held: the hold")
		key("Escape", true)
		h.wait(0.05)
		key("Space", false)
		h.wait(1.0)
		check(age() == a0 and hud.chain == nil, "Esc lets it go: no years")
		key("Space", true)
		h.wait(0.9)
		key("Space", false)
		waitChain(hud, 20)
		check(age() == a0 + 2, "Space held for two: two years")
	end
	unarrange()

	-- ── 8. reduced motion ──
	section("reduced motion")
	ready()
	arrange(40, nil)
	h.actions.setSetting("motion", "reduced")
	h.settle()
	h.wait(0.2)
	check(Motion.level == "reduced", "the setting reaches the motion")
	check(Motion.stateOf(ageBtn).loops == 0, "the year button stops breathing")
	check(Motion.loopCount() == 0, "no idle loops anywhere (" .. Motion.loopCount() .. ")")
	local ripples = Motion.stateOf(ageBtn).ripples
	zero()
	a0 = age()
	pointerDown(ageBtn, 0.3, 0.5)
	h.wait(0.05)
	pointerUp(ageBtn, 0.3, 0.5)
	h.settle()
	h.wait(0.05)
	check(Motion.stateOf(ageBtn).ripples == ripples, "no ripple")
	check(age() == a0 + 1, "still a year")
	check(Motion.odometerText(dial) == tostring(age()) and labelsNamed(dial.frame, "Next") == 0, "the age changes at once, no roll")
	h.wait(0.2)
	local swept = 0
	for _, d in h.realPlayerGui:GetDescendants() do
		if d.Name == "Light" and d.Parent and d.Parent.Name == "Sweep" then
			swept += 1
		end
	end
	check(swept == 0, "no sweep")
	local shaken = Kit.new("Frame", { Position = UDim2.fromOffset(10, 10), Parent = h.find("AgeUp") })
	Kit.shake(shaken, 10, 0.3)
	h.wait(0.1)
	check(shaken.Position.X.Offset == 10 and shaken.Position.Y.Offset == 10, "no shake")
	shaken:Destroy()
	h.actions.setSetting("motion", "full")
	h.settle()
	h.wait(0.2)
	check(Motion.level == "full" and Motion.stateOf(ageBtn).loops > 0, "back to full: it breathes again")
	check(Motion.stateOf(ageBtn).loops <= 4, "after all those years, no more loops than one mood has (" .. Motion.stateOf(ageBtn).loops .. ")")
	unarrange()

	-- ── 9. the dock ──
	if not TOUCH then
		section("the dock")
		ready()
		local ind = h.realPlayerGui:FindFirstChild("Indicator", true)
		check(ind ~= nil, "the dock has its light")
		if ind then
			local before = ind.Position
			local tab = h.find("Tab_story")
			-- (in, press, straight off again: the way a quick click goes)
			h.fire(tab, "MouseEnter")
			h.press(tab)
			h.fire(tab, "MouseLeave")
			h.wait(0.5)
			check(ind.Position ~= before, "it slides to the tab pressed")
			local lit, want = h.realOf[tab].BackgroundColor3, h.ui("Theme").colors.accent
			check(near(lit.R, want.R) and near(lit.G, want.G) and near(lit.B, want.B), "the picked tab stays lit when the pointer leaves at once")
			h.press("Tab_activities")
			h.wait(0.4)
		end
		h.closeSheets()
	end

	-- ── 10. the odometer, and the birthdays ──
	section("the odometer")
	local og = Kit.new("ScreenGui", { Name = "OdometerCheck", Parent = h.gui })
	local o = Motion.odometer({ textSize = 20, value = 9, parent = og })
	check(Motion.odometerText(o) == "9", "starts on 9")
	local good = true
	local bad = ""
	for _, v in { 10, 11, 19, 20, 99, 100, 99, 7, 12 } do
		o:set(v, true)
		h.wait(0.6)
		local ok = Motion.odometerText(o) == tostring(v) and labelsNamed(o.frame, "Next") == 0 and #o.cells == #tostring(v)
		for _, c in o.cells do
			local n = 0
			for _, l in c.frame:GetChildren() do
				if l:IsA("TextLabel") then
					n += 1
				end
			end
			ok = ok and n == 1 and near(c.now.Position.Y.Scale, 0, 0.001)
		end
		if not ok then
			good = false
			bad ..= " " .. tostring(v) .. "->" .. Motion.odometerText(o)
		end
	end
	check(good, "rolls up and down and lands right every time" .. bad)
	for v = 13, 16 do
		o:set(v, true) -- (faster than it rolls)
	end
	h.wait(0.7)
	check(Motion.odometerText(o) == "16" and labelsNamed(o.frame, "Next") == 0, "a quick run lands on the last (" .. Motion.odometerText(o) .. ")")
	og:Destroy()
	check(Hud.milestone(18) == "Eighteen" and Hud.milestone(30) == "Age 30" and Hud.milestone(25) == nil and Hud.milestone(10) == nil, "eighteen and each new decade are celebrated")

	-- ── no UI errors ──
	local errs = {}
	for _, e in h.errors do
		if string.sub(e, 1, 9) ~= "warning: " then
			table.insert(errs, e)
		end
	end
	check(#errs == 0, "no UI errors" .. (if #errs > 0 then ": " .. string.sub(string.gsub(errs[1], "\n", " "), 1, 400) else ""))
	finished = true
end
Rig.run(h, function()
	-- (an error part way is a failure, with where it happened)
	local ok, err = pcall(drive)
	if not ok then
		check(false, "the run stopped: " .. tostring(err))
	end
end, function() end, 7200)
check(finished, "every section ran")

if failures > 0 then
	print(string.format("buttons_check on %s: %d FAILED", DEVICE, failures))
	process.exit(1)
end
print(string.format("buttons_check on %s: all good", DEVICE))
