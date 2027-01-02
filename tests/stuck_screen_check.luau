--[[
	NOTHING STAYS ON THE SCREEN DEAD (client/UI/Layers, Kit.closeButton, CombatHud:summary, App scenes).
	The owner: "sometimes stuff stays on ur screen and doesnt work once u click on it".
		lune run tests/stuck_screen_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local fails, done = 0, false
local function check(ok: any, what: string)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then
		fails += 1
	end
end
local h = Rig.boot("pc", { pack = "BitLeveling" })
Rig.run(h, function()
	h.startApp()
	local column = h.wrap(h.realPlayerGui:FindFirstChild("LifeSimModal"):FindFirstChildWhichIsA("Frame"))
	local Kit, Layers = h.ui("Kit"), h.ui("Layers")
	local function named(root: any, name: string): any
		for _, d in root:GetDescendants() do
			if d.Name == name then
				return d
			end
		end
		return nil
	end
	-- 1. a window's X
	local w = Kit.window({ parent = column, name = "Fine", title = "Fine" })
	h.wait(0.5)
	h.press(w.x)
	h.wait(0.8)
	check(named(column, "Fine") == nil and named(column, "FineScrim") == nil, "an X closes its window, and the dark behind it goes")
	w = Kit.window({ parent = column, name = "Dead", title = "Dead" })
	h.wait(0.5)
	w.close = function() end
	h.press(w.x)
	h.wait(0.7)
	check(named(column, "Dead") ~= nil, "an X that did nothing once: the window is left alone")
	h.press(w.x)
	h.wait(1.3)
	check(named(column, "Dead") == nil and named(column, "DeadScrim") == nil, "pressed again: it is taken down")
	w = Kit.window({ parent = column, name = "Broken", title = "Broken" })
	h.wait(0.5)
	w.close = function()
		error("broken")
	end
	h.press(w.x)
	h.wait(1.3)
	check(named(column, "Broken") == nil and named(column, "BrokenScrim") == nil, "an X that breaks takes its window down all the same")
	-- 2. a window somebody else took down leaves no dark behind it
	local shade = Kit.new("TextButton", { Name = "Left", Parent = column })
	local frame = Kit.new("Frame", { Name = "Gone", Parent = column })
	Layers.open(frame, { scrim = shade })
	h.wait(0.2)
	frame:Destroy()
	h.wait(0.9)
	check(named(column, "Left") == nil, "the dark behind a window goes with it")
	check(Layers.top() == nil, "nothing holds the screen")
	local close = h.ui("Sheets").open
	if type(close) == "function" then
		local okS = pcall(function()
			local sheet = close(column, "A page", function() end)
			h.wait(0.4)
			local before = #column.Parent:GetChildren() + #column:GetChildren()
			local dark = named(column.Parent, "Scrim")
			dark:Destroy()
			h.press(named(column, "Close"))
			h.wait(0.8)
			check(named(column, "Close") == nil and before > 0 and sheet ~= nil, "a page whose dark went first still closes")
		end)
		check(okS, "(the page could be opened)")
	end
	-- 3. a Gate's results that break while they are drawn
	local sg = Kit.new("ScreenGui", { Name = "HudTest", Parent = h.wrap(h.realPlayerGui) })
	local hud = h.ui("CombatHud").new(sg, { screen = roblox.Vector2.new(1280, 720), input = "keys" })
	local acted = {}
	hud.act = function(_, what)
		table.insert(acted, what)
	end
	local d = { id = "a", state = "won", title = "E-rank Gate", rank = 1 }
	hud:summary(d)
	h.wait(0.5)
	local go = named(sg, "Continue")
	check(go ~= nil, "a Gate's results come up")
	h.press(go)
	h.wait(0.8)
	check(named(sg, "Summary") == nil and hud.summaryFrame == nil and acted[1] == "continue", "CONTINUE takes them down")
	for _, at in { "paintNext", "paintFound", "paintTouch" } do
		local was = hud[at]
		local n = 0
		hud[at] = function(...)
			n += 1
			if n == 1 then
				error("broken " .. at)
			end
			return was(...)
		end
		d.id = at
		table.clear(acted)
		hud:summary(d)
		h.wait(0.5)
		local many = 0
		for _, x in sg:GetDescendants() do
			if x.Name == "Summary" then
				many += 1
			end
		end
		check(many == 1, at .. " breaks: one plain card, and no half made one under it")
		h.press(named(sg, "Summary"))
		h.wait(0.8)
		check(named(sg, "Summary") == nil and #acted == 1, at .. " breaks: a press takes it down and goes on")
		hud[at] = nil
	end
	done = true
end)
check(done, "the test ran to its end")
print(if fails == 0 then "stuck_screen_check: all ok" else fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
