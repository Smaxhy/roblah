--[[
	THE CONTROLS A PLAYER CAN CHANGE (shared/Hunter/Controls, client/Binds, client/CombatInput,
	the Controls sheet of client/UI/Settings, the server's setSetting "controls"):
		lune run tests/controls_check
	  1. the rules: every action has a default key; a key can be moved; the game's own keys (W A S
	     D, Space, Esc) can't be taken; two actions on one key are flagged, both ways, and the
	     flag clears when one moves; the interact key may share a skill's key; reset puts it back
	  2. anything a client sends is cleaned; only what differs from the defaults is kept
	  3. the keys do what they are bound to (client/CombatInput on a stand-in keyboard): Shift
	     dashes, C rolls, Ctrl sprints (held, or a toggle), the shift lock key toggles the lock;
	     move the shift lock to another key and only the new key works; a key being picked in the
	     menu doesn't also act; E with a prompt up is the prompt's
	  4. saved with the profile and loaded again: the real server (on the UI rig) keeps the
	     changed keys, drops junk, and the client's copy follows what the server kept
	  5. the Controls sheet: a row for every action with its key on it, click a key and press a new
	     one, a clash shows in words, RESET TO DEFAULT puts everything back
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")

local fails = 0
local function check(ok: any, what: string, detail: any?)
	if ok then
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail ~= nil then ": " .. tostring(detail) else ""))
	end
end
local function section(name: string)
	print("\n" .. name)
end

local h = Rig.boot("pc", { pack = "BitLeveling" })
local Enum, Vector3 = h.roblox.Enum, h.roblox.Vector3
local Controls = h.require(h.sharedRoot.Hunter.Controls)

-- ── 1. the rules ──
section("the rules (shared/Hunter/Controls)")
do
	local cfg = Controls.defaults()
	local n = 0
	for _, a in Controls.ACTIONS do
		n += 1
		-- (the strings list has none on purpose: tests/string_input_check)
		if a.id == "strings" and a.key == "" then
			n -= 1
		elseif not (cfg.keys[a.id] == a.key and Controls.ALLOWED[a.key] and not Controls.RESERVED[a.key]) then
			check(false, "a default that can't be bound: " .. a.id)
		end
	end
	check(n >= 16, n .. " actions, each with a default key that is allowed")
	for _, id in { "shiftlock", "sprint", "dash", "dodge", "block", "lock", "skillQ", "skillE", "skillR", "skillT", "skillG", "interact", "bag" } do
		if not Controls.byId[id] then
			check(false, "missing: " .. id)
		end
	end
	check(Controls.keyOf(cfg, "shiftlock") ~= "LeftShift" and Controls.keyOf(cfg, "dash") == "LeftShift", "shift lock has a key of its own; Shift is the dash")
	check(next(Controls.conflicts(cfg)) == nil, "the defaults don't clash (the interact key shares Skill 2's key on purpose)")
	check(Controls.keyOf(cfg, "interact") == Controls.keyOf(cfg, "skillE"), "  (both on E)")
	local ok, why = Controls.bind(cfg, "shiftlock", "CapsLock")
	check(ok and Controls.keyOf(cfg, "shiftlock") == "CapsLock", "the shift lock key can be changed", why)
	ok, why = Controls.bind(cfg, "dash", "W")
	check(not ok and type(why) == "string" and Controls.keyOf(cfg, "dash") == "LeftShift", "W is kept for moving", why)
	ok = Controls.bind(cfg, "dash", "Space")
	check(not ok, "Space is kept for jumping")
	ok = Controls.bind(cfg, "dash", "Escape")
	check(not ok, "Esc is kept for the Roblox menu")
	ok = Controls.bind(cfg, "dash", "NotAKey")
	check(not ok, "a key that doesn't exist is refused")
	ok = Controls.bind(cfg, "nothing", "Q")
	check(not ok, "an action that doesn't exist is refused")
	Controls.bind(cfg, "dodge", "LeftShift")
	local c = Controls.conflicts(cfg)
	check(c.dodge and c.dodge[1] == "dash" and c.dash and c.dash[1] == "dodge", "two actions on one key are flagged, both ways")
	check(Controls.conflictText(cfg, "dodge") == "Also on Dash.", "in plain words", Controls.conflictText(cfg, "dodge"))
	Controls.bind(cfg, "dodge", "V")
	c = Controls.conflicts(cfg)
	check(c.dash == nil and c.dodge ~= nil and c.dodge[1] == "fly", "moving one clears that flag (and shows the next clash)")
	Controls.bind(cfg, "dodge", "C")
	check(next(Controls.conflicts(cfg)) == nil, "and moving it back clears them all")
	Controls.setOption(cfg, "sprintMode", "toggle")
	Controls.setOption(cfg, "sensitivity", 99)
	Controls.setOption(cfg, "fovFx", "yes")
	check(cfg.opts.sprintMode == "toggle" and cfg.opts.sensitivity == Controls.OPTIONS.sensitivity.max and cfg.opts.fovFx == true, "options are kept inside what they allow")
	Controls.reset(cfg)
	check(Controls.keyOf(cfg, "shiftlock") == "LeftAlt" and cfg.opts.sprintMode == "hold" and cfg.opts.sensitivity == 1, "reset puts every key and option back")
	check(Controls.label("LeftShift") == "SHIFT" and Controls.label("Q") == "Q" and Controls.label("KeypadOne") == "NUM 1", "keys have short names for the key caps")
