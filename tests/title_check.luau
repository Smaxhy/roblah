--[[
	THE LOADING SCREEN, THE TITLE AND THE MAIN MENU, on the client's real modules (tests/stage_env).
		lune run tests/title_check
	  0. the loading screen (UI/LoadingScreen): drawn art, the bar that follows its steps, the kit's
	     step, START NOW, short tips, and it goes once it's done
	  1. the title (UI/TitleMenu over client/TitleStage): never black (the drawn picture, UI/TitleArt,
	     is there as the menu is, and stays when the place never comes); the place behind it stands
	     for how far you have come, with your own character in it and whoever lives with you. Nobody
	     yet: one dark shape, alone, looking into the Gate
	  2. a friend who is still there: GO BACK TO KAI first, CONTINUE under it; over: a line in its place;
	     one big card (NEW LIFE, or CONTINUE with who you are and where you were), and every other way
	     on, each doing what it says; everything inside the screen and none over another, on a laptop,
	     a phone held both ways and a tablet; nothing to tap is under 44 real pixels on a phone
	  3. the new life page: the world and alone or with friends are what CREATE MY CHARACTER starts
	  4. slots: play one, clear one (asked twice)
	  5. leaving gives the camera and the light back to the skyline
	(pictures: tools/front/title)
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Stage = require("./stage_env")
local I = roblox.Instance

local failures = 0
local function check(ok, msg)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local env = Stage.new({ device = "laptop" })
env.load("UI", "Theme").apply({ style = "hunter" })
local LoadingScreen = env.load("UI", "LoadingScreen")
-- (what yields, over the fake clock)
local realRun = LoadingScreen.run
local function runSteps(...)
	local args, done = { ... }, false
	env.task.spawn(function()
		realRun(table.unpack(args))
		done = true
	end)
	local by = env.now + 20
	while not done and env.now < by do
		env.step(1 / 30)
	end
end

local function realRunTimed(ls, steps)
	local done = false
	env.task.spawn(function()
		realRun(ls, steps)
		done = true
	end)
	local by = env.now + 60
	while not done and env.now < by do
		env.step(1 / 10)
	end
end

-- ── 0. the loading screen ──
do
	local holder = I.new("ScreenGui")
	local okL, ls = pcall(LoadingScreen.show, holder, { narrow = false })
	check(okL, "the loading screen builds" .. (if okL then "" else ": " .. tostring(ls)))
	local gui = holder:FindFirstChild("BitLevelingLoading")
	local function count(name)
		local n = 0
		for _, d in (gui and gui:GetDescendants()) or {} do
			if d.Name == name then
				n += 1
			end
		end
		return n
	end
	local images = 0
	for _, d in (gui and gui:GetDescendants()) or {} do
		if d:IsA("ImageLabel") or d:IsA("ImageButton") or d:IsA("ViewportFrame") then
			images += 1
		end
	end
	local logo = gui and gui:FindFirstChild("Logo", true)
	check(gui ~= nil and logo ~= nil and logo.Word:GetAttribute("Says") == "BITLEVELING" and count("Swirl") >= 40 and count("Building") == 0 and gui:FindFirstChild("Hunter", true) ~= nil and images == 0,
		string.format("it's drawn from frames, with no painted houses (%d): one Gate turning (%d strokes), a Hunter, BITLEVELING (no images: %d)", count("Building"), count("Swirl"), images))
	local hunter = gui and gui:FindFirstChild("Hunter", true)
	local head = hunter and hunter:FindFirstChild("Head")
	check(head ~= nil and head:FindFirstChildOfClass("UICorner") ~= nil and hunter:FindFirstChild("Hand") == nil and hunter:FindFirstChild("HandL") == nil, "the Hunter is blocky with a round head and no hands")
	local long = 0
	for _, tip in LoadingScreen.TIPS do
		if #tip > 66 then
			long += 1
		end
	end
	local tipWords = gui and gui:FindFirstChild("Words", true)
	check(#LoadingScreen.TIPS >= 8 and long == 0 and tipWords ~= nil and table.find(LoadingScreen.TIPS, tipWords.Text) ~= nil, string.format("a short tip shows (%d tips, %d too long)", #LoadingScreen.TIPS, long))
	-- the bar follows the steps
	local calls = 0
	runSteps(ls, {
		{ text = "Opening the Gate", done = function()
			return true
		end },
		{ text = "Dressing the Hunters", weight = 3, done = function()
			calls += 1
			return calls > 3, 0.5
		end },
	}, { min = 0 })
	for _ = 1, 90 do
		env.step(1 / 30)
	end
	local fill = gui and gui:FindFirstChild("Fill", true)
	local pct = gui and gui:FindFirstChild("Percent", true)
	local stepLabel = gui and gui:FindFirstChild("Step", true)
	check(ls.target == 1 and fill and fill.Size.X.Scale > 0.95 and pct and pct.Text == "100%" and stepLabel and stepLabel.Text == "Dressing the Hunters", "the bar fills as each step is done, and says what's loading")
	-- your character's step: built out of sight, and done once it's whole (client/FigureReady)
	local FR = env.load("FigureReady")
	local count = FR.count
	local built = 10
	FR.count = function()
		return built, 20
	end
	local step = LoadingScreen.figureStep(ls, function(room)
		local m = I.new("Model")
		local torso = I.new("Part")
		torso.Name = "Torso"
		torso.Parent = m
		m.Parent = room
	end)
	step.done()
	env.run(0.5, 30)
	local d1, f1 = step.done()
	built = 20
	local d2 = step.done()
	local fitting = gui and gui:FindFirstChild("Fitting", true)
	FR.count = count
	check(not d1 and math.abs((f1 or 0) - 0.5) < 1e-6 and d2 == true and fitting ~= nil and fitting.ImageTransparency == 1, "your character's step: half its pieces is half the step, all of them is done, and nobody sees it being dressed")
	-- (two seconds at least: never a flash; and never much over sixteen. The owner, Jan 2: no waits that only fill time)
	do
		local h2 = I.new("ScreenGui")
		local l2 = LoadingScreen.show(h2, { narrow = false })
		local t0 = env.now
		realRunTimed(l2, { { text = "quick", done = function()
			return true
		end } })
		local short = env.now - t0
		t0 = env.now
		realRunTimed(l2, { { text = "a", max = 60, done = function()
			return false
		end }, { text = "b", max = 60, done = function()
			return false
		end } })
		local long = env.now - t0
		l2.destroy()
		check(short >= 2 and short < 3 and long >= 15 and long < 17.5, string.format("the loading screen stays %.1f s with nothing to wait for, and %.1f s when it never ends", short, long))
	end
	-- START NOW: once loading takes a while; it ends the wait
	local pressed = false
	ls.offerStart(function()
		pressed = true
	end)
	local startNow = gui and gui:FindFirstChild("StartNow", true)
	check(startNow ~= nil and startNow.Visible and env.press(startNow) == 1 and pressed and ls.started, "START NOW shows when loading is slow, and goes on without waiting")
	local t0 = env.now
	runSteps(ls, { { text = "never", max = 5, done = function()
		return false
	end } }, { min = 0 })
	check(env.now - t0 < 1, "after START NOW, no step holds the game")
	-- it goes: to black, then gone
	ls.finish(function()
		return true
	end, 1)
	env.run(3, 30)
	check(holder:FindFirstChild("BitLevelingLoading") == nil and LoadingScreen.current == nil, "once the next screen is up, it fades out and is gone")
	-- the curtain between the opening and the title
	local holder2 = I.new("ScreenGui")
	LoadingScreen.curtain(holder2, function()
		return true
	end, 1)
	env.run(2, 30)
	check(holder2:FindFirstChild("BitLevelingCurtain") == nil, "the curtain after the opening lifts once the title is up")
	-- (a phone)
	local holder3 = I.new("ScreenGui")
	local okP, lp = pcall(LoadingScreen.show, holder3, { narrow = true })
	check(okP and holder3:FindFirstChild("BitLevelingLoading") ~= nil, "it builds on a phone too")
	if okP then
		lp.destroy()
	end
end


-- ── the title, on a screen of its own ──
local PLACE = { new = "roof", life = "roof", child = "yard", great = "pad" }
local function open(device, who, direct, noPlace)
	local E = Stage.new({ device = device })
	if noPlace then
		E.load("TitleStage").start = function()
			return { ready = function()
				return false
			end, frame = function() end, surge = function() end, destroy = function() end }
		end
	end
	local watch = require("./r6_watch")(E.hunter("R6Rig"))
	E.load("UI", "Theme").apply({ style = "hunter" })
	local people = {}
	local A = E.load("Actors")
	local make = A.person
	A.person = function(p, o)
		local a = make(p, o)
		table.insert(people, { name = o.name, a = a })
		return a
	end
	local Looks = E.hunter("Looks")
	local LIVES = {
		life = { first = "Han", last = "Seo-jin", age = 27, alive = true, appearance = { rank = 3, class = "fighter" }, relations = { { id = "p1", kind = "partner", married = true, age = 27 }, { id = "c1", kind = "child", age = 5 }, { id = "x", kind = "child", age = 3, alive = false } } },
		child = { first = "Han", last = "Seo-jin", age = 8, alive = true, appearance = { rank = 0 }, relations = {} },
		great = { first = "Yun", last = "Ara", age = 34, alive = true, appearance = { rank = 6, class = "assassin" }, relations = {} },
	}
	local life = LIVES[who]
	if life then
		life.appearance.r6 = table.clone(Looks.DEFAULT)
	end
	local vp = E.camera.ViewportSize
	local sc = E.load("UI", "Layout").scaleFor(vp)
	local gui = I.new("ScreenGui")
	gui.Name = "LifeSimMain"
	gui.Parent = E.playerGui
	local holder = I.new("Frame")
	holder.Size = roblox.UDim2.fromOffset(math.ceil(vp.X / sc), math.ceil(vp.Y / sc))
	holder.Parent = gui
	local calls = {}
	local on = {}
	for _, n in { "back", "continue", "newLife", "together", "character", "talentSpin", "surnameSpin", "walk", "endings", "settings", "legacy", "replay" } do
		on[n] = function(...)
			table.insert(calls, { name = n, args = { ... } })
		end
	end
	on.slots = function(slot, wipe, id)
		if slot then
			table.insert(calls, { name = if wipe then "wipe" else "slots", args = { slot, wipe, id } })
		end
		return { ok = true, rows = { "Han Seo-jin, 27", "Empty slot", "Yun Ara, 61" }, active = 1, limit = 3, passId = 0, ids = { ["3"] = "life3" } }
	end
	local T = { watch = watch }
	E.task.spawn(function()
		T.title = E.load("UI", "TitleMenu").show(holder, {
			OneLook = E.hunter("OneLook"), direct = direct, hasLife = life ~= nil, life = life,
			lifeLine = if life then string.format("%s %s, %d", life.first, life.last, life.age) else nil,
			difficulties = { { id = "easy", name = "Easy", desc = "2 lives, weaker monsters and 0.75x loot, but no Monarch. Fall once and you get back up. The higher class upgrades need Hard." }, { id = "normal", name = "Medium", desc = "1 life and normal loot, but no Monarch. The world as the story tells it. The higher class upgrades need Hard." }, { id = "crisis", name = "Hard", desc = "1 life, 1.25x loot, and the way to Monarch. More Gates open, more of them break, and help comes late." }, { id = "extreme", name = "Extreme", desc = "1 life, 2x loot, and the way to Monarch. Monsters take far more and hit far harder. Most lives end early." } },
			difficulty = "normal", modes = { { id = "life" } }, on = on,
		})
		if life then
			T.title.setLook(life.appearance.r6, life.appearance)
		end
	end)
	do
		-- (as the menu is made, before a single frame has passed)
		local r = holder:FindFirstChild("BitLevelingTitle")
		local art = r and r:FindFirstChild("Art")
		T.drawn = art ~= nil and art:FindFirstChild("Wall") ~= nil and art:FindFirstChild("Building", true) == nil and art:FindFirstChild("Gate") ~= nil and art:FindFirstChild("Ledge") ~= nil and r:FindFirstChild("Tiles", true) ~= nil and r:GetAttribute("Ready") == true
	end
	E.run(6, 12)
	T.env, T.calls, T.people, T.holder, T.scale, T.on = E, calls, people, holder, sc, on
	T.root = holder:FindFirstChild("BitLevelingTitle")
	function T.find(name)
		return T.root and T.root:FindFirstChild(name, true)
	end
	function T.press(name)
		local b = T.find(name)
		if b then
			E.press(b)
			E.run(0.5, 12)
		end
		return b ~= nil
	end
	function T.last()
		return calls[#calls]
	end
	return T
end

-- every button's box, in real pixels (these are placed by offsets and simple scales alone)
local function boxes(T)
	local out = {}
	local menu = T.find("Menu")
	local fit = menu.Fit.Scale * T.scale
	local function walk(x, px, py, w, h)
		for _, d in x:GetChildren() do
			if d:IsA("GuiObject") and d.Visible then
				local s, p, a = d.Size, d.Position, d.AnchorPoint
				local dw, dh = s.X.Scale * w + s.X.Offset, s.Y.Scale * h + s.Y.Offset
				local dx = px + p.X.Scale * w + p.X.Offset - a.X * dw
				local dy = py + p.Y.Scale * h + p.Y.Offset - a.Y * dh
				if d:IsA("TextButton") then
					table.insert(out, { n = d.Name, x = dx * fit, y = dy * fit, w = dw * fit, h = dh * fit })
				elseif d.Name ~= "List" then
					walk(d, dx, dy, dw, dh)
				end
			end
		end
	end
	walk(menu, 0, 0, menu.Size.X.Offset, menu.Size.Y.Offset)
	return out
end
local function layoutOk(T, what)
	local vp = T.env.camera.ViewportSize
	local touch = math.min(vp.X, vp.Y) < 500
	local bad = {}
	local list = boxes(T)
	for i, b in list do
		if b.x < 0 or b.y < 0 or b.x + b.w > vp.X + 1 or b.y + b.h > vp.Y + 1 then
			table.insert(bad, b.n .. " off the screen")
		end
		if touch and b.h < 39.5 then
			table.insert(bad, string.format("%s only %.0f px tall", b.n, b.h))
		end
		for j = i + 1, #list do
			local c = list[j]
			if b.x < c.x + c.w - 1 and c.x < b.x + b.w - 1 and b.y < c.y + c.h - 1 and c.y < b.y + b.h - 1 then
				table.insert(bad, b.n .. " over " .. c.n)
			end
		end
	end
	check(#list > 0 and #bad == 0, string.format("%s: %d buttons, all on the screen, none over another", what, #list) .. (if #bad > 0 then ": " .. table.concat(bad, ", ") else ""))
end

-- ── 1 and 2. the title, by who's playing ──
local WANT = {
	new = { Play = false, Tile_FRIENDS = false, More_CHARACTER = "character", Tile_LIVES = false },
	life = { Tile_CONTINUE = "continue", Tile_CITY = "walk", ["More_CHARACTER"] = "character", Tile_LIVES = false },
}
for _, c in { { "laptop", "new" }, { "laptop", "life" }, { "phone", "great" }, { "tall", "child" }, { "tablet", "life" }, { "phone", "new" } } do
	local T = open(c[1], c[2])
	local what = c[2] .. " on a " .. c[1]
	local cast = {}
	for _, p in T.people do
		if p.a and not p.a.dead then
			cast[p.name] = p.a
		end
	end
	check(T.title ~= nil and T.title.stage and T.title.stage.place == PLACE[c[2]] and T.title.stage.ready() and T.find("Ground").BackgroundTransparency == 1, what .. ": the place behind it is up (" .. PLACE[c[2]] .. ")")
	check(cast.You ~= nil and (c[2] ~= "life" or (cast.Family1 and cast.Family2)) and (c[2] ~= "new" or cast.Family1 == nil), what .. (if c[2] == "new" then ": somebody stands there, alone" else ": your character stands there") .. (if c[2] == "life" then ", with your family" else ""))
	check(T.drawn, what .. ": the drawn picture and every button are there before the first frame")
	check(T.root:FindFirstChild("Art") == nil, what .. ": the picture is gone once the place stands in it")
	-- (on the screen, in front of the camera, clear of the words)
	local you = cast.You
	if you and c[2] == "new" then
		local shape = you.model:FindFirstChild("Someday")
		local away = you.ground.LookVector:Dot(T.env.camera.CFrame.LookVector)
		check(shape ~= nil and away > 0.3, what .. ": a dark shape, looking into the Gate")
	end
	if you then
		local l = T.env.camera.CFrame:PointToObjectSpace(you:chest())
		local half = math.tan(math.rad(T.env.camera.FieldOfView / 2))
		local vp = T.env.camera.ViewportSize
		local sx, sy = l.X / -l.Z / (half * vp.X / vp.Y), l.Y / -l.Z / half
		check(l.Z < 0 and math.abs(sy) < 0.5 and (if vp.X > vp.Y then sx > 0.15 and sx < 0.7 else math.abs(sx) < 0.2 and sy > 0), string.format("%s: in its part of the picture (%.2f, %.2f)", what, sx, sy))
	end
	local says = T.find("Word")
	check(says and says:GetAttribute("Says") == "BITLEVELING", what .. ": the name")
	layoutOk(T, what)
	check(#T.env.warnings == 0 and #T.env.errors == 0, what .. ": nothing failed" .. (if #T.env.warnings + #T.env.errors > 0 then ": " .. tostring(T.env.warnings[1] or T.env.errors[1]) else ""))
	local want = WANT[if T.title.stage.place == "roof" and c[2] == "new" then "new" else "life"]
	for name, call in want do
		local there = T.find(name) ~= nil
		if there and call then
			T.press(name)
		end
		check(there and (not call or (T.last() and T.last().name == call)), string.format("%s: %s%s", what, name, if call then " does what it says" else " is there"))
	end
	T.press("More_SETTINGS")
	check(T.last() and T.last().name == "settings", what .. ": SETTINGS")
	for word, call in { ENDINGS = "endings", BOOK = "legacy", INTRO = "replay" } do
		T.press("More_LEGACY")
		T.press("Legacy_" .. word)
		check(T.last() and T.last().name == call, what .. ": LEGACY, " .. word)
		T.press("Back")
	end
	-- a page takes the buttons' place, and gives it back
	T.press(if c[2] == "new" then "Play" else "Tile_NEWLIFE")
	check(T.find("Page") ~= nil and T.find("Tiles") == nil and T.find("Go") ~= nil, what .. ": the new life page opens in the buttons' place")
	layoutOk(T, what .. ", the page")
	T.env.key(roblox.Enum.KeyCode.ButtonB)
	T.env.run(0.5, 12)
	check(T.find("Page") == nil and T.find("Tiles") ~= nil, what .. ": B goes back")
	T.watch.look()
	T.watch.done(check, what .. ": everyone there", 1)
	-- ── 5. leaving ──
	local Sky = T.env.load("BackdropSkyline")
	T.title.destroy()
	T.env.run(1, 12)
	check(not Sky.held() and T.env.workspace:FindFirstChild("TitleStage") == nil and T.holder:FindFirstChild("BitLevelingTitle") == nil and T.env.playerGui:FindFirstChild("TitleWipe") == nil, what .. ": leaving gives everything back")
end

-- ── a friend is still there: GO BACK TO KAI is the first button, CONTINUE right under it ──
for _, device in { "laptop", "phone", "tall", "tablet" } do
	local T = open(device, "life")
	local what = "a friend still there, on a " .. device
	local function box(name)
		for _, b in boxes(T) do
			if b.n == name then
				return b
			end
		end
		return nil
	end
	local function brights()
		local n = 0
		for _, d in T.root:GetDescendants() do
			n += if d.Name == "GoEnd" then 1 else 0
		end
		return n
	end
	check(T.find("Tile_BACK") == nil and T.find("GateOver") == nil, what .. ": nobody to go back to, no button")
	T.title.setBack({ id = 502, name = "Kai", gate = true, line = "C-rank Gate, hall 2 of 6. Your place is kept." })
	T.env.run(0.6, 12)
	local b, c = box("Tile_BACK"), box("Tile_CONTINUE")
	local top = b
	for _, x in boxes(T) do
		top = if top and x.y < top.y - 0.5 then x else top
	end
	check(b and c and top == b and c.y >= b.y + b.h and c.y - (b.y + b.h) < 14 and math.abs(b.w - c.w) < 1, what .. ": the first button, CONTINUE right under it")
	local tile = T.find("Tile_BACK")
	-- (a low screen has room for the first half of the line: where they are)
	local function says(where: string): string
		return if device == "phone" then where else where .. " Your place is kept."
	end
	check(tile and tile.Kicker.Text == "GO BACK TO KAI" and tile.Line.Text == says("C-rank Gate, hall 2 of 6.") and tile:FindFirstChild("GoEnd") ~= nil and brights() == 1, what .. ": says whom and where, the one bright thing on the screen")
	layoutOk(T, what)
	T.title.setBack({ id = 502, name = "Kai", gate = true, line = "C-rank Gate, at the boss. Your place is kept." })
	check(T.find("Tile_BACK") == tile and tile.Line.Text == says("C-rank Gate, at the boss."), what .. ": they are further on: only its words change")
	-- (two quick presses while the server is at it are one)
	local let = false
	T.on.back = function()
		table.insert(T.calls, { name = "back" })
		while not let do
			T.env.task.wait()
		end
	end
	local before = #T.calls
	T.env.press(tile)
	T.env.press(tile)
	T.env.run(0.3, 12)
	check(#T.calls == before + 1 and T.last().name == "back" and tile.Line.Text == "On your way to Kai.", what .. ": pressed twice, asked once, and it says so")
	let = true
	T.env.run(0.3, 12)
	check(tile.Line.Text == says("C-rank Gate, at the boss."), what .. ": turned away: it can be pressed again")
	T.press("Tile_CONTINUE")
	check(T.last().name == "continue", what .. ": CONTINUE goes on without them")
	-- (a page that is open stays open)
	T.press("Tile_LIVES")
	T.title.setBack(nil, "Kai and Jun cleared that Gate. You get 90 XP for your 3 halls.")
	T.env.run(0.3, 12)
	check(T.find("Page") ~= nil, what .. ": it ends while they look at MY LIVES: the page stays")
	T.press("Back")
	local over = T.find("GateOver")
	check(T.find("Tile_BACK") == nil and over ~= nil and over.Line.Text == "Kai and Jun cleared that Gate." and over.Got.Text == "You get 90 XP for your 3 halls." and brights() == 1 and T.find("Tile_CONTINUE"):FindFirstChild("GoEnd") ~= nil, what .. ": it's over: no button, how it ended stands there, and CONTINUE has the light again")
	layoutOk(T, what .. ", after it")
	T.title.setBack({ id = 503, name = "MoonlitSparrow2014", line = "In Seoul. You go straight to them." })
	T.env.run(0.3, 12)
	check(T.find("GateOver") == nil and T.find("Tile_BACK") ~= nil and T.find("Tile_BACK").Kicker.Text == "MOONLITSPARROW2014", what .. ": a long name has a line of its own")
	check(#T.env.warnings == 0 and #T.env.errors == 0, what .. ": nothing failed" .. (if #T.env.warnings + #T.env.errors > 0 then ": " .. tostring(T.env.warnings[1] or T.env.errors[1]) else ""))
	T.title.destroy()
	T.title.setBack({ id = 502, name = "Kai", line = "In Seoul." }) -- (a word that comes after the title went: nothing)
end
do
	-- (nobody to be yet: no way back to a Gate either)
	local T = open("laptop", "new")
	T.title.setBack({ id = 502, name = "Kai", line = "In Seoul." })
	T.env.run(0.3, 12)
	check(T.find("Tile_BACK") == nil and T.find("Play") ~= nil, "no life yet: no way back, only the first life")
	T.title.destroy()
	-- (the plain column, when the drawing broke: the same first door)
	local pressed = 0
	local plain = T.env.load("UI", "TitleMenu").plain(T.holder, { hasLife = true, back = { id = 502, name = "Kai", line = "In Seoul." }, on = { back = function()
		pressed += 1
	end } })
	local b = plain.gui:FindFirstChild("Tile_BACK", true)
	if b then
		T.env.press(b)
	end
	check(b ~= nil and b.Text == "GO BACK TO KAI" and b.Position.Y.Offset == 0 and pressed == 1, "the plain screen has it too, first")
	plain.setBack(nil)
	check(plain.gui:FindFirstChild("Tile_BACK", true) == nil and plain.gui:FindFirstChild("Tile_CONTINUE", true) ~= nil, "and it goes from there as well")
	plain.destroy()
end

-- ── the place never comes: the drawn picture is the title, and nothing waits for it ──
for _, who in { "new", "life" } do
	local T = open("laptop", who, false, true)
	local art = T.root and T.root:FindFirstChild("Art")
	local fig = art and art:FindFirstChild("Hunter")
	-- (who stands in it is a RigView figure: tests/ui_check looks at them on the UI rig)
	check(T.drawn and art ~= nil and art.BackgroundTransparency == 0 and fig ~= nil, who .. ", with no place: the picture stays, whole")
	T.press(if who == "new" then "Play" else "Tile_CONTINUE")
	check(if who == "new" then T.find("Go") ~= nil else T.last() ~= nil and T.last().name == "continue", who .. ", with no place: the big card works")
	T.title.destroy()
end

-- ── 3. a new life ──
do
	local T = open("laptop", "life", true)
	T.press("Tile_NEWLIFE")
	T.press("World_crisis")
	T.press("Go")
	local l = T.last()
	check(l and l.name == "newLife" and l.args[1] == "crisis" and l.args[2] == "life", "CREATE MY CHARACTER starts a life in the world you picked")
	T.press("Part_together")
	T.press("Go")
	l = T.last()
	check(l and l.name == "together" and l.args[1] == "crisis", "with friends, it opens the lobby in that world")
	T.press("Back")
	T.press("Tile_FRIENDS")
	T.press("Go")
	check(#T.calls == 3 and T.last().name == "together", "WITH FRIENDS is the same page, set to together")
	T.press("Back")
	-- (the app gives it a window of its own: that opens, and the page doesn't)
	T.on.friends = function()
		table.insert(T.calls, { name = "friends", args = {} })
	end
	T.press("Tile_FRIENDS")
	check(#T.calls == 4 and T.last().name == "friends" and T.find("Tile_NEWLIFE") ~= nil and T.find("Go") == nil, "WITH FRIENDS opens the friends' window where there is one")
	T.on.friends = nil
	table.remove(T.calls)
	T.press("More_SPINS")
	T.press("TalentSpin")
	check(T.last().name == "talentSpin", "SPINS: the talent spin")
	T.press("NameSpin")
	check(T.last().name == "surnameSpin", "SPINS: the family name spin")
	-- ── 4. slots ──
	T.press("Back")
	T.press("Tile_LIVES")
	T.press("Slot_2")
	check(T.find("Go") ~= nil, "MY LIVES: a free place is the new life page")
	T.press("Back")
	T.press("Tile_LIVES")
	T.press("Slot_3")
	l = T.last()
	check(l.name == "slots" and l.args[1] == 3, "MY LIVES: pressing somebody goes on with them")
	check(T.find("Wipe_1") == nil and T.find("Wipe_2") == nil and T.find("Wipe_3") ~= nil, "only a slot with a life you aren't playing can be cleared")
	T.press("Wipe_3")
	check(T.last().name == "slots" and T.find("Sure_3") ~= nil and T.find("Keep_3") ~= nil, "it asks first")
	T.press("Keep_3")
	check(T.last().name == "slots" and T.find("Wipe_3") ~= nil, "and KEEP IT keeps it")
	T.press("Wipe_3")
	T.press("Sure_3")
	l = T.last()
	check(l.name == "wipe" and l.args[1] == 3 and l.args[2] == "Yun Ara, 61" and l.args[3] == "life3", "a second yes clears that slot and no other")
	check(#T.env.warnings == 0 and #T.env.errors == 0, "nothing failed" .. (if #T.env.warnings + #T.env.errors > 0 then ": " .. tostring(T.env.warnings[1] or T.env.errors[1]) else ""))
	-- (the opening again from the menu: the stage goes and comes back)
	T.title.hide()
	local Sky = T.env.load("BackdropSkyline")
	check(not Sky.held(), "INTRO: the title lets go of the camera while the opening plays")
	T.env.task.spawn(T.title.showAgain)
	T.env.run(3, 12)
	check(Sky.held() and T.title.stage and T.title.stage.ready(), "and stands again after it")
end

if failures > 0 then
	process.exit(1)
end
print("\nThe title says who you are, and every way on does what it says.")
