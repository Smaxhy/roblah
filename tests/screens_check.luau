--[[
	EVERY SCREEN, WHEN THINGS GO WRONG (the owner, after playing: "alot of guis are empty and dont work
	properly", "guis overlay", "make sure there are NO empty guis or guis that fail loading").
		lune run tests/screens_check                       your life and the city, on a laptop and a phone
		lune run tests/screens_check -- --device phone     one device (pc1366 | phone)
		                            [--where life | city]  one place
		                            [--only guild,map]     some of its windows
		                            [--state late]         one of the states below
		                            [--dump folder]        what each looked like, for tools/gui_render
	On the real server and the real client, as strict as Roblox (signals come later, a new thing has no
	size in its first frame, WaitForChild gives up). Every window of docs/SCREENS.md is opened in each
	of these states of the server:
	  fine      it answers
	  late      its answers take 8 seconds
	  never     it doesn't answer at all; then it is back, and TRY AGAIN is pressed
	  nil       it answers nothing
	  refused   it says no, with a reason
	  broken    asking raises an error
	  tabs      it answers for the window, then not for any of its tabs; each is pressed
	  turned    the screen changes its size while the window is open (a phone is turned)
	  respawn   (the city) you fall and come back while the window is open
	FAILS when
	  - nothing has come up half a second after the press, or what is up says nothing
	  - six seconds later there is still no word about it and no TRY AGAIN
	  - "Loading" stays, or the answer that did come isn't shown
	  - TRY AGAIN doesn't bring it once the server is back
	  - there is no way out, or the way out leaves something behind
	  - two windows are up at once; one is off the screen; something in it is drawn under its own ground
	  - an error is in the console (a property that isn't there or has the wrong type is one)
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local args: { [string]: string } = {}
for i, a in process.args do
	if string.sub(a, 1, 2) == "--" then
		args[string.sub(a, 3)] = process.args[i + 1]
	end
end
if not args.device or not args.where then
	local bad = {}
	-- first, by reading: a screen that never says how it is drawn is painted in one order in Roblox (see
	-- `buried` below), also one this run doesn't get to see (a scene, a shake, a wipe)
	local screens = 0
	local function read(dir: string)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				read(path)
			elseif string.sub(name, -5) == ".luau" then
				local lines = string.split(fs.readFile(path), "\n")
				for i, l in lines do
					if string.find(l, 'new%("ScreenGui"') then
						screens += 1
						if not string.find(table.concat(lines, "\n", i, math.min(#lines, i + 14)), "ZIndexBehavior", 1, true) then
							table.insert(bad, string.format("%s:%d makes a ScreenGui without ZIndexBehavior", path, i))
						end
					end
				end
			end
		end
	end
	for _, dir in { "src/client", "src/first", "src/server" } do
		read(dir)
	end
	for _, b in bad do
		print("  FAIL  " .. b)
	end
	print(string.format("%s  every one of %d ScreenGuis says how it is drawn", if #bad == 0 then "  ok  " else "  FAIL", screens))
	for _, d in if args.device then { args.device } else { "pc1366", "phone" } do
		for _, w in if args.where then { args.where } else { "life", "city" } do
			local pass = { "run", "tests/screens_check", "--", "--device", d, "--where", w }
			for _, k in { "only", "state", "dump" } do
				if args[k] then
					table.insert(pass, "--" .. k)
					table.insert(pass, args[k])
				end
			end
			if not process.exec("lune", pass, { stdio = "inherit" }).ok then
				table.insert(bad, d .. " " .. w)
			end
		end
	end
	if #bad > 0 then
		print("\nscreens_check FAILED: " .. table.concat(bad, ", "))
		process.exit(1)
	end
	print("\nscreens_check: every screen has something on it, a way out, and comes back when the server does")
	return
end

process.env.RIG_REAL = "1"
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local WHERE = args.where
local h = Rig.boot(args.device, { pack = "BitLeveling" })
local TOUCH = Rig.DEVICES[args.device].touch == true
local ONLY: any = if args.only then string.split(args.only, ",") else nil
local STATES = if args.state then string.split(args.state, ",") else { "fine", "late", "never", "nil", "refused", "broken", "tabs", "turned", "respawn" }

local fails, checks, finished = 0, 0, false
local function check(ok: any, what: string, detail: any?)
	checks += 1
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "\n          " .. tostring(detail)))
end

-- ── the server, with its answers in our hands ──
local rule: ((string, any) -> string?)? = nil
local asked: { string } = {}
local function hook()
	local req = h.sharedRoot:FindFirstChild("Remotes"):FindFirstChild("Request")
	local real = h.callbacks[req]
	h.callbacks[req] = function(p, action, payload)
		table.insert(asked, action)
		local how = rule and rule(action, payload)
		if how == "never" then
			while true do
				h.vtask.wait(1000)
			end
		elseif how == "late" then
			h.vtask.wait(8)
		elseif how == "nil" then
			return nil
		elseif how == "refused" then
			return { ok = false, error = "The clerk is out. Come back in a while." }
		elseif how == "broken" then
			error("broken on purpose")
		end
		return real(p, action, payload)
	end
end
-- (asked in the background, whatever is open: not what a window waits for)
local QUIET = { setFlag = true, setSetting = true, crewState = true, health = true, adminState = true }

-- ── what is on the screen ──
local NOT = { Ripple = true, FocusRing = true, Spinner = true }
local SIDE = { LifeSimFX = true, HunterCombatHud = true, HunterCornerGui = true }
local function eachSeen(root: any, fn: (any) -> ())
	local function down(o: any)
		for _, c in o:GetChildren() do
			if c:IsA("GuiObject") and c.Visible and not NOT[c.Name] then
				fn(c)
				down(c)
			elseif c:IsA("Folder") then
				down(c)
			end
		end
	end
	if root then
		fn(root)
		down(root)
		return
	end
	for _, g in h.realPlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and not SIDE[g.Name] then
			down(g)
		end
	end
end
local FURNITURE = { Title = true, Close = true, X = true, Kicker = true, Sub = true, Key = true }
local function isTab(o: any): boolean
	return o:IsA("GuiButton") and (string.find(o.Name, "^Tab_") ~= nil or string.find(o.Name, "^Part_") ~= nil)
end
local function textual(o: any): boolean
	return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
end
local function plain(t: string): string
	return (string.gsub(string.gsub(t, "<[^>]+>", ""), "%s+", " "))
end
-- (a window's own title is not what it says; a row's title on its page is)
local function inPage(o: any, root: any): boolean
	local a = o.Parent
	while a and a ~= root and not a:IsA("ScreenGui") do
		if a:IsA("ScrollingFrame") or a.Name == "Body" then
			return true
		end
		a = a.Parent
	end
	return false
end
local function wordsIn(root: any): { string }
	local out = {}
	eachSeen(root, function(o)
		if textual(o) and #o.Text > 1 and o.TextTransparency < 0.9 and not (FURNITURE[o.Name] and not inPage(o, root)) and not isTab(o) and not (o.Parent and isTab(o.Parent)) then
			table.insert(out, plain(o.Text))
		end
	end)
	return out
end
local function waiting(words: { string }): string?
	for _, w in words do
		if string.find(w, "^Loading") or string.find(w, "^%u%a+ing [%a%s']+%.%.%.$") or string.find(w, "^One moment") then
			return w
		end
	end
	return nil
end
local function named(root: any, list: { string }): any
	local got = nil
	eachSeen(root, function(o)
		if not got and o:IsA("GuiButton") and table.find(list, o.Name) then
			got = o
		end
	end)
	return got
end
local AGAIN = { "TryAgain", "Again", "SlotsAgain", "StepAgain" }
-- (a placeholder: shapes that move where the content will be, client/UI/Kit)
local function placeholder(root: any): boolean
	local got = false
	eachSeen(root, function(o)
		got = got or o.Name == "Coming" or o.Name == "Guard"
	end)
	return got
end

-- DRAWN UNDER ITS OWN GROUND. A ScreenGui made by a script draws in ONE order for all of it
-- (ZIndexBehavior.Global) unless it says otherwise, and then what lies in a window with a higher ZIndex is
-- painted under that window, and under the shade beside it, which takes the presses too: an empty window
-- in Roblox, a full one in our pictures (they always draw as Sibling). That is what the character page
-- was. So every ScreenGui says Sibling, and tests/screens_check looks at every one that is made
local function buried(): { string }
	local out = {}
	for _, g in h.realPlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.ZIndexBehavior.Name ~= "Sibling" then
			table.insert(out, g.Name .. " has one draw order for all of it (ZIndexBehavior): what is in its windows is painted under them")
		end
	end
	return out
end

-- what this rig has no stand-in for is not the game's error
local OURS = { "missing default value", "of CollectionService", "malformed property info", "of Camera ", "of Camera\n", "broken on purpose" }
local function errorsSince(n: number): { string }
	local out = {}
	for i = n + 1, #h.errors do
		local e, ours = tostring(h.errors[i]), false
		for _, w in OURS do
			ours = ours or string.find(e, w, 1, true) ~= nil
		end
		if not ours then
			table.insert(out, string.sub(string.gsub(e, "%s+", " "), 1, 420))
		end
	end
	return out
end

local dumps: { [string]: string } = {}
local ok0, err0 = pcall(Rig.run, h, function()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		elseif s.name == "hud" then
			break
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.after then
			pcall(s.after, h)
		end
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(2)
	pcall(h.dismissDaily)
	h.admin({ op = "stat", stat = "age", value = 22 })
	h.admin({ op = "rank", rank = 2 })
	h.admin({ op = "money", amount = 50000 })
	h.clearPending()
	h.closeSheets()
	h.ui("FirstTips").stop()
	h.roblox.implementMethod("RemoteEvent", "FireServer", function() end)
	local A, HL = h.actions, h.require(h.clientRoot.HunterLive)
	local Layers = h.ui("Layers")
	local Notices = h.require(h.clientRoot.Notices)
	h.vtask.spawn(function()
		local ok, err = pcall(HL.start)
		check(ok, "client/HunterLive starts", err)
	end)
	h.wait(1.5)
	hook()

	local function clean()
		rule = nil
		for _ = 1, 8 do
			local top = Layers.top()
			if not top then
				break
			elseif top.kind == "card" then
				h.clearPending()
			elseif not Layers.back() then
				h.wait(0.8)
				if Layers.top() == top and top.close then
					pcall(top.close)
				end
				Layers.clear()
			end
			h.wait(0.3)
		end
		h.closeSheets()
		Layers.clear()
		Notices.clear()
		Notices.read() -- (NEWS opens on its first part, not on what you missed)
		h.wait(0.3)
	end
	local function rootNow(): any
		local top = Layers.top()
		return top and (h.realOf[top.frame] or top.frame)
	end
	-- (a phone's own pages slide in from the side: UI/SidePanel's drawer)
	local function drawer(): any
		local got = nil
		eachSeen(nil, function(o)
			if o.Name == "Drawer" and o.Parent and o.Parent:FindFirstChild("DrawerScrim") and o.Parent.DrawerScrim.Visible then
				got = o
			end
		end)
		return got
	end
	local function shownWindows(): { string }
		local out = {}
		for _, e in Layers.list() do
			if e.kind ~= "scene" and e.kind ~= "mod" and not e.hidden and (not e.toggle or e.on) and h.visible(e.frame) then
				table.insert(out, e.name)
			end
		end
		return out
	end
	local function onScreen(root: any): string?
		local w = h.wrap(root)
		local f = root:FindFirstChild("Window")
		if f and f:IsA("GuiObject") then
			w = h.wrap(f)
		end
		local px, py = h.pixels(w)
		local p, s = h.roblox.Vector2.new(px, py), w.AbsoluteSize
		if s.X < 40 or s.Y < 40 then
			return string.format("%s has no size (%d x %d)", w.Name, s.X, s.Y)
		elseif p.X < -2 or p.Y < -2 or p.X + s.X > h.device.width + 2 or p.Y + s.Y > h.device.height + 2 then
			return string.format("%s is off the screen (%d,%d  %d x %d on %d x %d)", w.Name, p.X, p.Y, s.X, s.Y, h.device.width, h.device.height)
		end
		return nil
	end

	local function life(id: string, ...: any): () -> ()
		local more = { ... }
		return function()
			A[id](table.unpack(more))
		end
	end
	local function menu(id: string): () -> ()
		return function()
			HL.menu.press(id)
		end
	end
	-- (the city's own screen, which its windows stand on; and the column your life's sheets hang in)
	local function hub(): any
		return h.gui:FindFirstChild("HunterLiveGui")
	end
	local function column(): any
		local g = h.gui:FindFirstChild("LifeSimSheets")
		return g:FindFirstChildWhichIsA("Frame") or g
	end
	-- (what comes from the server by itself, as it would send it)
	local function pushed(d: any): () -> ()
		return function()
			h.sharedRoot.Remotes.HunterLive:FireClient(h.service("Players").LocalPlayer, d)
		end
	end
	local LIST: { any } = if WHERE == "life"
		then {
			{ "do", life("openActivities"), part = not TOUCH },
			{ "life", life("openLife") },
			{ "goals", life("openGoals") },
			{ "crew", life("openCrew") },
			{ "rankings", life("openRankings") },
			{ "store", life("openStore") },
			{ "news", life("openNews") },
			{ "how to play", life("openHowTo") },
			{ "guide", life("openGuide") },
			{ "gear", life("openGear") },
			{ "journal", life("openJournal") },
			{ "legacy", life("openLegacy") },
			{ "alerts", life("openAlerts") },
			{ "guild", life("openGuild") },
			{ "guild list", life("openGuild", "directory") },
			{ "gate auction", life("openAuction") },
			{ "forge", life("openForge") },
			{ "association", life("openAssociation") },
			{ "places", life("openPlaces") },
			{ "auction house", life("openAuctionHouse") },
			{ "party", life("openParty") },
			{ "wardrobe", life("openWardrobe") },
			{ "family names", life("openSurnames") },
			{ "menu", life("openMenu") },
			{ "story", life("openStory"), part = not TOUCH },
			{ "family", life("openFamily"), part = not TOUCH },
			{ "you", life("openYouPanel"), part = not TOUCH },
			{ "more", life("openMorePanel"), part = not TOUCH },
			{ "duels", life("openDuels") },
			{ "somebody you know", function()
				-- (their page: whoever comes first in this life)
				for _, r in h.state.life.relations or {} do
					if r.alive then
						A.openPerson(r)
						return
					end
				end
			end },
			{ "a district", life("openDistrict") },
			{ "forge's shop", life("openShop") },
			{ "jeweller", function()
				h.ui("Arsenal").jeweller(h.ctx, column())
			end },
		}
		else {
			{ "menu", function()
				HL.menu.toggle()
			end },
			{ "map", menu("map") },
			{ "bag", menu("bag") },
			{ "mounts", function()
				HL.openStable()
			end },
			{ "skills", menu("skills") },
			{ "moves", function()
				HL.openLoadout()
			end },
			{ "friends", menu("friends") },
			{ "work", menu("work") },
			{ "what's on", menu("whatson") },
			{ "stories", function()
				HL.openStories()
			end },
			{ "news", menu("news") },
			{ "settings", menu("settings") },
			{ "strings", menu("strings") },
			{ "keys", menu("keys") },
			{ "guilds", menu("guild") },
			{ "home and guild", function()
				HL.openHome()
			end },
			{ "taxi", function()
				HL.openTaxi()
			end },
			{ "street war", function()
				h.require(h.clientRoot.WarDesk).open(hub(), HL.call, HL.toast)
			end },
			{ "defend the city", function()
				h.require(h.clientRoot.CrownFront).on(hub(), h.service("Workspace"), HL.call, HL.toast, function() end, { open = true })
			end },
			{ "potion shop", function()
				h.require(h.clientRoot.TravelDesk)(hub(), nil, HL.call, nil, nil, HL.toast, "shop")
			end },
			{ "invite a friend", function()
				h.require(h.clientRoot.TravelDesk)(hub(), nil, HL.call, nil, nil, HL.toast, "friends")
			end },
			{ "players here", function()
				h.ui("Together").open(hub(), HL.call, HL.toast)
			end },
			{ "guild war", function()
				h.ui("GuildWar").open(hub(), HL.call, HL.toast)
			end },
			{ "guild maker", function()
				h.ui("GuildMaker").open(hub(), HL.call, HL.toast)
			end },
			{ "stamps", function()
				HL.ferryGuide()
			end },
			{ "city line", pushed({ transit = "Plaza" }) },
			{ "enter the gate", pushed({ raidChoice = true, alone = false, crew = {}, gate = { rank = 2, name = "The Sunken Hall", place = "the plaza", holder = "Nobody holds it", fee = 0 } }) },
			{ "somebody in the street", pushed({ lifeTalk = { key = "test", name = "Mina", title = "From your school days", text = "You came back. I wasn't sure you would.", choices = { { i = 1, label = "Sit with her", hint = "She smiles" }, { i = 2, label = "Another time" } } } }) },
			{ "city's guild", life("openGuild") },
			{ "forge", life("openForge") },
			{ "association", life("openAssociation") },
			{ "auction house", life("openAuctionHouse") },
		}
	if WHERE == "city" then
		A.walkCity()
		h.wait(2)
		h.call("hwGuildHome", { op = "return" })
		h.wait(0.5)
	end

	local fine: { [string]: { string } } = {}
	local asks: { [string]: { string } } = {}
	local function share(name: string, words: { string }): number
		local want = fine[name]
		if not want or #want == 0 then
			return 1
		end
		local have, n = {}, 0
		for _, w in words do
			have[w] = true
		end
		for _, w in want do
			n += if have[w] then 1 else 0
		end
		return n / #want
	end

	for _, s in LIST do
		local name = s[1]
		if ONLY and not table.find(ONLY, name) then
			continue
		end
		print("\n" .. WHERE .. " / " .. name)
		for _, state in STATES do
			if state == "respawn" and WHERE ~= "city" then
				continue
			end
			clean()
			h.clearPending()
			if WHERE == "life" and A.pressHome then
				A.pressHome()
			end
			h.wait(0.3)
			local bad: { string } = {}
			local e0 = #h.errors
			local before = shownWindows()
			table.clear(asked)
			local CALM = { fine = true, tabs = true, turned = true, respawn = true }
			rule = if CALM[state]
				then nil
				else function(action)
					return if QUIET[action] then nil else state
				end
			local part = s.part == true -- (a page beside the others on a wide screen: nothing opens over it)
			local function rootOf(): any
				return if part then nil else rootNow() or drawer()
			end
			local opened, openErr = true, nil
			h.vtask.spawn(function()
				opened, openErr = pcall(s[2])
			end)
			local function say(why: string)
				table.insert(bad, why)
			end
			local function look(when: string, must: string?): { string }
				local root = rootOf()
				if not root and not part then
					say(when .. ": nothing is up")
					return {}
				end
				local words = wordsIn(root)
				if #words == 0 and not placeholder(root) then
					say(when .. ": it says nothing")
				end
				if root then
					local off = onScreen(root)
					if off then
						say(when .. ": " .. off)
					end
				end
				local up = shownWindows()
				if #up > 1 then
					say(when .. ": two at once: " .. table.concat(up, ", "))
				end
				for _, b in buried() do
					say(when .. ": " .. b)
				end
				if must == "said" and not named(root, AGAIN) and share(name, words) < 0.6 then
					say(when .. ": no word about it and no TRY AGAIN [" .. string.sub(table.concat(words, " · "), 1, 120) .. "]")
				elseif must == "done" then
					local w = waiting(words)
					if w then
						say(when .. ": still \"" .. w .. "\"")
					end
				end
				return words
			end
			h.wait(0.45)
			if not opened then
				say("it doesn't open: " .. tostring(openErr))
			end
			if state == "fine" then
				h.wait(1.6)
				local words = look("2 s after", "done")
				fine[name], asks[name] = words, table.clone(asked)
				-- (a page that says it didn't load says something too: it passed for a good one)
				if named(rootOf(), AGAIN) then
					say("the server answers, and it still says: " .. string.sub(table.concat(words, " · "), 1, 160))
				end
				if args.dump then
					dumps[name] = Rig.dump(h, name, "screens_check")
				end
			elseif state == "tabs" then
				h.wait(1.6)
				local root = rootOf()
				local tabs: { string } = {}
				if root then
					eachSeen(root, function(o)
						if isTab(o) and not table.find(tabs, o.Name) then
							table.insert(tabs, o.Name)
						end
					end)
				end
				for _, tab in tabs do
					local now = rootOf()
					local b = now and named(now, { tab })
					if not b then
						continue -- (a page of its own, with other tabs)
					end
					rule = function(action)
						return if QUIET[action] then nil else "never"
					end
					table.clear(asked)
					h.fire(h.wrap(b), "Activated")
					h.wait(0.6)
					look(tab .. " is pressed")
					local waits = false
					for _, a in asked do
						waits = waits or not QUIET[a]
					end
					if waits then
						h.wait(6.6)
						local words = look(tab .. ", 7 s after")
						local again = named(rootOf(), AGAIN)
						if waiting(words) and not again then
							say(tab .. ", 7 s after: \"" .. tostring(waiting(words)) .. "\" and no TRY AGAIN")
						elseif #words == 0 and not again then
							say(tab .. ", 7 s after: nothing on it says anything")
						end
						rule = nil
						if again then
							h.fire(h.wrap(again), "Activated")
							h.wait(2)
							look(tab .. ", after TRY AGAIN", "done")
							if named(rootOf(), AGAIN) then
								say(tab .. ": TRY AGAIN doesn't bring it")
							end
						end
						h.wait(16) -- (what was asked and never answered is over)
					end
					rule = nil
				end
			elseif state == "turned" then
				h.wait(1.6)
				look("before", "done")
				local w, tall = h.device.width, h.device.height
				-- (a phone's drawer: held on its side there is room for its pages beside the story)
				part = part or rootNow() == nil
				h.resize(if TOUCH then tall else 1000, if TOUCH then w else 620)
				h.wait(1)
				look("the screen has another size", "done")
				if args.dump then
					dumps[name .. "-turned"] = Rig.dump(h, name .. "-turned", "screens_check")
				end
				local root = rootOf()
				if root and not named(root, { "Close", "X", "Back", "CloseDrawer" }) and not named(root.Parent, { "Close", "X", "Back", "CloseDrawer" }) then
					say("the screen has another size: no way out")
				end
				h.resize(w, tall)
				h.wait(1)
				look("and is as it was again", "done")
			elseif state == "respawn" then
				h.wait(1.6)
				local up = #shownWindows()
				h.respawn(0.12)
				h.wait(1.2)
				-- (it stays, or it goes for good: half a window, or its shade alone, is what mustn't be)
				if #shownWindows() == up or rootOf() then
					look("you came back", "done")
				else
					local left = named(nil, { "Close" })
					if left then
						say("you came back: the window has gone and left " .. left:GetFullName())
					end
				end
			else
				if #asks == 0 and fine[name] == nil then
					fine[name] = {}
				end
				look("half a second after")
				if state == "late" then
					h.wait(3)
					look("3.5 s after")
					h.wait(3.4)
					look("7 s after", "said")
					h.wait(6)
					local words = look("13 s after", "done")
					if share(name, words) < 0.6 and #(asks[name] or {}) > 0 then
						say(string.format("the answer came and isn't shown (%d of 100 of its words)", math.floor(share(name, words) * 100)))
					end
				else
					h.wait(if state == "never" then 6.5 else 1.6)
					look("7 s after", "said")
					if args.dump and state == "never" then
						dumps[name .. "-never"] = Rig.dump(h, name .. "-never", "screens_check")
					end
					if state == "never" then
						h.wait(14)
						look("21 s after", "done")
					end
					-- (the server is back)
					rule = nil
					local again = named(rootOf(), AGAIN)
					if again then
						h.fire(h.wrap(again), "Activated")
						h.wait(2.2)
						local words = look("after TRY AGAIN", "done")
						if named(rootOf(), AGAIN) then
							say("TRY AGAIN doesn't bring it [" .. string.sub(table.concat(words, " · "), 1, 160) .. "]")
						elseif share(name, words) < 0.6 then
							say(string.format("TRY AGAIN brings %d of 100 of its words", math.floor(share(name, words) * 100)))
						end
					end
				end
			end
			-- the way out
			rule = nil
			if not part then
				local root = rootOf()
				if root then
					local x = nil
					for _, own in { true, false } do
						eachSeen(nil, function(o)
							if not x and o:IsA("GuiButton") and (o:IsDescendantOf(root) or (not own and o:IsDescendantOf(root.Parent))) and (string.find(o.Name, "Close$") or o.Name == "CloseDrawer" or o.Name == "Back" or o.Name == "X") then
								x = o
							end
						end)
					end
					if not x then
						say("no way out")
					else
						h.fire(h.wrap(x), "Activated")
						h.wait(0.7)
						local left = shownWindows()
						if #left > #before or drawer() then
							say("the way out leaves " .. table.concat(left, ", "))
						end
					end
				end
			end
			for _, e in errorsSince(e0) do
				say("error: " .. e)
				break
			end
			check(#bad == 0, name .. ", " .. state, table.concat(bad, "\n          "))
		end
	end
	clean()
	finished = true
end, nil, 40000)
if not ok0 or not finished then
	check(false, "the check ran to the end", err0)
	for i = math.max(1, #h.errors - 2), #h.errors do
		print("        " .. string.sub(tostring(h.errors[i]), 1, 600))
	end
end
if args.dump then
	local out = args.dump .. "/" .. args.device .. "-" .. WHERE
	fs.writeDir(out)
	for name, json in dumps do
		fs.writeFile(out .. "/" .. string.gsub(name, "[^%w]+", "-") .. ".json", json)
	end
end
if fails > 0 then
	print(string.format("\nscreens_check (%s, %s): %d of %d FAILED", args.device, WHERE, fails, checks))
	process.exit(1)
end
print(string.format("\nscreens_check (%s, %s): all %d checks passed", args.device, WHERE, checks))
