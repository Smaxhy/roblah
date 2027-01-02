--[[
	EVERY BUTTON ANSWERS, EVERY SCREEN CLOSES (the play-test: "guis not working properly").
		lune run tests/press_check                                   the life, the city and a Gate, on a laptop and a phone
		lune run tests/press_check -- --device phone --where city    one of them (life | city | gate)
		                              [--net slow | none]             opens them only, on a slow line or a dead one
		                              [--only bag]                    one screen of it
		                              [--fast 1]                      hasty hands: see below
		... --where title | creator                                 the main menu with its pages, the creator's steps
	On the real server and client. Each screen of that place is opened, and every button on it that can
	be seen and pressed is pressed once, from a fresh opening. Each must give something to SEE: the
	screen changes, or an answer comes. What moves by itself (a clock, a glow) is found first and
	doesn't count. In the real layout (tools/gui_render) a press in the middle of each of them, and of
	BACK TO MY LIFE, reaches that button and not something lying over it. Then the screen is closed with its X, with Backspace and with its own key, and what
	is on the screen is what was there before it opened.
	Pointing at a button and holding it down moves nothing else by a pixel ("menu breaks and shifts when
	u hover over"): nothing that a layout counts may change, a button in a row keeps its size, and
	one held by its middle may grow in place. (A UIScale, an AutomaticSize text's words and weight,
	a new thing in a list: Roblox's lists count all of them.)
	--net slow: every call takes 1.5 s; --net none: every call brings nothing. No window is ever
	blank: words at once, words after, and nothing that Roblox would fold up to no height.
	(a tab or a choice that is already the one chosen may stay as it is: it is dimmed or marked)
	--fast 1: every button is pressed twice in one frame and once more a moment later, and at every
	second one another screen is opened over what it opens. Never two windows at once, never a blank
	one, no error, and when all is closed nothing is left on the screen.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local args = {}
for i, a in process.args do
	if string.sub(a, 1, 2) == "--" then
		args[string.sub(a, 3)] = process.args[i + 1]
	end
end
if not args.device or not args.where then
	local bad = {}
	for _, d in if args.device then { args.device } else { "pc1366", "phone" } do
		for _, w in if args.where then { args.where } else { "life", "city", "gate" } do
			if not process.exec("lune", { "run", "tests/press_check", "--", "--device", d, "--where", w }, { stdio = "inherit" }).ok then
				table.insert(bad, d .. " " .. w)
			end
		end
	end
	if #bad > 0 then
		print("\npress_check FAILED: " .. table.concat(bad, ", "))
		process.exit(1)
	end
	print("\npress_check: every button answers and every screen closes")
	return
end

-- (as a real client: deferred signals, no AbsoluteSize in a thing's first frame. tests/harness)
if not args.easy then
	process.env.RIG_REAL = "1"
end
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local WHERE = args.where
local h = Rig.boot(args.device, { pack = "BitLeveling" })
local dev = Rig.DEVICES[args.device]
local TOUCH = dev.touch == true
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

local pages: { any } = {}
-- ── what can be seen ──
local NOT = { Ripple = true, Spinner = true, FocusRing = true }
local function eachSeen(fn: (any, string) -> ())
	local function down(o: any, path: string)
		for _, c in o:GetChildren() do
			if c:IsA("GuiObject") and c.Visible and not NOT[c.Name] then
				fn(c, path .. "/" .. c.Name)
				down(c, path .. "/" .. c.Name)
			elseif c:IsA("Folder") or c:IsA("CanvasGroup") then
				down(c, path)
			end
		end
	end
	for _, g in h.realPlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "LifeSimFX" then
			fn(g, g.Name)
			down(g, g.Name)
		end
	end
end
local function lookOf(o: any): string
	if o:IsA("ScreenGui") then
		return "on"
	end
	local c = o.BackgroundColor3
	local s = string.format("%.2f,%.2f,%.2f|%.2f|%.2f,%.0f,%.2f,%.0f", c.R, c.G, c.B, o.BackgroundTransparency, o.Size.X.Scale, o.Size.X.Offset, o.Size.Y.Scale, o.Size.Y.Offset)
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		local t = o.TextColor3
		s ..= string.format("|%s|%.2f,%.2f,%.2f", o.Text, t.R, t.G, t.B)
	elseif o:IsA("ScrollingFrame") then
		s ..= string.format("|%.0f", o.CanvasPosition.Y)
	end
	local st = o:FindFirstChildOfClass("UIStroke")
	if st then
		s ..= string.format("|%.2f|%.2f", st.Transparency, st.Color.R)
	end
	return s
end
local function look(): any
	local m = {}
	eachSeen(function(o)
		m[o] = lookOf(o)
	end)
	return m
end
-- what a layout counts, of everything on the screen
local function u2(v: any): string
	return string.format("%.3f,%.1f,%.3f,%.1f", v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset)
end
local function laidOut(): any
	local m = {}
	eachSeen(function(o)
		if o:IsA("ScreenGui") then
			return
		end
		local s = u2(o.Size) .. "|" .. u2(o.Position) .. "|" .. tostring(o.LayoutOrder) .. string.format("|%.1f", o.Rotation)
		if o.AutomaticSize.Name ~= "None" and (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) then
			s ..= "|" .. o.Text .. "|" .. tostring(o.TextSize) .. "|" .. tostring(o.FontFace)
		end
		for _, c in o:GetChildren() do
			if c:IsA("UIScale") then
				s ..= string.format("|scale %.4f", c.Scale)
			elseif c:IsA("UIPadding") then
				s ..= string.format("|pad %d %d %d %d", c.PaddingLeft.Offset, c.PaddingRight.Offset, c.PaddingTop.Offset, c.PaddingBottom.Offset)
			elseif c:IsA("UIListLayout") then
				s ..= string.format("|gap %d", c.Padding.Offset)
			elseif c:IsA("UIStroke") then
				s ..= string.format("|edge %.1f", c.Thickness)
			end
		end
		m[h.wrap(o)] = s -- (the proxy: Lune hands out a new value for the same instance each time)
	end)
	return m
end
local function inRow(o: any): boolean
	local p = o.Parent
	return p ~= nil and (p:FindFirstChildWhichIsA("UILayout") ~= nil or (p:IsA("GuiObject") and p.AutomaticSize.Name ~= "None"))
end
local function shortPath(o: any): string
	local out, p = {}, o
	while p and not p:IsA("ScreenGui") and #out < 4 do
		table.insert(out, 1, p.Name)
		p = p.Parent
	end
	return table.concat(out, "/")
end
local jumpy: any = {}
-- (only what is in the same window, or the same piece of the screen, can be pushed by it: a notice
-- arriving elsewhere, or the HUD's own bars, are not its doing)
local function pieceOf(o: any): any
	local at = o
	while at.Parent and not at.Parent:IsA("ScreenGui") and at.Parent:IsA("Instance") do
		at = at.Parent
	end
	return at
end
local function moved(a: any, b: any, btn: any): string?
	local okP, piece = pcall(pieceOf, btn)
	for o, s in b do
		if a[o] == s or jumpy[o] then
			continue
		end
		local okO, mine = pcall(pieceOf, o)
		if okP and okO and mine ~= piece then
			continue
		end
		local inLayer = false
		local p = o
		while p and p ~= btn do
			if p.Name == "MotionLayer" or (p.Name == "Art" and p.Parent and p.Parent.Name == "BitLevelingTitle") then -- (the title's picture lives by itself)
				inLayer = true
				break
			end
			p = p.Parent
		end
		if inLayer or o.Name == "Fill" or o.Name == "ComboNote" or o.Name == "Strip" or o.Name == "LightBar" or (o.Name == "Price" and o.Parent and o.Parent.Name == "Foot") then -- (a price hops when somebody bids)
			continue -- (the light and the ripple; a bar that fills; a name's reel coming to rest by itself; the title's bar of light, tests/hover_check)
		elseif a[o] == nil then
			if inRow(o) then
				return shortPath(o) .. " came into a row"
			end
		elseif o == btn and not inRow(o) and math.abs(o.AnchorPoint.X - 0.5) < 0.01 and math.abs(o.AnchorPoint.Y - 0.5) < 0.01 then
			continue -- (held by its middle and alone: it grows in place)
		else
			return shortPath(o) .. ": " .. a[o] .. " -> " .. s
		end
	end
	for o in a do
		if b[o] == nil and not jumpy[o] and pcall(function()
			return o.Parent.Name
		end) and inRow(o) then
			-- (another piece of the screen that folded by itself just then, like the tracker's title,
			-- has nothing to do with this button)
			local okO, mine = pcall(pieceOf, o)
			if not (okP and okO and mine ~= piece) then
				return shortPath(o) .. " left its row"
			end
		end
	end
	return nil
end
-- what Roblox would fold up: a frame that fits what it holds, holding only things sized by it
local function gives(o: any, axis: string): boolean
	for _, c in o:GetChildren() do
		if c:IsA("UIAspectRatioConstraint") or c:IsA("UISizeConstraint") then
			return true
		elseif c:IsA("UIGridLayout") then
			if c.CellSize[axis].Offset > 0 then
				return true
			end
		elseif c:IsA("Folder") then
			if gives(c, axis) then
				return true
			end
		elseif c:IsA("GuiObject") and c.Visible then
			local auto = c.AutomaticSize.Name
			if c.Size[axis].Offset > 0 then
				return true
			elseif auto == "XY" or auto == axis then
				if ((c:IsA("TextLabel") or c:IsA("TextButton") or c:IsA("TextBox")) and c.Text ~= "") or gives(c, axis) then
					return true
				end
			end
		end
	end
	return false
end
local function folded(root: any): { string }
	local out = {}
	eachSeen(function(o, path)
		if o:IsA("ScreenGui") or (root and o ~= root and not o:IsDescendantOf(root)) or o:IsA("ScrollingFrame") then
			return
		end
		local auto = o.AutomaticSize.Name
		for _, axis in { "X", "Y" } do
			if (auto == axis or auto == "XY") and o.Size[axis].Offset <= 0 and o.Size[axis].Scale <= 0 and not ((o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and o.Text ~= "") then
				local words = false
				for _, d in o:GetDescendants() do
					if d:IsA("TextLabel") and d.Text ~= "" then
						words = true
						break
					end
				end
				if words and not gives(o, axis) then
					table.insert(out, path .. " (" .. axis .. ")")
				end
			end
		end
	end)
	return out
end
-- the words in a window, without its own title, tabs and X
local FRAME_WORDS = { Title = true, Close = true, X = true, Key = true, Kicker = true, Sub = true }
local function wordsIn(root: any): { string }
	local out = {}
	eachSeen(function(o, path)
		if (root == nil or o:IsDescendantOf(root)) and (o:IsA("TextLabel") or o:IsA("TextButton")) and #o.Text > 2 and o.TextTransparency < 0.9 and not FRAME_WORDS[o.Name] and not string.find(path, "/Tab", 1, true) and not string.find(path, "LifeTabs", 1, true) and not string.find(path, "/Part_", 1, true) and not string.find(path, "Header", 1, true) then
			table.insert(out, (string.gsub(string.gsub(o.Text, "<[^>]+>", ""), "%s+", " ")))
		end
	end)
	return out
end
local restless: any = {}
local function differ(a: any, b: any, learn: boolean?): number
	local n = 0
	for o, s in b do
		if a[o] ~= s and not restless[o] then
			n += 1
			if learn and a[o] ~= nil then
				restless[o] = true
			end
		end
	end
	for o in a do
		if b[o] == nil and not restless[o] then
			n += 1
		end
	end
	return n
end
-- the windows, by their ScreenGui: what must be the same again once a screen has closed
-- (ChestPop: what an action brought; GateCard: how a Gate fought by dice went. Both come after a year or an action;
-- EventCard, Scrim: a Gate gone into from the DO list plays on its card; OpeningSevenGui: the opening seen again)
local HUDS = { ChestPop = true, GateCard = true, EventCard = true, Scrim = true, OpeningSevenGui = true, LifeSimBack = true, LifeSimFX = true, HunterShiftLock = true, HunterPostFx = true, Toasts = true, LifeSimToast = true, CrystalChip = true, JobTracker = true, UpgradePrompt = true, GuildWarHud = true, LiveEvents = true, FirstTips = true, MovementGui = true, HunterCombatHud = true, Alerts = true, CityCorner = true, Directions = true }
local function frames(): string
	local out = {}
	for _, g in h.realPlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and not HUDS[g.Name] then
			for _, c in g:GetChildren() do
				for _, x in if c.Name == "Column" then c:GetChildren() else { c } do
					if x:IsA("GuiObject") and x.Visible and (x.BackgroundTransparency < 0.98 or x:FindFirstChild("Plate") ~= nil) and not HUDS[x.Name] then
						table.insert(out, g.Name .. "." .. x.Name)
					end
				end
			end
		end
	end
	table.sort(out)
	return table.concat(out, " ")
end
local function textOf(b: any): string
	local t = if b:IsA("TextButton") then b.Text else ""
	if t == "" then
		for _, d in b:GetDescendants() do
			if d:IsA("TextLabel") and d.Text ~= "" and #d.Text > 1 then
				t = d.Text
				break
			end
		end
	end
	return string.sub(string.gsub(t, "%s+", " "), 1, 26)
end

local ok0, err0 = pcall(Rig.run, h, function()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.after then
			pcall(s.after, h)
		end
		if s.name == "hud" or (WHERE == "creator" and s.name == "creator") then
			break
		end
	end
	if WHERE ~= "creator" then
		h.waitFor(function()
			return h.state.life ~= nil and h.state.life.alive
		end, 30, "no life after the birth")
		h.wait(2)
		pcall(h.dismissDaily)
		h.admin({ op = "stat", stat = "age", value = 24 })
		h.admin({ op = "rank", rank = 2 })
		h.admin({ op = "money", amount = 50000 })
		h.clearPending()
	end
	h.closeSheets()
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local V3, CF = h.roblox.Vector3, h.roblox.CFrame
	local Map = h.require(h.serverRoot.HunterLive.Map)
	-- (nothing reaches the server from here but the way out of a Gate)
	h.roblox.implementMethod("RemoteEvent", "FireServer", function(_, action: any)
		if action == "leaveDungeon" then
			S.HunterLive.dungeons.leave(me)
		end
	end)
	local HL = h.require(h.clientRoot.HunterLive)
	local Layers = h.ui("Layers")
	local Notices = h.require(h.clientRoot.Notices)
	local Binds = h.require(h.clientRoot.Binds)
	h.ui("FirstTips").stop()
	if WHERE ~= "creator" then
		h.vtask.spawn(function()
			local ok, err = pcall(HL.start)
			check(ok, "client/HunterLive starts", err)
		end)
	end
	h.vtask.spawn(function()
		pcall(h.require(h.clientRoot.Movement).start)
	end)
	h.wait(1.5)
	local A = h.actions
	local answers = 0
	local toast0 = h.ctx.toast
	h.ctx.toast = function(...)
		answers += 1
		return toast0(...)
	end
	local answer0 = Notices.answer
	Notices.answer = function(...)
		answers += 1
		return answer0(...)
	end

	local function key(name: string)
		local uis = h.service("UserInputService")
		local code = h.roblox.Enum.KeyCode[name]
		uis.InputBegan:Fire({ UserInputType = h.roblox.Enum.UserInputType.Keyboard, UserInputState = h.roblox.Enum.UserInputState.Begin, KeyCode = code, Position = V3.new(0, 0, 0) }, false)
		h.wait(0.05)
		uis.InputEnded:Fire({ UserInputType = h.roblox.Enum.UserInputType.Keyboard, UserInputState = h.roblox.Enum.UserInputState.End, KeyCode = code, Position = V3.new(0, 0, 0) }, false)
	end
	local street = (Map.spawns[2] or Map.spawns[1]) + V3.new(14, 3, 6)
	local function clean()
		for _ = 1, 8 do
			local top = Layers.top()
			if not top then
				break
			end
			if top.kind == "card" then
				h.clearPending()
			elseif top.kind == "results" or top.kind == "scene" then
				h.wait(1)
				if Layers.top() == top and top.close then
					pcall(top.close)
				end
			elseif not Layers.back() then
				Layers.clear()
			end
			h.wait(0.3)
		end
		h.closeSheets()
		Layers.clear()
		Notices.clear()
		h.wait(0.3)
	end
	-- back to where the screens of this place are opened from
	local function ready()
		if WHERE == "creator" then
			clean()
			for _ = 1, 3 do
				if h.has("QuickStart") then
					break
				end
				if not h.pressText("CREATE MY CHARACTER") then
					local _ = h.press("Play") or h.press("Tile_NEWLIFE") or h.press("Back")
				end
				h.wait(1)
			end
			if not h.has("QuickStart") then
				error("the creator can't be reached any more")
			end
			return
		end
		if not (h.state.life and h.state.life.alive) then
			error("the life ended")
		end
		clean()
		h.clearPending()
		if WHERE == "title" then
			A.showTitleMenu(true)
			h.wait(1.2)
		elseif WHERE == "life" then
			if HL.walking then
				h.press("Corner_life")
				h.wait(1.5)
				-- (one of the buttons led into a Gate: once its entrance is over it asks first, and leaving
				-- is the answer)
				for _ = 1, 60 do
					if not HL.walking then
						break
					end
					eachSeen(function(o)
						if o:IsA("GuiButton") and string.find(textOf(o), "LEAVE, AND BACK", 1, true) then
							h.fire(h.wrap(o), "Activated")
						end
					end)
					h.wait(0.5)
				end
				h.wait(1)
				h.clearPending()
			end
			if A.pressHome then
				A.pressHome()
			end
		else
			if not HL.walking then
				A.walkCity()
				h.wait(1.8)
				h.call("hwGuildHome", { op = "return" })
			end
			local ch = me.Character
			if WHERE == "city" then
				if ch and ch:GetAttribute("Dungeon") == nil and ch.PrimaryPart then
					ch:PivotTo(CF.new(street))
				end
			elseif ch and ch:GetAttribute("Dungeon") == nil then
				local inc = S.HunterLive.spawn({ rank = 1 })
				h.wait(0.4)
				ch:PivotTo(CF.new(inc.pos + V3.new(6, 3, 6)))
				h.call("hwRespond", { id = inc.id })
				h.wait(0.6)
				h.call("raidChoice", { mode = "solo" })
				h.wait(2.5)
			end
		end
		h.wait(0.4)
	end

	local function menu(id: string)
		return function()
			HL.menu.press(id)
		end
	end
	local SCREENS: { any } = {}
	if WHERE == "title" then
		SCREENS = { { "the main menu", function() end, page = true } }
		for _, x in { { "with friends", "Tile_FRIENDS" }, { "new life", "Tile_NEWLIFE", "Play" }, { "my lives", "Tile_LIVES", "More_MY LIVES" }, { "character", "More_CHARACTER" }, { "spins", "More_SPINS" }, { "legacy", "More_LEGACY" }, { "settings", "More_SETTINGS" } } do
			table.insert(SCREENS, { x[1], function()
				assert(h.press(x[2]) or (x[3] and h.press(x[3])), "no " .. x[2])
			end, title = true })
		end
	elseif WHERE == "creator" then
		for _, x in { "where", "family", "body", "clothes", "extras", "when", "sins", "talent" } do
			table.insert(SCREENS, { "step " .. x, function()
				assert(h.press("Tab_" .. x), "no step " .. x)
			end, page = true })
		end
	elseif WHERE == "life" then
		SCREENS = {
			{ "the life screen", function() end, page = true },
			{ "activities", function() A.openActivities() end, part = not TOUCH },
			{ "life", function() A.openLife() end },
			{ "goals", function() A.openGoals() end },
			{ "crew", function() A.openCrew() end },
			{ "rankings", function() A.openRankings() end },
			{ "store", function() A.openStore() end },
			{ "news", function() A.openNews() end },
			{ "how to play", function() A.openHowTo() end },
			{ "guide", function() A.openGuide() end },
			{ "gear", function() A.openGear() end },
			{ "forge", function() A.openForge() end },
			{ "association", function() A.openAssociation() end },
			{ "places", function() A.openPlaces() end },
			{ "auction", function() A.openAuctionHouse() end },
			{ "party", function() A.openParty() end },
			{ "wardrobe", function() A.openWardrobe() end },
			{ "menu", function() A.openMenu() end },
			{ "more", function() A.openMorePanel() end, part = not TOUCH },
			{ "family", function() A.openFamily() end, part = not TOUCH },
			{ "story", function() A.openStory() end, part = not TOUCH },
			{ "you", function() A.openYouPanel() end, part = not TOUCH },
		}
	elseif WHERE == "city" then
		SCREENS = {
			{ "the city itself", function() end, page = true },
			{ "menu", function() HL.menu.toggle() end, key = "menu" },
			{ "map", menu("map"), key = "map" },
			{ "bag", menu("bag"), key = "bag" },
			{ "skills", menu("skills"), key = "progress" },
			{ "moves", function() HL.openLoadout() end, key = "loadout" },
			{ "friends", menu("friends") },
			{ "work", menu("work") },
			{ "what's on", menu("whatson") },
			{ "news", menu("news") },
			{ "settings", menu("settings") },
			{ "strings", menu("strings") },
			{ "gear", function() HL.openGear() end },
			{ "forge", function() A.openForge() end },
			{ "association", function() A.openAssociation() end },
			{ "auction", function() A.openAuctionHouse() end },
		}
	else
		SCREENS = {
			{ "the Gate itself", function() end, page = true },
			{ "menu", function() HL.menu.toggle() end, key = "menu" },
			{ "bag", menu("bag"), key = "bag" },
			{ "moves", menu("moves"), key = "loadout" },
			{ "strings", menu("strings") },
			{ "keys", menu("keys") },
			{ "guilds", menu("guild") },
			{ "settings", menu("settings") },
		}
	end
	-- (these end the life, the visit or the test itself; each has its own check)
	local LEAVES = { BeBorn = "start_safe_check", Tile_CONTINUE = "title_check", Tile_CITY = "my_life_check", Corner_life = "my_life_check", WalkCity = "my_life_check", Menu_life = "my_life_check", Menu_title = "title_check", AgeUp = "buttons_check", QuickMod = "admin_ui_check", QuickStore = "store" }
	local function leaves(b: any): boolean
		local t = string.lower(textOf(b))
		return LEAVES[b.Name] ~= nil or string.find(t, "end this life", 1, true) ~= nil or string.find(t, "abandon", 1, true) ~= nil or string.find(t, "main menu", 1, true) ~= nil or string.find(t, "delete", 1, true) ~= nil or string.find(t, "new life", 1, true) ~= nil or string.find(b.Name, "^Adm") ~= nil
	end
	-- every button that can be seen on this screen, once a kind: { key, n }
	local function buttons(root: any?): { any }
		local out, seen, byName = {}, {}, {}
		eachSeen(function(o, path)
			if not o:IsA("GuiButton") or not o.Active or o:GetAttribute("Disabled") then
				return
			end
			if root and o ~= root and not o:IsDescendantOf(root) then
				return
			end
			if string.find(o.Name, "Scrim") or string.find(path, "TouchGui", 1, true) or leaves(o) then
				return
			end
			-- (a dead area that only catches presses: a panel's own surface)
			local size = h.wrap(o).AbsoluteSize
			if size.X > dev.width * 0.8 and size.Y > dev.height * 0.7 then
				return
			end
			local k = path .. "|" .. textOf(o)
			local kind = string.gsub(path, "%d+", "#")
			byName[kind] = (byName[kind] or 0) + 1
			seen[k] = (seen[k] or 0) + 1
			if byName[kind] <= 3 and seen[k] == 1 then
				table.insert(out, { key = k, path = path, text = textOf(o), name = o.Name })
			end
		end)
		return out
	end
	-- the same one after opening it again: by its place and words, or its place alone (its words may
	-- say something new by now)
	local function find(want: any): any
		local got, near = nil, nil
		eachSeen(function(o, path)
			if not got and path == want.path and o:IsA("GuiButton") then
				if textOf(o) == want.text then
					got = o
				elseif not near and o.Active then
					near = o
				end
			end
		end)
		return got or near
	end
	local function rootOf(s: any): any
		if s.page then
			return nil
		end
		local top = Layers.top()
		if not top then
			-- (a phone's own pages slide in from the side: UI/SidePanel's drawer)
			local drawer = nil
			eachSeen(function(o)
				if o.Name == "Drawer" and o.Parent and o.Parent:FindFirstChild("DrawerScrim") and o.Parent.DrawerScrim.Visible then
					drawer = o
				end
			end)
			return drawer
		end
		return top and h.realOf[top.frame] or (top and top.frame)
	end

	for _, s in SCREENS do
		if args.only and not table.find(string.split(args.only, ","), s[1]) then
			continue
		end
		print(WHERE .. " / " .. s[1])
		ready()
		local before = frames()
		local words0 = if WHERE == "title" then table.concat(wordsIn(nil), "|") else ""
		if args.net then
			h.net.delay = if args.net == "slow" then 1.5 else 0.2
			h.net.none = args.net == "none"
			h.vtask.spawn(function()
				local ok, err = pcall(s[2])
				check(ok, "it opens", err)
			end)
			local first, last, fold = nil, nil, nil
			for _, t in { 0.4, 1.2, 4 } do
				h.wait(t)
				local top = Layers.top()
				local w = if top or s.page then wordsIn(rootOf(s)) elseif frames() ~= before or WHERE == "life" then wordsIn(nil) else {}
				first = first or w
				last = w
			end
			local top = Layers.top()
			fold = folded(rootOf(s))
			h.net.delay, h.net.none = nil, nil
			check(#first > 0, "words in it at once", if top then top.name else "nothing came up")
			local some = table.concat(last, " · ")
			check(#last > 1 or #some > 24, "and after", some)
			local waits = nil
			for _, x in last do
				if string.find(x, "^Loading") or string.find(x, "ing [%a%s]+%.%.%.$") then
					waits = x
				end
			end
			check(not waits, "it isn't still waiting", waits)
			check(#fold == 0, "nothing in it folds up", table.concat(fold, "  "))
			print("          at once: " .. string.sub(table.concat(first, " · "), 1, 110))
			print("          after:   " .. string.sub(some, 1, 170))
			continue
		end
		local function open(): any
			-- (the page before may have started the intro again: it's watched to its end first)
			for _ = 1, 120 do
				if not h.realPlayerGui:FindFirstChild("OpeningSevenGui") then
					break
				end
				h.wait(1)
			end
			local ok, err = pcall(s[2])
			h.wait(1)
			if not ok then
				check(false, s[1] .. " opens", err)
				return false
			end
			return true
		end
		if not open() then
			continue
		end
		local top = Layers.top()
		if not s.page and not top and frames() == before and WHERE ~= "life" and (WHERE ~= "title" or table.concat(wordsIn(nil), "|") == words0) then
			-- (what the title opens as a whole screen of its own, a new life or who comes back, is no window)
			check(false, "it opens", "nothing came up")
			continue
		end
		local root = rootOf(s)
		-- (laid out later, all of them in one go)
		local at = nil
		if root then
			local names, o = {}, root
			while o and not o:IsA("ScreenGui") do
				table.insert(names, 1, o.Name)
				o = o.Parent
			end
			at = (if o then o.Name .. "." else "") .. table.concat(names, ".")
		end
		table.insert(pages, { name = string.gsub(s[1], "[^%w]+", "-"), title = s[1], at = at, json = Rig.dump(h, s[1], "press_check") })
		if s[1] == "bag" and not TOUCH then
			-- (the page is drawn before Roblox has measured it: it took itself for a phone's)
			local slots = h.find("WornSlots")
			local w = slots and h.wrap(slots).AbsoluteSize.X or 0
			check(w > 0 and w < 720, "on a laptop it has a laptop's two sides", w)
		end
		if args.look then
			-- (--look 1: only what it looks like, for a picture)
			pcall(Layers.clear)
			h.wait(0.5)
			continue
		end
		-- what moves by itself
		restless, jumpy = {}, {}
		local a, la = look(), laidOut()
		for _ = 1, 4 do
			h.wait(0.6)
			local b = look()
			differ(a, b, true)
			a = b
			local lb = laidOut()
			for o, v in lb do
				if la[o] ~= v then
					jumpy[o] = true
				end
			end
			la = lb
		end
		local list = buttons(root)
		if args.fast then
			local odd = {}
			-- (three of a kind are enough: a wardrobe's two hundred tiles are one button)
			local kinds, some = {}, {}
			for _, x in list do
				local kind = string.gsub(string.gsub(x.name, "_.*$", ""), "%d+", "")
				kinds[kind] = (kinds[kind] or 0) + 1
				if kinds[kind] <= 3 then
					table.insert(some, x)
				end
			end
			list = some
			-- (a page with dozens is built anew for each: enough of them, spread over the whole page)
			if #list > 24 then
				local some = {}
				for k = 1, 24 do
					table.insert(some, list[1 + math.floor((k - 1) * (#list - 1) / 23)])
				end
				list = some
			end
			for i, x in list do
				ready()
				open()
				local b = find(x)
				if not b then
					continue
				end
				local w = h.wrap(b)
				local e0 = #h.errors
				local function hit()
					pcall(h.fire, w, "MouseButton1Down")
					pcall(h.fire, w, "MouseButton1Up")
					pcall(h.fire, w, "Activated")
					pcall(h.fire, w, "MouseButton1Click")
				end
				hit()
				hit()
				h.wait(0.06)
				if pcall(function()
					return b.Parent.Name
				end) and h.visible(w) then
					hit()
				end
				local other = if i % 2 == 0 and #SCREENS > 1 then SCREENS[2 + (i // 2) % (#SCREENS - 1)] else nil
				if other then
					pcall(other[2])
				end
				h.wait(1.6)
				local who = x.name .. " '" .. x.text .. "'" .. (if other then " and then " .. other[1] else "")
				local shown = {}
				for _, e in Layers.list() do
					if e.kind ~= "scene" and e.kind ~= "mod" and not e.hidden and (not e.toggle or e.on) and h.visible(e.frame) then
						table.insert(shown, e.name)
					end
				end
				if #shown > 1 then
					table.insert(odd, who .. ": two at once: " .. table.concat(shown, " "))
				end
				local up = Layers.top()
				if up and up.kind ~= "scene" and h.visible(up.frame) then
					local r = h.realOf[up.frame] or up.frame
					h.wait(0.8)
					if #wordsIn(r) == 0 then
						table.insert(odd, who .. ": a blank window, " .. up.name)
					end
				end
				for k = e0 + 1, #h.errors do
					local e = tostring(h.errors[k])
					if not string.find(e, "missing default value", 1, true) and not string.find(e, "of CollectionService", 1, true) and not string.find(e, "malformed property info", 1, true) and not string.find(e, "of Camera ", 1, true) and not string.find(e, "of Camera\n", 1, true) then
						table.insert(odd, who .. ": " .. string.sub(string.gsub(e, "%s+", " "), 1, 420))
						break
					end
				end
				ready()
				h.wait(0.4)
				local now = frames()
				if WHERE == "title" and not h.has("Tile_LIVES") then
					table.insert(odd, who .. ": and the main menu doesn't come back")
					break
				end
				if now ~= before then
					table.insert(odd, who .. ": left on the screen: [" .. now .. "] was [" .. before .. "]")
					before = now
				end
			end
			check(#odd == 0, string.format("%d buttons in hasty hands", #list), #odd)
			for _, d in odd do
				print("          hasty  " .. d)
			end
			table.remove(pages)
			continue
		end
		local dead, gone, stuck, broke, shifts = {}, 0, {}, {}, {}
		check(#wordsIn(root) > 0, "there are words in it")
		local fold = folded(root)
		check(#fold == 0, "nothing in it folds up", table.concat(fold, "  "))
		local errs0 = #h.errors
		local fresh = true
		for _, x in list do
			if not fresh then
				ready()
				open()
			end
			fresh = false
			local b = find(x)
			if not b then
				gone += 1
				continue
			end
			local w = h.wrap(b)
			-- pointed at, then held down: nothing else moves
			local l0 = laidOut()
			if not TOUCH then
				pcall(h.fire, w, "MouseEnter")
				h.wait(0.3)
				local why = moved(l0, laidOut(), w)
				if why then
					table.insert(shifts, x.name .. " '" .. x.text .. "' pointed at: " .. why)
				end
			end
			pcall(h.fire, w, "MouseButton1Down")
			h.wait(0.08)
			local why = moved(l0, laidOut(), w)
			if why then
				table.insert(shifts, x.name .. " '" .. x.text .. "' held: " .. why)
			end
			pcall(h.fire, w, "MouseButton1Up")
			pcall(h.fire, w, "MouseLeave")
			h.wait(0.3)
			local was, n0, e0 = look(), answers, #h.errors
			pcall(h.fire, w, "Activated")
			pcall(h.fire, w, "MouseButton1Click")
			local saw = false
			for _ = 1, 6 do
				h.wait(0.3)
				if answers > n0 or differ(was, look()) > 0 then
					saw = true
					break
				end
			end
			for i = e0 + 1, #h.errors do
				-- (what this harness has no stand-in for is not the game's error)
				local e = tostring(h.errors[i])
				if not string.find(e, "missing default value", 1, true) and not string.find(e, "of CollectionService", 1, true) and not string.find(e, "malformed property info", 1, true) and not string.find(e, "of Camera ", 1, true) and not string.find(e, "of Camera\n", 1, true) then
					table.insert(broke, x.name .. " '" .. x.text .. "': " .. string.sub(string.gsub(e, "%s+", " "), 1, 420))
					break
				end
			end
			if not saw then
				table.insert(dead, x.path .. " '" .. x.text .. "'")
				fresh = true
			end
		end
		check(#dead == 0, string.format("%d buttons, something to see from each%s", #list, if gone > 0 then " (" .. gone .. " not there the next time)" else ""), #dead .. " dead")
		for _, d in dead do
			print("          dead   " .. d)
		end
		check(#shifts == 0, "nothing else moves when one is pointed at or held", #shifts)
		for i = 1, math.min(8, #shifts) do
			print("          moves  " .. shifts[i])
		end
		if #broke > 0 then
			check(false, "no errors", #broke)
			for _, d in broke do
				print("          error  " .. d)
			end
		end
		if s.page then
			continue
		end
		-- the ways out
		local function shut(way: string, fn: () -> boolean?)
			ready()
			local was2 = frames()
			open()
			local up = Layers.top()
			local said = fn()
			h.wait(0.8)
			local now = frames()
			local left = Layers.top()
			local closed = now == was2 and left == nil
			if said == false then
				table.insert(stuck, way .. ": there is none")
			elseif not closed then
				table.insert(stuck, string.format("%s: left %s%s (was up: %s)", way, if left then left.name .. " " else "", if now ~= was2 then "[" .. now .. "]" else "", tostring(up and up.name)))
			end
		end
		shut("X", function()
			local r = rootOf(s)
			local x = nil
			-- (its own first, then what stands beside it in the same layer)
			for _, own in { true, false } do
				eachSeen(function(o)
					if not x and o:IsA("GuiButton") and (r == nil or o:IsDescendantOf(r) or (not own and o:IsDescendantOf(r.Parent))) and (string.find(o.Name, "Close$") or o.Name == "CloseDrawer" or o.Name == "Back" or textOf(o) == "X" or textOf(o) == "CLOSE" or o.Name == "X") then
						x = o
					end
				end)
			end
			if not x then
				return false
			end
			h.fire(h.wrap(x), "Activated")
			return true
		end)
		if not TOUCH then
			shut("Backspace", function()
				key("Backspace")
				return true
			end)
			if s.key then
				local k = Binds.label and h.require(h.sharedRoot.Hunter.Controls).byId[s.key].key
				shut("its own key " .. tostring(k), function()
					key(k)
					return true
				end)
			end
		end
		if s.part then
			table.clear(stuck) -- (on a computer this is the life screen's own side, always there)
		end
		check(#stuck == 0, "it closes: X" .. (if TOUCH then "" else ", Backspace" .. (if s.key then ", its key" else "")), #stuck)
		for _, d in stuck do
			print("          stays  " .. d)
		end
	end
	finished = true
end, nil, 20000)
if not ok0 or not finished then
	check(false, "the check ran to the end", err0)
	for i = math.max(1, #h.errors - 2), #h.errors do
		print("        " .. string.sub(tostring(h.errors[i]), 1, 400))
	end
end
if #pages > 0 then
	print(WHERE .. " / what a press in the middle of each button reaches")
	local OUT = "tools/ui/shots/press/" .. args.device .. "-" .. WHERE
	pcall(fs.removeDir, OUT)
	fs.writeDir(OUT)
	for _, x in pages do
		fs.writeFile(OUT .. "/" .. x.name .. ".json", x.json)
	end
	local r = process.exec("node", { "tools/gui_render/shoot.js", "--dump", OUT, "--textlint", OUT .. "/textlint.json", "--reach", "--no-png", "--bg", "dark", "--scale", "1" }, {})
	local okRead, res = pcall(function()
		return serde.decode("json", fs.readFile(OUT .. "/textlint.json"))
	end)
	check(okRead and #res.results == #pages, string.format("%d screens laid out", #pages), string.sub(r.stderr, -300))
	local byName = {}
	for _, x in pages do
		byName[x.name], byName[x.title] = x, x -- (the dump says the screen by its title)
	end
	for _, res1 in if okRead then res.results else {} do
		local x = byName[res1.state]
		local bad, off = {}, {}
		for _, i in res1.issues do
			local mine = x == nil or x.at == nil or string.find(i.path, x.at, 1, true) ~= nil
			-- (under a window's shade is out of reach on purpose; the way home never is, but for a full page)
			-- (the arrow at the end of a row of tabs brings the ones under it into view)
			if string.find(i.other.path, "%.More%a+$") then
				continue
			end
			if i.kind == "off" then
				if mine then
					off[string.format("%s '%s'", i.path, i.text)] = true
				end
				continue
			end
			if (mine and not (i.shade and x and x.at == nil)) or string.find(i.path, "Corner_life", 1, true) then
				bad[string.format("%s '%s' is under %s '%s'", i.path, i.text, i.other.path, i.other.text)] = true
			end
		end
		local lines = {}
		for line in bad do
			table.insert(lines, line)
		end
		table.sort(lines)
		check(#lines == 0, (if x then x.title else res1.state) .. ": every button can be reached", #lines)
		for i = 1, math.min(6, #lines) do
			print("          covered " .. lines[i])
		end
		-- (the weapon strings stood half off a phone's left edge, their X in reach)
		local cut = {}
		for line in off do
			table.insert(cut, line)
		end
		table.sort(cut)
		check(#cut == 0, (if x then x.title else res1.state) .. ": no word is cut by the screen's edge", #cut)
		for i = 1, math.min(6, #cut) do
			print("          cut " .. cut[i])
		end
	end
end
if fails > 0 then
	print(string.format("\npress_check (%s, %s): %d FAILED", args.device, WHERE, fails))
	process.exit(1)
end
print(string.format("\npress_check (%s, %s): every check passed", args.device, WHERE))
