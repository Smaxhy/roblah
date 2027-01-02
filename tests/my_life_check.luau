--[[
	MY LIFE AND BACK (docs/GUI.md): the walked city and the life screen are one press apart, on the
	real server and client (tools/ui/rig.luau).
		lune run tests/my_life_check
	  1. MY LIFE is the first button of the city's corner, says BACK TO MY LIFE, and has a key
	  2. one press: out of the city, the life screen back, no menu and no question; how long it takes
	  3. ENTER CITY: standing where you stood, not at home; how long it takes
	  4. a new life starts at home; so does one that left from inside a home
	  5. in a fight one line says why not; inside a Gate it offers EXIT GATE
	  6. the menu has twelve entries, and no "Leave the city"
	  7. your front door has it too
	  8. in your car and after a taxi: the same spot; in a scene it waits for the end, then goes; down
	     on the ground it says so; every one of them ends with a player who can walk
	The times are the game's own waits (offline there is no network and nothing to stream in).
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local Loader = require("./loader")
States.pack = "BitLeveling"
-- (lune run tests/my_life_check phone: the same walk at a phone's size)
local DEVICE = require("@lune/process").args[1] or "pc"
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

Rig.run(h, function()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.name == "hud" then
			break
		end
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(2)
	pcall(h.dismissDaily)
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 1 })
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local V3, CF = h.roblox.Vector3, h.roblox.CFrame
	local Map = h.require(h.serverRoot.HunterLive.Map)
	-- (the rig has no ground to hit and no remote back to the server: both, here)
	local ground = nil
	Loader.globals.TestRaycast = function(from: any, dir: any)
		if ground and dir.Y < -100 then
			return { Position = V3.new(from.X, ground, from.Z), Normal = V3.new(0, 1, 0), Distance = from.Y - ground, Instance = nil }
		end
		return nil
	end
	local sent = {}
	h.roblox.implementMethod("RemoteEvent", "FireServer", function(_, action: any)
		table.insert(sent, action)
		if action == "leaveDungeon" then
			S.HunterLive.dungeons.leave(me)
		end
	end)
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function()
		local ok, err = pcall(HL.start)
		if not ok then
			check(false, "client/HunterLive starts", err)
		end
	end)
	h.vtask.spawn(function()
		local ok, err = pcall(h.require(h.clientRoot.Movement).start)
		if not ok then
			check(false, "client/Movement starts", err)
		end
	end)
	h.wait(1.5)
	local function walking(): boolean
		local ch = me.Character
		return HL.walking == true and ch ~= nil and ch:GetAttribute("HunterLive") == true
	end
	local function took(want: boolean): number
		local t = 0
		while walking() ~= want and t < 20 do
			h.wait(0.05)
			t += 0.05
		end
		return t
	end
	local function at(): Vector3
		return me.Character.PrimaryPart.Position
	end
	local function stand(pos: Vector3)
		me.Character:PivotTo(CF.new(pos))
		h.wait(0.2)
	end
	local function says(needle: string): boolean
		for _, d in h.realPlayerGui:GetDescendants() do
			if d:IsA("TextLabel") and h.visible(d) and string.find(d.Text, needle, 1, true) then
				return true
			end
		end
		return false
	end

	print("1. the button")
	h.actions.walkCity()
	local first = took(true)
	check(walking(), "ENTER CITY walks the city", first)
	h.wait(1)
	local b, m = h.find("Corner_life"), h.find("Corner_map")
	check(b ~= nil and h.visible(b), "MY LIFE is on the screen")
	if b and m then
		check(b.LayoutOrder < m.LayoutOrder and b.Size.X.Offset >= 90 and b.Size.Y.Offset >= 38, "it is the first of the corner's, and big enough for a thumb", string.format("%d %d %s", b.LayoutOrder, m.LayoutOrder, tostring(b.Size)))
		local word, age = b.Word.Text, b.Age.Text
		check(
			(word == "BACK TO MY LIFE" and age == "You are " .. tostring(h.state.life.age)) or (word == "BACK TO" and age == "MY LIFE"),
			"it says BACK TO MY LIFE, with your age where there is room",
			word .. " / " .. age
		)
		check(b.Face:FindFirstChildWhichIsA("ViewportFrame", true) ~= nil, "and the character's own face")
		check(b.Key.Text == (if DEVICE == "pc" then "N" else ""), "and its key (none on a phone)", b.Key.Text)
	end

	print("2. one press to your life")
	-- (on a street a good way from home)
	local street = Map.spawns[2] or Map.spawns[1]
	h.call("hwGuildHome", { op = "return" }) -- (a first walk starts in your flat: out of its door)
	h.wait(0.5)
	stand(street + V3.new(14, 3, 6))
	local spot = at()
	ground = spot.Y - 3
	-- (the life's own pills, STORE, MOD and ALERTS, lay right over it and took the press)
	h.wait(0.5)
	local bar, box = h.realPlayerGui.LifeSimQuickBar.QuickBar, h.realPlayerGui.LifeSimQuickBar.QuickCity
	check(not bar.Visible and box:FindFirstChild("QuickMod") ~= nil and (box.Position.X.Offset <= -326 or box.Position.X.Offset < 200), "nothing lies over it: the life's pills are put away, MOD stands to its left", tostring(box.Position))
	check(h.press("Corner_life"), "it can be pressed")
	local out = took(false)
	check(not walking() and me.Character == nil, "out of the city", out)
	check(out <= 0.5, string.format("in %.2f s of waits", out))
	local menu = h.find("CityMenu")
	check(menu == nil and not says("Are you sure"), "no menu and no question on the way")
	local hud = h.find("WalkCity")
	check(hud ~= nil and h.visible(hud), "the life screen is up, with ENTER CITY on it")

	print("3. and back where you stood")
	h.actions.walkCity()
	local back = took(true)
	check(walking(), "ENTER CITY", back)
	check(back <= 1.2, string.format("in %.2f s of waits", back))
	local d = at() - spot
	check(V3.new(d.X, 0, d.Z).Magnitude < 3, string.format("standing where you stood (%.1f studs off)", d.Magnitude))
	check(math.abs(d.Y) < 6, "on the ground", d.Y)
	local again = h.call("hwGuildHome", {})
	check(again and not again.inside, "on the street, not in the flat")
	print(string.format("  time  to your life %.2f s, back to the city %.2f s", out, back))

	print("4. home when it should be")
	h.wait(1)
	stand(Map.home + V3.new(0, 3, 0))
	h.call("hwGuildHome", { op = "flat" })
	h.wait(0.5)
	local inFlat = h.call("hwGuildHome", {})
	if inFlat and inFlat.inside then
		-- (the owner: "front door alos brings me to my life not the city")
		local toLife = nil
		for _, x in Loader.globals.workspace:GetDescendants() do
			if x:IsA("ProximityPrompt") and (x.Name == "LifePrompt" or x.ActionText == "My life") then
				toLife = x
			end
		end
		check(toLife == nil, "7. a front door leads to the city, never to your life")
		h.press("Corner_life")
		took(false)
		check(S.sessions[me].citySpot == nil, "left from inside: next time you start at home")
		h.actions.walkCity()
		took(true)
		h.wait(0.5)
	else
		check(false, "in the flat", inFlat and inFlat.error)
	end

	print("5. in a fight, and in a Gate")
	h.call("hwGuildHome", { op = "return" })
	h.wait(0.5)
	me.Character:SetAttribute("CombatUntil", Loader.globals.workspace:GetServerTimeNow() + 6)
	h.press("Corner_life")
	h.wait(0.3)
	check(walking() and says("In combat. Get clear for"), "in a fight you stay, and one line says why")
	me.Character:SetAttribute("CombatUntil", 0)
	h.wait(4)
	local inc = S.HunterLive.spawn({ rank = 1 })
	h.wait(0.5)
	stand(inc.pos + V3.new(6, 3, 6))
	h.call("hwRespond", { id = inc.id })
	h.wait(0.6)
	h.call("raidChoice", { mode = "solo" })
	h.wait(1.5)
	check(me.Character:GetAttribute("Dungeon") ~= nil, "inside a Gate")
	check(h.visible(h.find("Corner_life") or h.gui), "MY LIFE is still on the screen")
	h.press("Corner_life")
	h.wait(0.4)
	check(h.has("ExitGate"), "it offers EXIT GATE first")
	check(walking(), "and nothing has happened yet")
	h.pressText("LEAVE, AND BACK")
	took(false)
	check(not walking(), "LEAVE: out of the Gate and in your life, in one go")
	-- (and nothing of the Gate is left that keeps the life's windows from opening)
	h.wait(1.5)
	-- (what the Gate gave you comes first, and stays until you've read it)
	check(h.has("GateCard") and h.has("Ok"), "WHAT YOU GOT is up in your life")
	h.press("Ok")
	h.wait(0.4)
	check(not h.has("GateCard"), "OK puts it away")
	h.clearPending()
	h.actions.openHowTo()
	h.wait(0.6)
	check(h.has("Card6"), "and your life's windows open there")
	h.closeSheets()

	h.actions.walkCity()
	took(true)
	h.wait(0.6)
	h.press("Corner_menu")
	h.wait(0.3)
	local n = 0
	for _, x in h.realPlayerGui:GetDescendants() do
		if string.sub(x.Name, 1, 5) == "Menu_" and h.visible(x) then
			n += 1
		end
	end
	check(n == 12, "twelve entries (every key, and the kept monsters, came with January 2)", n)
	check(not says("Leave the city"), "and Leave the city isn't one of them")
	for _, id in { "skills", "friends", "map", "whatson" } do
		if not h.has("CityMenu") then
			h.press("Corner_menu")
			h.wait(0.3)
		end
		local ok = h.press("Menu_" .. id)
		h.wait(0.8)
		local open = if id == "skills" then h.has("ClassPages") elseif id == "friends" then h.has("FriendPages") elseif id == "map" then h.has("CityMap") else h.has("CityBattles")
		check(ok and open, "Menu, " .. id .. ": its page opens", ok)
		if id == "skills" then
			for _, t in { { "moves", "Loadout" }, { "tree", "ProgressionPanel" }, { "class", "LadderPanel" } } do
				h.press("Part_" .. t[1])
				h.wait(0.5)
				local f = h.find(t[2])
				check(f ~= nil and h.visible(f) and h.has("ClassPages"), "the tab opens " .. t[2])
			end
			h.require(h.clientRoot.UI.LadderPanel).close()
			h.wait(0.3)
			check(not h.has("ClassPages"), "closed: its tabs go too")
		elseif id == "friends" then
			for _, t in { { "here", "Together" }, { "invite", "TravelDesk" }, { "party", "PartySheet" } } do
				h.press("Part_" .. t[1])
				h.wait(0.5)
				check(h.has(t[2]) and h.has("FriendPages"), "the tab opens " .. t[2])
				-- (a short window hung in the middle of the screen, far under its own tabs)
				local strip, w = h.find("FriendPages"), h.find(t[2])
				local gap = if strip and w then (w:FindFirstChild("Window") or w).AbsolutePosition.Y - strip.AbsolutePosition.Y - strip.AbsoluteSize.Y else 999
				check(gap >= 0 and gap <= 24, "it hangs right under its tabs", gap)
			end
			h.require(h.clientRoot.UI.PartySheet).close()
			h.wait(0.3)
		else
			h.press("Close")
			h.wait(0.3)
		end
	end
	-- CLASS UPGRADES, in by the pill and by the menu, and out again
	print("7b. the class page: in, out, and to the trial")
	local Ladder = h.require(h.clientRoot.UI.LadderPanel)
	local pill = h.realPlayerGui:FindFirstChild("UpgradePrompt", true)
	pill = pill and h.wrap(pill)
	check(pill ~= nil, "there is an UPGRADE pill")
	if pill then
		pill.Visible = true
		pill.Activated:Fire({ KeyCode = "a press" }, 1)
		h.wait(0.5)
		local f = h.find("LadderPanel")
		check(f ~= nil and h.visible(f) and h.has("ClassPages"), "the pill opens the class page on the screen", string.format("open %s, where %s, seen %s", tostring(Ladder.isOpen()), tostring(h.realPlayerGui:FindFirstChild("LadderPanel", true) and h.realPlayerGui:FindFirstChild("LadderPanel", true):GetFullName()), tostring(f ~= nil)))
	end
	h.press("Close")
	h.wait(0.3)
	check(not Ladder.isOpen() and not h.has("LadderPanel") and not h.has("ClassPages"), "its X closes it, nothing stays over the city")
	check(h.press("Corner_menu"), "and the city takes presses again")
	h.wait(0.3)
	h.press("Corner_menu")
	h.wait(0.3)
	local call0, asked = nil, false
	Ladder.open(h.find("HunterLiveGui") or h.realPlayerGui.HunterLiveGui, {
		view = { ready = true, next = 1, nextMark = "S+", tier = 0, cap = 1, licensed = true, subs = {} },
		call = function(a)
			asked = a
			return { ok = true }
		end,
		onTrial = HL.goLife,
	})
	local _ = call0
	h.wait(0.3)
	h.press("Upgrade")
	took(false)
	check(asked == "hwUpTrial" and not walking() and not Ladder.isOpen(), "UPGRADE closes it and goes to your life, where the trial's card is")

	print("9. from everywhere else")
	local Layers = h.require(h.clientRoot.UI.Layers)
	local Cam = h.require(h.clientRoot.PlayerCamera)
	-- the life's own screen, whole: its layers on, nothing of the city over it
	local function whole(what: string)
		local main = h.realPlayerGui:FindFirstChild("LifeSimMain")
		local walk = h.find("WalkCity")
		local corner = h.find("CityCorner")
		local left = {}
		for _, e in Layers.list() do
			if e.kind ~= "card" and (not e.toggle or e.on) then
				table.insert(left, e.name)
			end
		end
		check(main ~= nil and main.Enabled and walk ~= nil and h.visible(walk) and not (corner and h.visible(corner)) and #left == 0 and not Cam.isOn(), what .. ": the life screen is whole", string.format("main %s, enter city %s, corner %s, left %s, camera %s", tostring(main and main.Enabled), tostring(walk ~= nil), tostring(corner and h.visible(corner)), table.concat(left, " "), tostring(Cam.isOn())))
	end
	local told = 0
	local function errors()
		for i = told + 1, math.min(#h.errors, told + 4) do
			local e = tostring(h.errors[i])
			if string.find(e, "GetTagged", 1, true) or string.find(e, "missing default value", 1, true) then
				continue -- (the rig's own gaps)
			end
			print("          error  " .. string.sub(string.gsub(tostring(h.errors[i]), "%s+", " "), 1, 700))
		end
		told = #h.errors
	end
	errors()
	local function home(what: string, press: (() -> any)?)
		if press then
			press()
		else
			h.press("Corner_life")
		end
		took(false)
		check(not walking(), what .. ": one press and you're in your life", HL.walking)
		whole(what)
		errors()
		h.clearPending()
		h.closeSheets()
	end
	local function city(what: string)
		h.actions.walkCity()
		took(true)
		h.wait(0.6)
		local ch = me.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		check(walking() and hum and hum.WalkSpeed > 0 and not ch.PrimaryPart.Anchored and Cam.isOn() and not Layers.up(), what .. ": and back in the city you can walk and look", string.format("%s speed %s camera %s window %s", tostring(walking()), tostring(hum and hum.WalkSpeed), tostring(Cam.isOn()), tostring(Layers.top() and Layers.top().name)))
	end
	if not walking() then
		city("first")
	end
	h.call("hwGuildHome", { op = "return" })
	-- with a window open: every one the entries can open
	local ids = {}
	for _, x in { "party", "map", "bag", "skills", "gear", "journal", "friends", "whatson", "guild", "association", "settings", "controls" } do
		table.insert(ids, x)
	end
	local opened = 0
	for _, id in ids do
		if not walking() then
			city(id)
		end
		stand(street + V3.new(14, 3, 6))
		h.wait(0.3)
		if not h.has("CityMenu") then
			h.press("Corner_menu")
			h.wait(0.3)
		end
		if h.press("Menu_" .. id) then
			h.wait(1)
			local top = Layers.top()
			if top and top.kind ~= "menu" then
				opened += 1
				local btn = h.find("Corner_life")
				check(btn ~= nil and h.visible(btn) or top.kind == "full", id .. " (" .. tostring(top.name) .. ") open: MY LIFE is still there")
				home(id .. " open")
			else
				Layers.clear()
				h.wait(0.3)
			end
		else
			Layers.clear()
			h.wait(0.3)
		end
	end
	check(opened >= 4, "windows tried", opened)
	if not walking() then
		city("windows")
	end
	-- in the air
	stand(street + V3.new(14, 90, 6))
	ground = street.Y
	home("flying")
	city("flying")
	check(math.abs(at().Y - street.Y) < 8, "you come back on the ground under where you flew", at().Y - street.Y)
	-- inside somebody's house, and inside a guild's hall: Homes.inside
	stand(Map.home + V3.new(0, 3, 0))
	h.call("hwGuildHome", { op = "flat" })
	h.wait(0.4)
	home("inside a building")
	city("inside a building")
	h.call("hwGuildHome", { op = "return" })
	-- an island
	local arcs = S.HunterLive.arcs
	if arcs and arcs.islandAt then
		local was = arcs.islandAt
		arcs.islandAt = function()
			return "test island"
		end
		home("on an island")
		arcs.islandAt = was
		city("on an island")
		h.call("hwGuildHome", { op = "return" })
	end
	-- after a Gate: cleared, and lost
	for _, how in { "won", "lost" } do
		h.wait(3)
		local g = S.HunterLive.spawn({ rank = 1 })
		h.wait(0.5)
		stand(g.pos + V3.new(6, 3, 6))
		h.call("hwRespond", { id = g.id })
		h.wait(0.6)
		h.call("raidChoice", { mode = "solo" })
		h.wait(1.5)
		local D = S.HunterLive.dungeons
		local inst = me.Character and me.Character:GetAttribute("Dungeon") ~= nil and D.of(me)
		check(inst ~= nil and inst ~= false, how .. ": inside a Gate")
		if inst then
			D.finish(inst, how)
			h.wait(3)
			-- (the way out, as a player takes it; the results come with the end)
			local btn = h.find("MyLife")
			check(btn ~= nil and h.visible(btn) and btn.Text == "BACK TO MY LIFE" and h.find("Continue") ~= nil and h.find("Continue").Text == (if how == "won" then "LEAVE THE GATE" else "STAY IN THE CITY"), how .. ": the results say BACK TO MY LIFE beside the other way on", btn and btn.Text)
			local t = 0
			home("a Gate " .. how, function()
				h.press("MyLife")
				h.wait(1)
				if h.has("ExitGate") then
					t = 1
				end
			end)
			check(t == 0, how .. ": with no question on the way")
			if walking() then
				S.HunterLive.dungeons.leave(me)
				h.wait(4)
				h.press("Corner_life")
				took(false)
			end
			city("a Gate " .. how)
		end
	end

	print("8. in your car, by taxi, in a scene, down")
	local function round(what: string)
		local from = at()
		ground = from.Y - 3
		h.press("Corner_life")
		took(false)
		check(not walking(), what .. ": MY LIFE goes")
		h.actions.walkCity()
		took(true)
		h.wait(0.3)
		local ch = me.Character
		local off = if ch then at() - from else V3.new(999, 0, 0)
		check(walking() and V3.new(off.X, 0, off.Z).Magnitude < 3, string.format("%s: back on the same spot (%.1f studs off), walking", what, V3.new(off.X, 0, off.Z).Magnitude))
	end
	h.actions.walkCity()
	took(true)
	h.wait(0.5)
	h.call("hwGuildHome", { op = "return" })
	local L = S.sessions[me].profile.Data.life
	L.gear = L.gear or {}
	L.gear.ride = "gw_ride_sports"
	stand((Map.spawns[3] or street) + V3.new(5, 3, 2))
	round("in your car")
	check(me.Character:GetAttribute("Ride") ~= nil, "the car is still yours to drive", me.Character:GetAttribute("Ride"))
	local stops = h.call("hwTravel", { list = true }).stops
	-- (a real taxi: the islands' boats head the list while they sail)
	local to = nil
	for _, q in stops do
		if q.id == "home" or q.id == "plaza" then
			to = to or q.id
		end
	end
	local r = h.call("hwTravel", { to = to })
	h.wait(0.5)
	check(r and r.ok ~= false, "a taxi", r and r.error)
	round("at the taxi's stop")
	local Cine = h.require(h.clientRoot.Cinematics)
	local active0 = Cine.active
	Cine.active = function()
		return true
	end
	h.press("Corner_life")
	h.wait(0.6)
	check(walking(), "in a scene: nothing is cut off")
	Cine.active = active0
	h.wait(0.6)
	check(not walking(), "and it goes by itself when the scene ends")
	h.actions.walkCity()
	took(true)
	check(walking(), "and back")
	h.wait(0.6)
	local hum = me.Character:FindFirstChildOfClass("Humanoid")
	hum.Health = 0
	h.press("Corner_life")
	for _ = 1, 30 do
		if says("You've fallen") then
			break
		end
		h.wait(0.1)
	end
	check(says("You've fallen"), "down: it says so in one line", string.format("%s %s %s", tostring(walking()), tostring(hum.Health), tostring(me.Character and me.Character:GetAttribute("Down"))))
	hum.Died:Fire()
	local t = 0
	while walking() and t < 40 do
		h.wait(0.5)
		t += 0.5
	end
	check(not walking(), string.format("and the city takes you out by itself (%.0f s)", t))
	finished = true
end, nil, 1500)

if not finished then
	check(false, "the check ran to the end")
end
if fails > 0 then
	print(string.format("\nmy_life_check: %d FAILED", fails))
	process.exit(1)
end
print("\nmy_life_check: every check passed")
