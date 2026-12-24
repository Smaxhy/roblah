--[[
	THE STRINGS PLAYED THE WAY A PLAYER PLAYS THEM (client/CombatInput -> client/AttackBuffer ->
	client/PlayerAnim -> Hunter/ComboStrings, on the real client of the UI rig):
		lune run tests/string_input_check
	  1. every string of two to four blows, clicked at the weapon's own beat and a little early, in
	     the hands of a quick, a middling and a crushing weapon: each press becomes its blow and the
	     string arrives where it should. With the mouse free, with the camera being turned by the
	     right button in between, and with the mouse locked
	  2. while a string is open no key opens a panel, and a key that fights never opens one at all;
	     the letters L and R open nothing by default
	  3. a turn of the camera with the right button is never a blow
	  4. nowhere is a string written in letters: the signs are drawn (a mouse, RB / RT, ATK / HVY)
	Written after the owner read "L L R" as keys and L opened the strings list in a fight.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local Rig = require("../tools/ui/rig")
local fails = 0
local function check(ok: any, what: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		fails += 1
	end
end
local h = Rig.boot("pc", { pack = "BitLeveling" })
local Enum, Vector3 = h.roblox.Enum, h.roblox.Vector3
local done = false
local function drive()
	h.startApp()
	local CI, Buffer = h.require(h.clientRoot.CombatInput), h.require(h.clientRoot.AttackBuffer)
	local Binds, S = h.require(h.clientRoot.Binds), h.require(h.sharedRoot.Hunter.ComboStrings)
	local uis = h.service("UserInputService")
	local now = 100
	-- (the clock is the check's own: every module that reads it reads this one)
	local env = getfenv and getfenv(CI.step) or nil
	if env then
		env.os = setmetatable({ clock = function()
			return now
		end }, { __index = os })
	end
	Buffer._now = function()
		return now
	end
	local st, family, acts, panels, struck, pressed = S.new(), "sword", {}, {}, {}, {}
	local PANEL = {}
	for id in CI.PANEL_KEYS do
		PANEL[id] = true
	end
	local lastPath = ""
	CI.start({
		active = function()
			return true
		end,
		stringOpen = function()
			return st.path ~= "" and now <= st.close
		end,
		promptOpen = function()
			return false
		end,
		onAction = function(action, _)
			table.insert(acts, action)
			if PANEL[action] then
				table.insert(panels, action)
			elseif action == "attack" or action == "heavy" then
				-- (what client/HunterLive does with a press)
				local input = if action == "heavy" then "H" else "L"
				table.insert(pressed, input)
				local how = S.press(st, input, now)
				Buffer.press({ action = action, sure = how ~= "early", mash = S.mashing(st, now), ready = function()
					return math.max(0, S.readyAt(st, family, input, 1) - now)
				end, fire = function()
					local m = S.next(st, family, input, now, 1, nil, { flail = input == "L" and S.mashing(st, now) })
					lastPath = m.path
					table.insert(struck, m)
				end })
			end
		end,
	})
	local function pass(t: number)
		local stop = now + t
		while now < stop - 1e-6 do
			now += 1 / 60
			CI.step(1 / 60)
			Buffer.step()
		end
	end
	local function mouse(button: string, down: boolean)
		local inp = { UserInputType = Enum.UserInputType[button], UserInputState = if down then Enum.UserInputState.Begin else Enum.UserInputState.End, KeyCode = Enum.KeyCode.Unknown, Position = Vector3.new(400, 300, 0) }
		uis[if down then "InputBegan" else "InputEnded"]:Fire(inp, false)
	end
	local function move(dx: number, dy: number)
		uis.InputChanged:Fire({ UserInputType = Enum.UserInputType.MouseMovement, UserInputState = Enum.UserInputState.Change, KeyCode = Enum.KeyCode.Unknown, Position = Vector3.new(400, 300, 0), Delta = Vector3.new(dx, dy, 0) }, false)
	end
	local function key(code: string)
		for _, down in { true, false } do
			uis[if down then "InputBegan" else "InputEnded"]:Fire({ UserInputType = Enum.UserInputType.Keyboard, UserInputState = if down then Enum.UserInputState.Begin else Enum.UserInputState.End, KeyCode = Enum.KeyCode[code], Position = Vector3.new(0, 0, 0) }, false)
		end
	end
	local function click(input: string)
		local b = if input == "H" then "MouseButton2" else "MouseButton1"
		mouse(b, true)
		pass(0.08)
		if input == "H" then
			move(3, -2) -- (a hand is never quite still)
		end
		mouse(b, false)
	end
	local function drag()
		mouse("MouseButton2", true)
		for _ = 1, 6 do
			move(14, 3)
			pass(1 / 60)
		end
		mouse("MouseButton2", false)
	end
	local clockOk = env ~= nil
	check(clockOk, "the check holds the clock")
	print("1. the strings")
	local LISTS = { "LL", "LH", "HH", "LLL", "LLH", "LHL", "HLL", "HHL", "LLLH", "LLLL" }
	for _, how in { "the mouse free", "the camera turned with the right button in between", "the mouse locked" } do
		local bad, n = {}, 0
		for _, f in { "dagger", "sword", "hammer" } do
			family = f
			for _, want in LISTS do
				for _, early in { 0, 0.12 } do
					st, struck, pressed, panels = S.new(), {}, {}, {}
					Buffer.clear()
					uis.MouseBehavior = if how == "the mouse locked" then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
					pass(3)
					local expect = {}
					local probe = S.new()
					local t = 0
					for i = 1, #want do
						local x = string.sub(want, i, i)
						click(x)
						-- (what the machine itself makes of these presses, on the beat)
						local m = S.next(probe, f, x, t, 1, nil, {})
						t = S.readyAt(probe, f, string.sub(want, i + 1, i + 1), 1)
						table.insert(expect, m.path)
						local wait = S.readyAt(st, f, string.sub(want, i + 1, i + 1), 1) - now - early
						if string.find(how, "camera") and wait > 0.14 then
							drag()
							wait -= 0.1
						end
						pass(math.max(0.06, wait)) -- (a quick hand: seven clicks a second)
					end
					pass(1.6)
					local got = {}
					for _, m in struck do
						table.insert(got, m.path)
					end
					n += 1
					if table.concat(got, " ") ~= table.concat(expect, " ") or #panels > 0 then
						table.insert(bad, string.format("%s %s: %s, not %s%s", f, want, table.concat(got, " "), table.concat(expect, " "), if #panels > 0 then " and opened " .. table.concat(panels, " ") else ""))
					end
				end
			end
		end
		check(#bad == 0, string.format("%d strings with %s", n, how), if #bad > 0 then #bad .. " wrong; " .. table.concat(bad, "; ", 1, math.min(4, #bad)) else nil)
	end
	uis.MouseBehavior = Enum.MouseBehavior.Default
	family = "sword"

	print("2. no panel from the keys")
	pass(4)
	Binds.reset()
	acts = {}
	key("L")
	check(#acts == 0, "L does nothing at all", table.concat(acts, " "))
	click("L")
	acts, panels = {}, {}
	for _, a in Binds.rules().ACTIONS do
		local k = Binds.keyName(a.id)
		if PANEL[a.id] and k ~= "" then
			key(k)
		end
	end
	check(#panels == 0, "in the middle of a string the bag, the loadout, the map, the help and the rest stay shut", table.concat(panels, " "))
	pass(3)
	key("B")
	check(#panels == 1, "and the bag opens again once it is over")
	local clash = {}
	for _, a in Binds.rules().ACTIONS do
		if PANEL[a.id] then
			for _, id in Binds.actions(Binds.keyName(a.id)) do
				if id ~= a.id then
					table.insert(clash, a.id .. " and " .. id)
				end
			end
		end
	end
	check(#clash == 0, "no panel shares a key with anything", table.concat(clash, "; "))
	Binds.bind("bag", "Q")
	acts, panels = {}, {}
	key("Q")
	check(#panels == 0 and table.find(acts, "skill") ~= nil, "a panel put on a fighting key by hand: the key fights")
	Binds.reset()

	print("3. the camera")
	acts = {}
	drag()
	pass(0.5)
	check(#acts == 0, "a turn of the camera is no blow", table.concat(acts, " "))
	click("L")
	acts = {}
	drag()
	check(#acts == 0, "nor in the middle of a string", table.concat(acts, " "))

	print("4. the signs")
	local Sign = h.require(h.clientRoot.UI.PressSign)
	local left, right = Sign.make("L", "keys", {}), Sign.make("H", "keys", {})
	check(left.Left.BackgroundColor3 ~= left.Right.BackgroundColor3 and right.Right.BackgroundColor3 ~= right.Left.BackgroundColor3 and left:FindFirstChildWhichIsA("TextLabel", true) == nil, "a mouse with its left or its right button lit, and no letter on it")
	local bad = {}
	for _, kind in { "keys", "pad", "touch" } do
		for _, input in { "L", "H" } do
			local w = Sign.word(input, kind)
			if #w < 2 then
				table.insert(bad, kind .. " " .. w)
			end
		end
	end
	check(#bad == 0, "and in a sentence it is named whole", table.concat(bad, "; "))
	done = true
end
Rig.run(h, function()
	local ok, err = pcall(drive)
	if not ok then
		check(false, "the run stopped: " .. tostring(err))
	end
end, function() end, 3000)
-- (whoever shows a string has it from ComboStrings' lists, and has to draw it with PressSign)
local bare = {}
for _, dir in { "src/client", "src/client/UI" } do
	for _, f in fs.readDir(dir) do
		if string.sub(f, -5) == ".luau" then
			local src = fs.readFile(dir .. "/" .. f)
			if (string.find(src, "Strings.list(", 1, true) or string.find(src, "Strings.SHOWN", 1, true)) and not string.find(src, "PressSign", 1, true) then
				table.insert(bare, f)
			end
		end
	end
end
check(#bare == 0, "every screen that lists strings draws the signs", table.concat(bare, " "))
check(done, "the check ran to its end")
print(if fails == 0 then "all good" else fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
