--[[
	THE MENU ALWAYS COMES UP, AND THE CREATOR ALWAYS WORKS (the owner's play-test of 65771fd: "intro
	bugs sometimes with menus that dont load", "character slezction and creation bugs").

	The real server and the real client app on the UI rig, with things going wrong on purpose:
	  1. the server is late, silent, broken or busy, for each question asked on the way in
	  2. each part of the way in breaks once (the app starts again) or for good (the rest goes on)
	  3. SLOTS while the server is slow: the page opens at once, says so, and can be tried again
	  4. the creator: every step forwards, backwards and fast; back and in again; a step that breaks;
	     BE BORN twice is one life; a birth scene that breaks still ends in the life
	  5. slots: another life, back again, another life in it, a slot cleared
	  6. a figure is shown whole or as a plain body, never half built (client/FigureReady)
	  8. all of it on a bad day: every question answered after 1.5 to 3 s, each answered with nothing
	     once, no meshes allowed, no memory for them. No panel without anything on it, no figure
	     without a limb, BE BORN and BACK work
	  9. one screen after the other: nothing of the loading screen, the opening, the title or the
	     creator is left in the next one, or takes a click in it
	  7. the entry script itself (init.client): the opening hanging or breaking, the app breaking

	(events are deferred and a new screen has no size in its first frame, as in a real place)

		lune run tests/start_safe_check [pc|phone] [sections, as 147: 1 always, it does the first start]
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Loader = require("./loader")
local Rig = require("../tools/ui/rig")
local h = Rig.boot(process.args[1] or "pc", { pack = "BitLeveling", liveCity = true })

h.Harness.asRoblox(process.env.PLAIN_RIG == nil)
local ENTRY = fs.readFile("src/client/init.client.luau") -- (read here: a read inside the virtual clock never comes back)

local fails, count = 0, 0
local function check(ok: any, msg: string, detail: any?)
	count += 1
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

-- ── the server, with its answers in our hands ──
local real: any, req: any = nil, nil
local rule: ((string, any) -> string?)? = nil -- (action, payload) -> nil (as it is), "silent", "late", "nil", "error", "busy"
local asked: { [string]: number } = {}
local function hook()
	req = h.sharedRoot:FindFirstChild("Remotes"):FindFirstChild("Request")
	real = h.callbacks[req]
	h.callbacks[req] = function(p, action, payload)
		asked[action] = (asked[action] or 0) + 1
		local how = rule and rule(action, payload)
		if how == "silent" then
			while true do
				h.vtask.wait(1000)
			end
		elseif how == "late" then
			h.vtask.wait(5)
		elseif how == "nil" then
			return nil
		elseif how == "error" then
			error("broken on purpose")
		elseif how == "busy" then
			return { ok = false, error = "Still working on your last move." }
		end
		return real(p, action, payload)
	end
end

local App: any, Boot: any
local function fresh()
	rule = nil
	pcall(App.reset)
	Boot.hello, Boot.asked = nil, false
	table.clear(asked)
end
-- as init.client does it: started, and started again when it broke before its first screen
local function start(): (boolean, any)
	local ok, err = false, "never ended"
	h.vtask.spawn(function()
		for _ = 1, 2 do
			ok, err = pcall(App.start)
			if ok then
				return
			end
			pcall(App.reset)
		end
	end)
	return ok, err
end
local function bind()
	h.ctx = App.ctx
	h.state = h.ctx and h.ctx.state
	h.actions = h.ctx and h.ctx.actions
end
local function menuUp(): boolean
	local t = h.find("BitLevelingTitle")
	return t ~= nil and (h.has("Play") or h.has("Tile_CONTINUE") or h.has("Tile_NEWLIFE"))
end
local function until_(fn: () -> any, max: number): number?
	local t0 = h.now()
	while h.now() - t0 < max do
		if fn() then
			return h.now() - t0
		end
		h.wait(0.1)
	end
	return nil
end

local LIMBS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local function worn(m: any): { boolean }
	local on: { [string]: boolean }, out = {}, {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			on[p:GetAttribute("Limb") or p.Name] = true
		end
	end
	for i, l in LIMBS do
		out[i] = on[l] == true
	end
	return out
end
local function bodies(): (number, number)
	-- (every picture of a person on the screen: how many show, how many of them lack a limb)
	local n, bad = 0, 0
	for _, m in h.realPlayerGui:GetDescendants() do
		if m:IsA("Model") and m.Name == "PlainBody" and not m:FindFirstChild("Torso") then
			-- (the same figure in Roblox's own parts, Hunter/GarbWedges: something of it on every limb)
			n += 1
			for _, l in worn(m) do
				bad += if l then 0 else 1
			end
			continue
		end
		if m:IsA("Model") and m:FindFirstChild("Head") and m:FindFirstChild("Torso") and m.Torso.CFrame.Y > -100 then
			n += 1
			for _, l in { "Left Arm", "Right Arm" } do
				if not m:FindFirstChild(l) then
					bad += 1
				end
			end
		end
	end
	return n, bad
end

-- (a panel big enough to be looked at, that shows nothing: no words, no picture, nobody)
local function blanks(): { string }
	local screenSize = { X = h.device.width, Y = h.device.height }
	local out = {}
	local function shows(d: any): boolean
		for _, x in d:GetDescendants() do
			if x:IsA("GuiObject") and h.visible(x) then
				if (x:IsA("TextLabel") or x:IsA("TextButton") or x:IsA("TextBox")) and ((x.Text ~= "" and x.TextTransparency < 0.9) or (x:IsA("TextBox") and x.PlaceholderText ~= "")) then
					return true
				elseif (x:IsA("ImageLabel") or x:IsA("ImageButton")) and x.Image ~= "" and x.ImageTransparency < 0.9 then
					return true
				elseif x:IsA("ViewportFrame") and x:FindFirstChildWhichIsA("BasePart", true) and x.ImageTransparency < 0.9 then
					return true
				end
			end
		end
		return false
	end
	-- (a picture drawn of plain shapes has no words: it is whole when most of its shapes are there)
	local function drawn(d: any): boolean
		local a = d
		while a and a ~= h.realPlayerGui do
			if a:GetAttribute("Drawn") then
				local n = 0
				for _, x in a:GetDescendants() do
					n += if x:IsA("GuiObject") and h.visible(x) then 1 else 0
				end
				return n >= 40
			end
			a = a.Parent
		end
		return false
	end
	for _, d in h.realPlayerGui:GetDescendants() do
		if d:IsA("Frame") or d:IsA("ScrollingFrame") then
			-- (a panel on a cut plate, Kit.plate: the panel is judged, not the pieces its ground is made of)
			if h.visible(d) and not (d.Parent and d.Parent.Name == "Plate") and (d.BackgroundTransparency < 0.4 or d:FindFirstChild("Plate") or d.Name == "Options" or d.Name == "Page") then
				local size = h.wrap(d).AbsoluteSize
				local ground = size.X >= screenSize.X * 0.9 and size.Y >= screenSize.Y * 0.9 -- (a backdrop: the whole screen is judged below)
				if size.X >= 150 and size.Y >= 110 and not ground and not shows(d) and not drawn(d) then
					table.insert(out, d:GetFullName():gsub("^.*PlayerGui%.", "") .. string.format(" (%d x %d)", size.X, size.Y))
				end
			end
		end
	end
	if not shows(h.realPlayerGui) then
		table.insert(out, "the whole screen")
	end
	return out
end

local function driver()
	local Pause = h.require(h.sharedRoot.Pause) -- (the start gives way every few steps, as on a slow computer)
	Pause.force = 3
	h.require(h.serverRoot).start()
	check(Pause.taken > 20 and not Pause.on, "the server's start gives way again and again, and is whole at the end", tostring(Pause.taken))
	hook()
	App, Boot = h.require(h.clientRoot.App), h.require(h.clientRoot.Boot)
	h.App = App
	h.wait(1)

	local only = process.args[2]
	local function section(n: string, fn: () -> ())
		if only == nil or string.find(only, n, 1, true) then
			fn()
		end
	end
	section("1", function()
	print("1. a server that's slow, silent or broken")
	do
		start()
		local t = until_(menuUp, 10)
		check(t ~= nil and t < 1.5, "nothing wrong: the menu is up at once", t)
		fresh()
		Boot.begin()
		h.wait(1)
		start()
		check(menuUp() and (asked.hello or 0) == 1 and (asked.openingDone or 0) == 1, "the save fetched ahead (client/Boot): the menu is up in the same moment, and the save was asked for once", asked.hello)
	end
	for _, how in { "late", "nil", "error", "busy" } do
		fresh()
		local n = 0
		rule = function(action)
			if action == "hello" then
				n += 1
				return if n <= 2 then how else nil
			end
			return nil
		end
		start()
		local w = until_(function()
			return h.has("BitLevelingTitle")
		end, 6)
		local t = until_(menuUp, 40)
		check(w ~= nil and t ~= nil, string.format("your save %s twice: something is on the screen in %.1f s, the menu %.1f s later", how, w or -1, t or -1))
	end
	do
		fresh()
		local dead = true
		rule = function(action)
			return if action == "hello" and dead then "silent" else nil
		end
		start()
		local w = until_(function()
			return h.has("TryAgain")
		end, 10)
		check(w ~= nil and w < 5 and not menuUp(), "your save never answers: the title with TRY AGAIN", w)
		h.wait(30)
		check(h.has("TryAgain") and h.press("TryAgain"), "it stays, and can be pressed")
		dead = false
		local t = until_(menuUp, 30)
		check(t ~= nil and until_(function()
			return not h.has("TryAgain")
		end, 2) ~= nil, "the server is back: the menu, and TRY AGAIN is gone", t)
	end
	for _, action in { "openingDone", "r6Get", "setFlag", "characterSlots", "setSetting" } do
		fresh()
		rule = function(a)
			return if a == action then "silent" else nil
		end
		start()
		local t = until_(menuUp, 10)
		bind()
		local open = t ~= nil and (h.press("Play") or h.press("Tile_NEWLIFE"))
		h.wait(0.4)
		local on = h.press("Go")
		h.wait(1)
		check(open and on and h.has("QuickStart"), action .. " never answers: the menu is up, and PLAY, CREATE MY CHARACTER still open the creator", t)
	end
	end)
	section("2", function()
	print("2. a part of the way in breaks")
	local PARTS: { any } = {
		{ "Hud", "build", once = true }, { "SidePanel", "build", once = true }, { "Alerts", "mount", once = true }, { "Screens", "loading", once = true },
		{ "Screens", "newLife" }, { "Screens", "death" }, { "QuickStart", "new" }, { "TitleMenu", "show" }, { "Logo", "build" },
		{ "TitleStage", "start", top = true }, { "Music", "start", top = true, once = true }, { "Music", "setMood", top = true },
	}
	for _, p in PARTS do
		local mod = h.require(if p.top then h.clientRoot[p[1]] else h.clientRoot.UI[p[1]])
		for _, always in (if p.once then { false } else { false, true }) do
			fresh()
			local keep, n = mod[p[2]], 0
			mod[p[2]] = function(...)
				n += 1
				if always or n == 1 then
					error(p[1] .. "." .. p[2] .. " broken on purpose")
				end
				return keep(...)
			end
			start()
			local t = until_(function()
				return menuUp() or h.findText("NEW LIFE") ~= nil or h.findText("PLAY") ~= nil
			end, 12)
			mod[p[2]] = keep
			check(t ~= nil and n > 0, string.format("%s.%s breaks %s: a menu still comes up", p[1], p[2], if always then "every time" else "once"), if n == 0 then "it was never called" else "no menu")
		end
	end
	end)
	section("3", function()
	print("3. SLOTS while the server is slow")
	do
		-- (slow from the start: the menu asks for the lives as it opens, and shows what it has at once)
		local slow = true
		fresh()
		rule = function(a)
			return if a == "characterSlots" and slow then "silent" else nil
		end
		start()
		until_(menuUp, 10)
		bind()
		local there = h.has("Tile_LIVES")
		check(h.press("Tile_LIVES") or h.press("More_MY LIVES"), "MY LIVES is pressed", there)
		h.wait(0.2)
		check(h.has("Page") and h.findText("Getting your lives") ~= nil, "the page is there at once and says it's waiting")
		local miss = until_(function()
			return h.has("SlotsAgain")
		end, 25)
		check(miss ~= nil, "no answer: it says so, with Try again", miss)
		slow = false
		h.press("SlotsAgain")
		h.wait(0.5)
		check(h.has("Slot_1"), "Try again brings the slots")
		h.press("Back")
		h.wait(0.3)
		check(h.has("Play") or h.has("Tile_CONTINUE"), "BACK is the menu again")
	end
	end)
	section("4", function()
	print("4. the creator")
	local births = 0
	do
		fresh()
		start()
		until_(menuUp, 10)
		bind()
		pcall(function()
			h.actions.setSetting("cutscenes", "off")
		end)
		check((h.press("Play") or h.press("Tile_NEWLIFE")), "PLAY")
		h.wait(0.3)
		h.press("Go")
		h.wait(4)
		local n, bad = bodies()
		check(n >= 1 and bad == 0, "your figure stands there, all its limbs on", string.format("%d figures, %d limbs missing", n, bad))
		local STEPS = { "where", "family", "body", "clothes", "extras", "when", "sins", "talent" }
		local function stepOk(id: string): boolean
			local opts = h.find("Options")
			return opts ~= nil and #opts:GetChildren() > 3 and not h.has("StepBroke")
		end
		for _, turn in { 1, -1 } do
			local bad2 = {}
			for i = if turn == 1 then 1 else #STEPS, if turn == 1 then #STEPS else 1, turn do
				if not h.press("Tab_" .. STEPS[i]) then
					table.insert(bad2, STEPS[i] .. " has no tab")
				end
				h.wait(0.2)
				if not stepOk(STEPS[i]) then
					table.insert(bad2, STEPS[i])
				end
			end
			check(#bad2 == 0, "every step " .. (if turn == 1 then "forwards" else "backwards") .. " has something on it", table.concat(bad2, ", "))
		end
		for i = 1, 40 do
			h.press("Tab_" .. STEPS[(i * 5) % #STEPS + 1])
			if i % 7 == 0 then
				h.press("RandomLook")
			end
			h.wait(0.02)
		end
		h.wait(4)
		n, bad = bodies()
		check(h.has("BeBorn") and stepOk("") and n >= 1 and bad == 0, "forty fast presses and RANDOM between them: one step shows, the figure is whole, BE BORN is there", n)
		-- a step that breaks
		local BR = h.require(h.clientRoot.UI.Kit)
		local sect = BR.caps
		BR.caps = function()
			error("broken on purpose")
		end
		h.press("Tab_family")
		h.press("Tab_where")
		h.wait(0.2)
		local broke = h.has("StepBroke") or h.has("StepAgain")
		BR.caps = sect
		check(broke and h.has("BeBorn"), "a step that breaks says so, and the rest of the creator stays")
		h.press("StepAgain")
		h.wait(0.3)
		check(not h.has("StepBroke") and h.has("Countries"), "Try again draws it")
		-- back and in again: what was made is still there
		h.press("RandomLook")
		local box = h.find("FirstName")
		box.Text = "Haneul"
		h.fire(box, "FocusLost", true)
		h.wait(4)
		h.press("Back")
		h.wait(1)
		check(menuUp(), "Back is the title")
		h.press("Play")
		h.press("Tile_NEWLIFE")
		h.wait(0.3)
		h.press("Go")
		h.wait(1)
		local b2 = h.find("FirstName")
		check(b2 ~= nil and b2.Text == "Haneul", "in again: the name (and the look) you had made are still there", b2 and b2.Text)
		-- the spins, then born twice
		h.press("Tab_family")
		h.wait(0.3)
		h.press("FamilySpin")
		h.wait(3.5)
		h.press("Tab_talent")
		h.wait(0.3)
		h.press("TalentSpin")
		h.wait(5)
		births = asked.newLife or 0
		local BRv = h.require(h.clientRoot.UI.BirthReveal)
		local play = BRv.play
		BRv.play = function()
			error("the birth scene is broken on purpose")
		end
		local born = h.find("BeBorn")
		h.press(born)
		h.press(born)
		h.wait(0.1)
		h.press(born)
		local t = until_(function()
			return h.state.life ~= nil and h.state.life.alive and not h.has("QuickStart")
		end, 20)
		BRv.play = play
		check((asked.newLife or 0) - births == 1, "BE BORN pressed three times is one birth", (asked.newLife or 0) - births)
		check(t ~= nil and h.state.cinema ~= true and h.serverLife() ~= nil, "the birth scene breaks: the life has begun all the same, and its screen is up", t)
		h.settle()
	end

	print("5. slots")
	do
		local first = h.serverLife()
		pcall(h.closeEvent)
		pcall(h.clearPending)
		h.closeSheets()
		h.actions.showMenu()
		h.wait(1)
		check(h.has("Tile_CONTINUE"), "the menu with a life: CONTINUE")
		local function slot(i: number)
			local _lives = h.press("Tile_LIVES") or h.press("More_MY LIVES")
			h.wait(0.6)
			local ok = h.press("Slot_" .. i)
			h.wait(1.2)
			return ok
		end
		-- (a new life: from its own button. The one you have waits, and nothing is lost by looking)
		local function newLife()
			h.press("Tile_NEWLIFE")
			h.wait(0.6)
			h.press("Go")
			h.wait(1.2)
			return h.has("QuickStart")
		end
		check(slot(2) and h.has("Go"), "a free place is the new life page")
		h.press("Back")
		h.wait(0.5)
		check(newLife(), "NEW LIFE opens the creator")
		local b = h.find("FirstName")
		check(b ~= nil and b.Text == "", "and nothing of the other slot's person is on it", b and b.Text)
		h.press("Back")
		h.wait(1)
		check(h.has("Tile_CONTINUE") and slot(1) and h.serverLife() ~= nil and h.serverLife().id == first.id and first.alive and not h.has("QuickStart"), "BACK, and your life is still there: the same life", h.serverLife() and h.serverLife().first)
		-- a second life in slot 2, then back, and that slot cleared
		h.actions.showMenu()
		h.wait(1)
		newLife()
		h.press("Tab_family")
		h.wait(0.3)
		h.press("FamilySpin")
		h.wait(3.5)
		h.press("Tab_talent")
		h.wait(0.3)
		h.press("TalentSpin")
		h.wait(5)
		h.press("BeBorn")
		h.wait(1)
		h.settle()
		h.wait(3)
		local second = h.serverLife()
		check(second ~= nil and second.id ~= first.id, "a second life is born")
		local kept = h.session().profile.Data.characterSlots
		kept = kept and kept["1"]
		check(kept ~= nil and kept.id == first.id and kept.alive == true and kept.age == first.age, "and the first one is kept, alive, as old as it was", kept and tostring(kept.alive))
		pcall(h.closeEvent)
		pcall(h.clearPending)
		h.closeSheets()
		h.actions.showMenu()
		h.wait(1)
		check(slot(1) and h.serverLife().id == first.id, "from one life to the other", h.state.lastError)
		h.actions.showMenu()
		h.wait(1)
		local _lives = h.press("Tile_LIVES") or h.press("More_MY LIVES")
		h.wait(0.5)
		h.press("Wipe_2")
		h.wait(0.2)
		h.press("Keep_2")
		h.wait(0.2)
		h.press("Wipe_2")
		h.wait(0.2)
		local sure = h.find("Sure_2")
		h.press(sure)
		h.press(sure)
		h.wait(0.6)
		local slots = h.session().profile.Data.characterSlots
		check(sure ~= nil and h.has("Slot_2") and not h.has("Wipe_2") and h.serverLife().id == first.id and (slots == nil or slots["2"] == nil), "KEEP IT keeps it; Delete, pressed twice, clears slot 2 once, and the life you play is untouched", string.format("button %s, slot row %s, still clearable %s, playing %s of %s and %s, kept %s", tostring(sure ~= nil), tostring(h.has("Slot_2")), tostring(h.has("Wipe_2")), tostring(h.serverLife() and h.serverLife().first), first.first, second.first, tostring(slots and slots["2"] ~= nil)))
		h.press("Back")
		h.wait(0.5)
		h.actions.showMenu()
		h.wait(1)
		h.press("Tile_CONTINUE")
		h.wait(0.5)
		check(h.state.life ~= nil and h.state.life.id == first.id and not h.has("BitLevelingTitle"), "CONTINUE is that life")
	end
	end)
	section("6", function()
	print("6. a figure is whole, or a plain body")
	do
		local FR = h.require(h.clientRoot.FigureReady)
		local Garb = h.require(h.sharedRoot.Hunter.GarbClient)
		local Rig6 = h.require(h.sharedRoot.Hunter.R6Rig)
		local Looks = h.require(h.sharedRoot.Hunter.Looks)
		local world = h.gui.Parent and Loader.globals.Instance.new("WorldModel")
		-- (as in Roblox: somebody is laying the clothes, and takes a second over it)
		local stats, ready = Garb.stats, Garb.ready
		Garb.stats = function()
			return { figures = { full = 0, mid = 0, far = 0, undressed = 1 } }
		end
		Garb.ready = true
		local m = Rig6.build(Looks.applyPreset(Looks.DEFAULT, "fighter_c"), { name = "One", rank = 3, class = "fighter" })
		local home = m:GetPivot().Position
		FR.present(world, m)
		local plain = world:FindFirstChild("PlainBody")
		local limbs = 0
		for _, l in if plain then worn(plain) else {} do
			limbs += if l then 1 else 0
		end
		h.wait(0.4)
		check(limbs == 6 and (m:GetPivot().Position - home).Magnitude > 50 and world:FindFirstChild("PlainBody") ~= nil, "still being dressed: a plain body of six limbs stands there, the other is out of sight", limbs)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("GarbMesh") ~= nil then
				d:SetAttribute("GarbDressed", true)
			end
		end
		h.wait(0.4)
		check((m:GetPivot().Position - home).Magnitude < 0.01 and world:FindFirstChild("PlainBody") == nil, "dressed: it takes the plain one's place", string.format("%d of %d pieces", FR.count(m)))
		local m2 = Rig6.build(Looks.applyPreset(Looks.DEFAULT, "mage_a"), { name = "Two", rank = 3, class = "mage" })
		FR.present(world, m2)
		h.wait(0.4)
		check(m.Parent ~= nil and (m:GetPivot().Position - home).Magnitude < 0.01 and world:FindFirstChild("PlainBody") == nil, "a new look on its way: the one you had stays till then")
		h.wait(4)
		check(m.Parent == nil and (m2:GetPivot().Position - home).Magnitude < 0.01, "never dressed: after three seconds it's shown as it is")
		Garb.stats, Garb.ready = stats, ready
	end
	end)
	section("8", function()
	print("8. a bad day")
	local Garb = h.require(h.sharedRoot.Hunter.GarbClient)
	local stats, ready, failed = Garb.stats, Garb.ready, Garb.failed
	local STEPS = { "where", "family", "body", "clothes", "extras", "when", "sins", "talent" }
	local DAYS: { any } = {
		{ "every answer takes 1.5 to 3 s", function()
			local n = 0
			return function()
				n += 1
				h.vtask.wait(1.5 + (n * 0.37) % 1.5)
				return nil
			end
		end },
		{ "each question is answered with nothing, once", function()
			local had = {}
			return function(action)
				if not had[action] then
					had[action] = true
					return "nil"
				end
				return nil
			end
		end },
		{ "no meshes allowed", function()
			Garb.failed = true
			return nil
		end },
		{ "no memory for meshes", function()
			Garb.stats = function()
				return { figures = { full = 0, mid = 0, far = 0, undressed = 1 } }
			end
			return nil
		end },
		{ "all of it together", function()
			local n, had = 0, {}
			Garb.stats = function()
				return { figures = { full = 0, mid = 0, far = 0, undressed = 1 } }
			end
			return function(action)
				n += 1
				h.vtask.wait(1.5 + (n * 0.37) % 1.5)
				if not had[action] then
					had[action] = true
					return "nil"
				end
				return nil
			end
		end },
	}
	for _, day in DAYS do
		fresh()
		h.session().life = nil
		pcall(function()
			h.session().profile.Data.life = nil
		end)
		rule = day[2]()
		local empty: { [string]: string } = {}
		local function seen(at: string)
			for _, b in blanks() do
				empty[b] = empty[b] or at
			end
		end
		local limbless = 0
		local function people(at: string)
			local n, bad = bodies()
			if bad > 0 or (n == 0 and at ~= "title" and at ~= "slots") then
				limbless += 1
				empty["nobody whole on the stage"] = at
			end
		end
		start()
		seen("the first frame")
		local up = until_(menuUp, 60)
		bind()
		seen("title")
		-- the slots, and back
		local _lives = h.press("Tile_LIVES") or h.press("More_MY LIVES")
		h.wait(0.1)
		seen("slots, asked")
		until_(function()
			return h.has("Slot_1") or h.has("SlotsAgain")
		end, 30)
		if h.has("SlotsAgain") then
			h.press("SlotsAgain")
			until_(function()
				return h.has("Slot_1")
			end, 30)
		end
		seen("slots")
		local slotsUp = h.has("Slot_1")
		h.press("Back")
		h.wait(0.5)
		local back1 = menuUp()
		-- the creator
		local _ = h.press("Play") or h.press("Tile_NEWLIFE")
		h.wait(0.3)
		seen("your new life")
		h.press("Go")
		h.wait(0.1)
		seen("the creator, its first moment")
		h.wait(1)
		people("the creator")
		for _, id in STEPS do
			h.press("Tab_" .. id)
			h.wait(0.05)
			seen(id .. ", its first moment")
			h.wait(0.4)
			seen(id)
			people(id)
		end
		h.press("Back")
		local back2 = until_(menuUp, 10) ~= nil
		local _ = h.press("Play") or h.press("Tile_NEWLIFE")
		h.wait(0.3)
		h.press("Go")
		h.wait(0.5)
		for _ = 1, 2 do -- (a spin that was answered with nothing says so, and you spin again)
			for _, w in { { "family", "FamilySpin", 9 }, { "talent", "TalentSpin", 11 } } do
				local b = h.find("BeBorn")
				if b and b:GetAttribute("Locked") then
					h.press("Tab_" .. w[1])
					h.wait(0.3)
					if h.has(w[2]) and not (w[1] == "family" and h.has("NextStep")) then
						h.press(w[2])
						h.wait(w[3])
					end
				end
			end
		end
		seen("talent, spun")
		local made = asked.newLife or 0
		local born = nil
		for _ = 1, 3 do -- (an answer that never came says so, and you press again)
			h.press("BeBorn")
			born = until_(function()
				return h.state and h.state.life ~= nil and h.state.life.alive and not h.has("QuickStart")
			end, 15)
			if born then
				break
			end
		end
		h.wait(1)
		seen("your life")
		rule = nil
		h.settle()
		local list = {}
		for what, at in empty do
			table.insert(list, what .. " at " .. at)
		end
		check(up ~= nil and slotsUp and back1 and back2, day[1] .. ": the menu, SLOTS, the creator, and BACK from each", string.format("menu %s, slots %s, back %s %s", tostring(up), tostring(slotsUp), tostring(back1), tostring(back2)))
		check(#list == 0, day[1] .. ": nothing empty on the way, and your figure whole", table.concat(list, "; "))
		check(born ~= nil and (asked.newLife or 0) - made <= 3, day[1] .. ": BE BORN begins the life", string.format("%s, asked %d times", tostring(born), (asked.newLife or 0) - made))
		Garb.stats, Garb.ready, Garb.failed = stats, ready, failed
		pcall(h.closeEvent)
		pcall(h.clearPending)
		h.closeSheets()
	end
	end)
	section("7", function()
	print("7. the entry script")
	do
		local LS = h.ui("LoadingScreen")
		local FR = h.require(h.clientRoot.FigureReady)
		local OC = h.require(h.clientRoot.OpeningSeven)
		local watch: (() -> ())? = nil -- (9: looked at every moment on the way in)
		local function boot(name: string, fault: (() -> (() -> ())?)?, max: number)
			fresh()
			for _, d in h.realPlayerGui:GetChildren() do
				if d.Name == "BitLevelingLoading" or d.Name == "BitLevelingRescue" or d.Name == "OpeningSevenGui" then
					d:Destroy()
				end
			end
			local undo = fault and fault()
			local env = table.clone(Loader.globals)
			env.script = h.clientRoot
			env.require = Loader.require
			local t0 = h.now()
			h.vtask.spawn(function()
				local ok, err = pcall(function()
					luau.load(ENTRY, { debugName = "init.client", environment = setmetatable(env, { __index = getfenv and getfenv() or nil }) } :: any)()
				end)
				if not ok then
					check(false, name .. ": the entry script ended with an error", err)
				end
			end)
			local first = h.has("BitLevelingLoading")
			local t = until_(function()
				if watch then
					watch()
				end
				return menuUp() and not h.has("BitLevelingLoading") and not h.has("BitLevelingRescue")
			end, max)
			if undo then
				undo()
			end
			return first, t, h.now() - t0
		end
		h.require(h.clientRoot.HunterLive).start = function() end
		local keep = OC.play
		-- (9) what takes a click now: every button in sight that no higher screen's cover lies over,
		-- by its screen
		local function takers(): { [string]: string }
			local covers, out = {}, {}
			local screens = {}
			for _, g in h.realPlayerGui:GetChildren() do
				if g:IsA("ScreenGui") and g.Enabled then
					table.insert(screens, g)
				end
			end
			for _, g in screens do
				for _, d in g:GetDescendants() do
					if d:IsA("GuiObject") and (d.Active or d:IsA("GuiButton")) and h.visible(d) then
						local size = h.wrap(d).AbsoluteSize
						if size.X >= h.device.width * 0.98 and size.Y >= h.device.height * 0.9 then
							covers[g] = true
							break
						end
					end
				end
			end
			for _, g in screens do
				local under = false
				for o in covers do
					under = under or (o ~= g and o.DisplayOrder > g.DisplayOrder)
				end
				if not under then
					for _, d in g:GetDescendants() do
						if d:IsA("GuiButton") and h.visible(d) then
							out[g.Name] = d:GetFullName():gsub("^.*PlayerGui%.", "")
						end
					end
				end
			end
			return out
		end
		local function only(names: { string }): string?
			local bad = {}
			for screen, what in takers() do
				if not table.find(names, screen) then
					table.insert(bad, what)
				end
			end
			return if #bad > 0 then table.concat(bad, ", ") else nil
		end
		local OPENING = { "OpeningSevenGui", "OpeningCutsceneGui", "BitLevelingLoading", "BitLevelingRescue", "BitLevelingCurtain", "TitleWipe" }
		local function pillOver(): string?
			local mine, pills = {}, {}
			for _, d in h.realPlayerGui:GetDescendants() do
				if d:IsA("GuiButton") and h.visible(d) then
					local w = h.wrap(d)
					local box = { d.Name, w.AbsolutePosition.X, w.AbsolutePosition.Y, w.AbsoluteSize.X, w.AbsoluteSize.Y }
					if d:FindFirstAncestor("LifeSimQuickBar") then
						table.insert(pills, box)
					elseif d:FindFirstAncestor("LifeSimMain") and not (w.AbsoluteSize.X >= h.device.width * 0.9) then
						table.insert(mine, box)
					end
				end
			end
			for _, a in pills do
				for _, b in mine do
					if a[2] < b[2] + b[4] - 1 and b[2] < a[2] + a[4] - 1 and a[3] < b[3] + b[5] - 1 and b[3] < a[3] + a[5] - 1 then
						return a[1] .. " over " .. b[1]
					end
				end
			end
			return nil
		end
		local function left(names: { string }): string?
			for _, n in names do
				if h.realPlayerGui:FindFirstChild(n) then
					return n
				end
			end
			-- (the wings themselves stay, off the screen: nobody of the opening is left in them)
			local wings = h.realPlayerGui:FindFirstChild("ActorsWings")
			local who = wings and wings:FindFirstChildWhichIsA("Humanoid", true)
			if who then
				return "ActorsWings, " .. who:GetFullName()
			end
			return nil
		end
		OC.play = function(o)
			o.reveal()
			h.vtask.wait(3)
			return true
		end
		-- (the rig has no street of its own: it stands at once)
		h.require(h.clientRoot.BackdropSkyline).isReady = function()
			return true
		end
		local steps, seen = {}, {}
		local count = FR.count
		FR.count = function(...)
			seen = { count(...) }
			return table.unpack(seen)
		end
		local set = LS.show
		LS.show = function(...)
			local ls = set(...)
			local s0, last, t0 = ls.set, nil, h.now()
			ls.set = function(f, text, ...)
				if text and text ~= last then
					last = text
					table.insert(steps, string.format("%s %.1f", text, h.now() - t0))
				end
				return s0(f, text, ...)
			end
			return ls
		end
		local first, t = boot("as it should be", nil, 60)
		LS.show = set
		print("9. one screen after the other")
		h.wait(1.5)
		check(left(OPENING) == nil, "at the title nothing of the loading screen or the opening is left", left(OPENING))
		-- (the opening itself, for real this time)
		OC.play = keep
		local sceneClick, sceneSeen = nil, false
		watch = function()
			if h.has("BitLevelingLoading") then
				sceneClick = sceneClick or only({ "BitLevelingLoading" })
			elseif h.realPlayerGui:FindFirstChild("OpeningSevenGui") then
				sceneSeen = true
				if not h.realPlayerGui.OpeningSevenGui.Dark.Active then
					return -- (its last half second, fading over a title that is up: the title's turn)
				end
				sceneClick = sceneClick or only({ "OpeningSevenGui" })
			end
		end
		local t9 = h.now()
		local _, tr = boot("the real opening", nil, 120)
		until_(function()
			watch()
			return left(OPENING) == nil
		end, 70)
		watch = nil
		print(string.format("        the opening %s, the menu after %.1f s", if sceneSeen then "had its turn" else "was left out", h.now() - t9))
		check(sceneClick == nil, "while it loads and while the opening plays nothing else takes a click", sceneClick)
		check(tr ~= nil and left(OPENING) == nil, "after the real opening none of it is left", left(OPENING))
		check(only({ "LifeSimMain", "LifeSimQuickBar" }) == nil, "at the title only the title takes clicks", only({ "LifeSimMain", "LifeSimQuickBar" }))
		check(pillOver() == nil, "at the title no pill (STORE, MOD) lies over a button of it", pillOver())
		local _ = h.press("Play") or h.press("Tile_NEWLIFE")
		h.wait(0.4)
		check(pillOver() == nil, "on YOUR NEW LIFE no pill lies over a button of it", pillOver())
		h.press("Go")
		h.wait(1.5)
		check(pillOver() == nil, "in the creator no pill lies over a button of it", pillOver())
		local titleLeft = nil
		for _, d in h.realPlayerGui:GetDescendants() do
			if d.Name == "BitLevelingTitle" and d:IsA("GuiObject") and h.visible(d) then
				titleLeft = d:GetFullName()
			end
		end
		check(h.has("QuickStart") and titleLeft == nil, "in the creator nothing of the title shows", titleLeft or "no creator")
		check(only({ "LifeSimMain", "LifeSimQuickBar" }) == nil, "in the creator nothing else takes clicks", only({ "LifeSimMain", "LifeSimQuickBar" }))
		OC.play = function(o)
			o.reveal()
			h.vtask.wait(3)
			return true
		end
		local KFD = h.require(h.sharedRoot.Hunter.KitFromData)
		local G = h.require(h.sharedRoot.Hunter.GarbClient)
		print(string.format("        your character: %s, clothes %s/%s", table.concat(seen, " of "), tostring(G.failed), tostring(G.ready)))
		FR.count = count
		print("        the kit: " .. tostring(KFD.state("kit")) .. ", " .. table.concat({ KFD.progress("kit") }, " "))
		print("        " .. table.concat(steps, ", "))
		check(first and t ~= nil and t >= 2 and t <= 18, string.format("the loading screen is up from the first frame, 2 s at least, and the menu after it (%.1f s)", t or -1), t)
		OC.play = function()
			error("broken on purpose")
		end
		local _, t2 = boot("a broken opening", nil, 60)
		check(t2 ~= nil, "the opening breaks: the menu comes up", t2)
		OC.play = function()
			while true do
				h.vtask.wait(1000)
			end
		end
		local _, t3 = boot("a hanging opening", nil, 120)
		check(t3 ~= nil and t3 < 100, "the opening never ends: the menu comes up a minute later", t3)
		OC.play = function(o)
			o.reveal()
			return true
		end
		local Hud = h.require(h.clientRoot.UI.Hud)
		local _, t4 = boot("the app breaking once", function()
			local b, n = Hud.build, 0
			Hud.build = function(...)
				n += 1
				if n == 1 then
					error("broken on purpose")
				end
				return b(...)
			end
			return function()
				Hud.build = b
			end
		end, 60)
		check(t4 ~= nil, "the app breaks on its way in: it starts again by itself", t4)
		-- (three times over: TRY AGAIN, pressed)
		local b, n = Hud.build, 0
		Hud.build = function(...)
			n += 1
			if n <= 2 then
				error("broken on purpose")
			end
			return b(...)
		end
		h.vtask.spawn(function()
			local w = until_(function()
				return h.has("BitLevelingRescue") or h.findText("SOMETHING DIDN'T LOAD") ~= nil
			end, 60)
			check(w ~= nil and h.press("TryAgain"), "it breaks again: \"Something didn't load\", and TRY AGAIN", w)
		end)
		local _, t5 = boot("the app breaking twice", nil, 90)
		Hud.build = b
		check(t5 ~= nil, "TRY AGAIN brings the menu", t5)
		OC.play = keep
		-- THE OWNER'S PICTURE (Jan 2): the city alone, no title, no PLAY. Whatever breaks the opening, the menu is there
		local Films = h.require(h.clientRoot.Films)
		local Guard = h.require(h.clientRoot.MenuGuard)
		local Logo = h.ui("Logo")
		local function off(): string?
			for _, n in { "LifeSimMain", "LifeSimSide", "LifeSimQuickBar", "LifeSimModal" } do
				local g = h.realPlayerGui:FindFirstChild(n)
				if not g or not g.Enabled then
					return n
				end
			end
			return nil
		end
		Guard.count = 0
		-- a film of our own in its place: as long, with a fault at a moment of it
		local make, play = Films.make, Films.play
		local quiet = nil
		for i, c in {
			{ "the film hangs with every screen hidden", function(o)
				Films.playing, Films.now = "bridge", { show = o.hud() }
				while true do
					h.vtask.wait(1000)
				end
			end },
			{ "the film breaks with every screen hidden", function(o)
				o.hud()
				error("broken on purpose")
			end },
			{ "the film's name breaks at its end", function(o)
				local back = o.hud()
				local b = Logo.build
				Logo.build = function()
					Logo.build = b
					error("broken on purpose")
				end
				pcall(o.onTime, 6.4)
				back()
				return true
			end },
			{ "SKIP, and its name breaks", function(o)
				local back = o.hud()
				local b = Logo.build
				Logo.build = function()
					Logo.build = b
					error("broken on purpose")
				end
				back()
				return false
			end },
		} do
			Films.make = function()
				return { name = "bridge", drop = function() end }
			end
			Films.play = function(_, o)
				return c[2](o)
			end
			local _, tb = boot(c[1], nil, 90)
			h.wait(2)
			Films.make, Films.play = make, play
			-- (the last two stand-ins leave a dark screen for six seconds, which the guard is right to end)
			quiet = if i == 2 then Guard.count else quiet
			check(tb ~= nil and off() == nil and left(OPENING) == nil and only({ "LifeSimMain", "LifeSimQuickBar" }) == nil, c[1] .. ": the menu is there, on and free to press (guard " .. Guard.count .. ")", string.format("%s s, off: %s, left: %s", tostring(tb), tostring(off()), tostring(left(OPENING))))
		end
		check(Guard.running and quiet == 0 and Guard.seen() ~= nil, "the menu's guard runs, and has nothing to do where the opening clears up itself", quiet)
		bind()
		-- each way the screen can go empty
		for _, c in {
			{ "the app's screen switched off", function()
				h.realPlayerGui.LifeSimMain.Enabled = false
			end },
			{ "the title lost", function()
				h.find("BitLevelingTitle"):Destroy()
			end },
			{ "the menu's frame hidden", function()
				h.find("BitLevelingTitle").Parent.Visible = false
			end },
			{ "every screen of the app gone", function()
				for _, n in App.LAYERS do
					local g = h.realPlayerGui:FindFirstChild(n)
					if g then
						g:Destroy()
					end
				end
			end },
		} do
			c[2]()
			local tg = until_(function()
				return menuUp() and Guard.seen() ~= nil
			end, 25)
			check(tg ~= nil, c[1] .. string.format(": the menu is back after %.1f s", tg or -1))
			h.wait(3)
		end
		-- and every button of the title leads somewhere
		bind()
		local n0, names = Guard.count, {}
		for _, d in h.find("BitLevelingTitle"):GetDescendants() do
			if d:IsA("GuiButton") and h.visible(d) then
				names[d.Name] = true
			end
		end
		for name in names do
			if name == "Tile_CITY" then
				continue -- (the walked city isn't started here)
			end
			if not menuUp() then
				App.ctx.actions.showMenu()
				h.wait(1)
			end
			h.press(name)
			h.wait(3)
			check(Guard.seen() ~= nil and Guard.count == n0, name .. ": something is on the screen after it", Guard.seen())
			App.ctx.actions.showMenu()
			h.wait(0.5)
		end
	end
	end)
end

local ended = false
local okRun, errRun = pcall(Rig.run, h, function()
	local ok, err = xpcall(driver, function(e)
		return tostring(e) .. "\n" .. debug.traceback()
	end)
	if not ok then
		check(false, "the test ran to its end", err)
	end
	ended = true
end)
if not okRun or not ended then
	check(false, "the rig ran to its end", errRun)
end
print(string.format("start_safe_check: %s", if fails == 0 then count .. " checks, 0 FAILED" else fails .. " FAILED"))
process.exit(if fails == 0 then 0 else 1)