end

-- ── 2. cleaned and small ──
section("what is saved")
do
	local d = Controls.diff(Controls.defaults())
	check(next(d.keys) == nil and next(d.opts) == nil, "untouched controls save as nothing")
	local cfg = Controls.sanitize({ keys = { shiftlock = "CapsLock", dash = "W", sprint = 5, hack = "Q", block = "F" }, opts = { sprintMode = "fly", sensitivity = "fast", camLag = false, extra = true }, junk = { 1, 2 } })
	check(cfg.keys.shiftlock == "CapsLock", "a good key is kept")
	check(cfg.keys.dash == "LeftShift" and cfg.keys.sprint == "LeftControl" and cfg.keys.hack == nil, "bad keys fall back to the default; unknown actions are dropped")
	check(cfg.opts.sprintMode == "hold" and cfg.opts.sensitivity == 1 and cfg.opts.camLag == false and cfg.opts.extra == nil, "the same for options")
	d = Controls.diff(cfg)
	local keys, opts = 0, 0
	for _ in d.keys do
		keys += 1
	end
	for _ in d.opts do
		opts += 1
	end
	check(keys == 1 and d.keys.shiftlock == "CapsLock" and opts == 1 and d.opts.camLag == false, "only what differs from the defaults is saved")
	local again = Controls.sanitize(d)
	check(again.keys.shiftlock == "CapsLock" and again.keys.block == "F" and again.opts.camLag == false, "and loading it gives the same controls back")
	check(Controls.sanitize("nonsense").keys.dash == "LeftShift" and Controls.sanitize(nil).opts.shiftLock == true, "nothing at all loads as the defaults")
end

-- ── 3 to 5 on the rig: the real server and client ──
local finished = false
local function drive()
	h.startApp()
	local Binds = h.require(h.clientRoot.Binds)
	local CombatInput = h.require(h.clientRoot.CombatInput)
	local uis = h.service("UserInputService")
	local function key(code: string, down: boolean, processed: boolean?)
		local inp = { UserInputType = Enum.UserInputType.Keyboard, UserInputState = if down then Enum.UserInputState.Begin else Enum.UserInputState.End, KeyCode = Enum.KeyCode[code], Position = Vector3.new(0, 0, 0) }
		if down then
			uis.InputBegan:Fire(inp, processed == true)
		else
			uis.InputEnded:Fire(inp, processed == true)
		end
	end
	local function tap(code: string)
		key(code, true)
		key(code, false)
	end

	section("the keys do what they are bound to (client/CombatInput)")
	local acts = {}
	local active, prompt = true, false
	CombatInput.start({
		active = function()
			return active
		end,
		onAction = function(action, data)
			table.insert(acts, { action = action, data = data })
		end,
		promptOpen = function()
			return prompt
		end,
	})
	local function took(): string
		local out = {}
		for _, a in acts do
			local d = a.data
			table.insert(out, a.action .. (if type(d) == "table" then (if d.slot then ":" .. d.slot elseif d.toggle then ":toggle" elseif d.on ~= nil then ":" .. tostring(d.on) else "") else ""))
		end
		table.clear(acts)
		return table.concat(out, " ")
	end
	Binds.apply(nil)
	tap("LeftShift")
	check(took() == "dash", "Shift: a dash")
	tap("C")
	check(took() == "dodge", "C: a dodge roll")
	key("LeftControl", true)
	local down = took()
	key("LeftControl", false)
	check(down == "sprint:true" and took() == "sprint:false", "Ctrl held: sprinting while it is down", down)
	Binds.setOption("sprintMode", "toggle")
	key("LeftControl", true)
	down = took()
	key("LeftControl", false)
	check(down == "sprint:toggle" and took() == "", "Sprint set to a toggle: one press, and letting go does nothing", down)
	Binds.setOption("sprintMode", "hold")
	tap("LeftAlt")
	check(took() == "shiftlock", "Left Alt: the shift lock")
	local ok = Binds.bind("shiftlock", "CapsLock")
	tap("LeftAlt")
	local old = took()
	tap("CapsLock")
	check(ok and old == "" and took() == "shiftlock", "the shift lock moved to Caps Lock: only the new key works", old)
	check(Binds.label("shiftlock") == "CAPS" and Binds.keyCode("shiftlock") == Enum.KeyCode.CapsLock, "and the key caps follow")
	tap("F")
	check(took() == "block:true block:false", "F: the guard goes up and comes down")
	tap("Q")
	tap("G")
	check(took() == "skill:Q skillUp:Q skill:G skillUp:G", "Q and G: skills, and letting go is told too (moves you hold)")
	tap("E")
	local free = took()
	prompt = true
	tap("E")
	check(free == "skill:E skillUp:E" and took() == "skillUp:E", "E is Skill 2, but with a prompt up the press is the prompt's", free)
	prompt = false
	Binds.bind("skillE", "L") -- (a key nothing else has: Y raises the fallen)
	prompt = true
	tap("L")
	local moved = took()
	check(moved == "skill:E skillUp:E", "a skill moved off the interact key always casts", moved)
	prompt = false
	Binds.bind("dash", "X")
	tap("X")
	check(took() == "dash potion", "two actions on one key both fire (the menu flags it)")
	check(Binds.conflictText("dash") == "Also on Potion.", "flagged", Binds.conflictText("dash"))
	Binds.capturing = true
	tap("X")
	check(took() == "", "a key being picked in the menu doesn't also act")
	Binds.capturing = false
	key("X", true, true)
	check(took() == "", "nor a press the interface took")
	active = false
	tap("X")
	check(took() == "", "nor anything while not walking")
	active = true
	local called = 0
	Binds.onChange(function()
		called += 1
	end)
	Binds.reset()
	tap("LeftShift")
	check(called == 1 and took() == "dash", "reset: Shift dashes again, and whoever listens is told")

	section("saved with the profile, and loaded again (the real server)")
	local res = h.call("setSetting", { key = "controls", value = { keys = { shiftlock = "CapsLock", dash = "Q", sprint = "Space", bogus = "Q" }, opts = { sprintMode = "toggle", sensitivity = 1.5, fovFx = false, evil = 1 } } })
	local kept = h.session().profile.Data.settings.controls
	check(res and res.ok ~= false and type(kept) == "table", "the server takes it")
	check(kept.keys.shiftlock == "CapsLock" and kept.keys.dash == "Q", "the changed keys are kept")
	check(kept.keys.sprint == nil and kept.keys.bogus == nil, "a key the game keeps (Space) and an unknown action are dropped")
	check(kept.opts.sprintMode == "toggle" and kept.opts.sensitivity == 1.5 and kept.opts.fovFx == false and kept.opts.evil == nil, "the options too")
	check(kept.keys.block == nil and kept.opts.camLag == nil, "what wasn't changed isn't stored")
	res = h.call("setSetting", { key = "controls", value = "LeftShift" })
	check(res and res.ok == false, "something that isn't a set of controls is refused")
	-- the client's own way in: the action the menu calls, and what comes back is applied
	Binds.reset()
	Binds.bind("shiftlock", "CapsLock")
	Binds.bind("lock", "Tab")
	Binds.setOption("landShake", false)
	h.actions.setSetting("controls", Binds.diff())
	h.settle()
	kept = h.session().profile.Data.settings.controls
	check(kept.keys.shiftlock == "CapsLock" and kept.keys.dash == nil and kept.opts.landShake == false, "saved through the menu's own action")
	check(h.state.meta.settings.controls ~= nil and h.state.meta.settings.controls.keys.shiftlock == "CapsLock", "the client's settings carry it")
	-- (a new session: the client starts from nothing and is handed the profile's settings)
	Binds.apply(nil)
	check(Binds.keyName("shiftlock") == "LeftAlt", "(a fresh client starts on the defaults)")
	Binds.apply(h.state.meta.settings.controls)
	check(Binds.keyName("shiftlock") == "CapsLock" and Binds.opt("landShake") == false and Binds.keyName("dash") == "LeftShift", "loading the profile's controls brings the changes back")
	tap("CapsLock")
	check(took() == "shiftlock", "and the loaded key works")

	section("the Controls sheet (Settings > Controls)")
	local Settings = h.ui("Settings")
	h.closeSheets()
	h.actions.openMenu()
	h.wait(0.6)
	check(h.findText("CONTROLS") ~= nil or h.findText("Controls") ~= nil, "Settings has a Controls row")
	h.closeSheets()
	local sheet = Settings.openControls(h.ctx, h.ctx.sheetLayer)
	h.wait(0.6)
	local rows = 0
	for _, a in Controls.ACTIONS do
		local row = h.find("Bind_" .. a.id)
		if row then
			rows += 1
		end
	end
	check(rows == #Controls.ACTIONS, "a row for every action", rows)
	local function keyOf(id: string): any
		local row = h.find("Bind_" .. id)
		return row and row:FindFirstChild("Key")
	end
	local function noteOf(id: string): string
		local row = h.find("Bind_" .. id)
		local words = row and row:FindFirstChild("Words")
		local note = words and words:FindFirstChild("Note")
		return if note and note.Visible then note.Text else ""
	end
	check(keyOf("shiftlock") and keyOf("shiftlock").Text == "CAPS" and keyOf("dash").Text == "SHIFT", "each shows its key (the saved ones too)")
	h.press(keyOf("dash"))
	h.wait(0.1)
	check(keyOf("dash").Text == "PRESS A KEY" and Binds.capturing == true, "click a key: it waits for the new one")
	key("X", true)
	h.wait(0.1)
	h.settle()
	check(keyOf("dash").Text == "X" and Binds.keyName("dash") == "X" and Binds.capturing ~= true, "press one: bound")
	check(noteOf("dash") == "Also on Potion." and noteOf("potion") == "Also on Dash.", "the clash is said on both rows", noteOf("dash"))
	check(h.session().profile.Data.settings.controls.keys.dash == "X", "and saved")
	h.press(keyOf("dash"))
	h.wait(0.1)
	key("W", true)
	h.wait(0.1)
	check(Binds.keyName("dash") == "X" and string.find(noteOf("dash"), "kept for moving", 1, true) ~= nil, "a key the game keeps is refused, with why", noteOf("dash"))
	h.press(keyOf("dash"))
	h.wait(0.1)
	key("Escape", true)
	h.wait(0.1)
	check(Binds.keyName("dash") == "X" and keyOf("dash").Text == "X", "Esc cancels")
	check(h.has("ResetControls"), "there is a RESET TO DEFAULT button")
	h.press(h.find("ResetControls"))
	h.wait(1.2)
	h.settle()
	check(Binds.keyName("dash") == "LeftShift" and Binds.keyName("shiftlock") == "LeftAlt" and Binds.opt("landShake") == true, "it puts every key and option back")
	local saved = h.session().profile.Data.settings.controls
	check(next(saved.keys) == nil and next(saved.opts) == nil, "and that is saved too")
	-- (a row with no clash says what its key does)
	check(keyOf("dash") ~= nil and keyOf("dash").Text == "SHIFT" and string.find(noteOf("potion") .. noteOf("dash"), "Also on", 1, true) == nil, "the sheet shows the defaults again, no clash")
	h.closeSheets()
	local _ = sheet
	finished = true
end
Rig.run(h, function()
	local ok, err = pcall(drive)
	if not ok then
		check(false, "the run stopped: " .. tostring(err))
	end
end, function() end, 600)
check(finished, "every section ran")

print(string.format("\ncontrols_check: %d failed", fails))
process.exit(if fails > 0 then 1 else 0)
