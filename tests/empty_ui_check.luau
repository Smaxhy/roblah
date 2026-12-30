--[[
	NO EMPTY WINDOWS (the owner: "don't have empty uis"). A brand-new life owns nothing and knows
	nobody: every window it can open says in one short line what goes there and has a button that gets
	the first one (UI/Kit.empty, UI/Ways).
		lune run tests/empty_ui_check                       the words in the source, then the real game
		lune run tests/empty_ui_check -- --device phone     one device (pc1366 | phone)
		                              [--where new | licence | city | dead]   one part of it
		                              [--share 1/3]                           every third window of it
		                              [--dump folder]       what each window looks like, for tools/gui_render
	On the real server and client: a life that was just born, one with its licence (12, nothing owned,
	no party, no guild), the same one in the city, and all of it with a server that doesn't answer.
	Each window is opened and each of its tabs pressed. FAILS on a window with nothing in it, on
	"Nothing yet" with no button beside it, on a line too long to read, on "Loading..." that stays,
	and on a button of an empty window that does nothing. Then every window is laid out for real
	(tools/gui_render) and FAILS when less than half of its height has something in it, or when words
	in it end in "...".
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
local fails = 0
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
-- what an empty window used to say
local BARE = { "^Nothing ", "^Nothing%.", "^Nobody ", "^No one", "^None yet", "^None of ", "^None right", "^No %a+ yet", "^No %a+ %a+ yet", "^No %a+ here", "^No %a+ right now", "^You have no ", "^You don't have any", "^You haven't got", "^There are no ", "is empty for now", "^Not one " }
-- (said where something else on the same page is the answer)
local FINE = {
	["Nothing is playing right now"] = "the music's line in Settings",
	["Nothing on: "] = "the free places of what you wear, under what you do wear",
	["Nothing in the "] = "a search that finds nothing: the box is right above it",
	["Nothing left to learn matches"] = "the skill tree's own search",
	["Nothing out of the ordinary"] = "one line among today's",
	["Nobody in your family is old enough"] = "the shop's other hires are under it",
	["Nobody invents a way"] = "how styles are taught",
	["Nobody in the City invents"] = "how styles are taught",
	["No family name yet"] = "the family's page: its button is on the same row",
	["No class yet"] = "your class, beside your rank",
	["Nothing here can fail"] = "the Forge's help",
	["Nothing left to forge"] = "a weapon that is finished",
	["Nothing wrong, nothing special"] = "your mood",
	["Nobody on the file but you"] = "the family's head line",
	["Nothing owed"] = "the Association's dues",
	["Nothing is charted"] = "a refusal",
	["Nothing to do again"] = "the mod menu",
	["Nothing is called that"] = "the mod menu's search",
	["Nothing here yet."] = "the mod menu's list",
	["Nothing yet. Learn a star"] = "what the tree gives you, on the tree",
	["Nothing yet. Pick a slot"] = "the creator's own hint",
	["Nobody else is on this server"] = "the lobby: the invite button is under it",
	["Nobody on the roster"] = "the office (not in this game)",
	["Nobody grown-up"] = "the office (not in this game)",
	["Nobody is left standing"] = "a fight that is lost",
	["Nobody is near enough to help you"] = "you are down and alone: what it costs is in the same line",
	["You haven't awakened"] = "why a key did nothing",
	["You have no class yet"] = "why a key did nothing",
	["You have no ceiling"] = "the Leveler",
	["You have no weapon in hand"] = "a comparison in the Auction House",
	["No life yet"] = "the mod menu",
	["No open gate nearby"] = "a notice",
	["Nothing here changes your odds"] = "the store's promise",
	["Nothing here is for Robux"] = "the Jeweler's promise",
	["Nobody dies in a guild war"] = "a rule",
	["No lanterns yet"] = "the other games of this kit",
	["Nobody goes higher. It is sold"] = "how the bidding on your thing stands, on its slip",
	["Nobody wants it at that price. It comes back"] = "how the bidding on your thing stands, on its slip",
	["Nobody wants it at %s?"] = "what happens to it then, beside the price you set",
}
local function bare(text: string): boolean
	for _, p in BARE do
		if string.find(text, p) then
			for ok in FINE do
				if string.find(text, ok, 1, true) then
					return false
				end
			end
			return true
		end
	end
	return false
end

-- ── the source: an empty line is Kit.empty's, and it has its button ──
if not args.device then
	print("the words in the source")
	local ways = {}
	for id in string.gmatch(fs.readFile("src/client/UI/Ways.luau"), "\nfunction FIND%.(%a+)") do
		ways[id] = true
	end
	ways["do"] = true
	local lone, open = {}, {}
	local soon = fs.readFile("src/client/UI/Soon.luau")
	local function each(dir: string)
		for _, name in fs.readDir(dir) do
			local p = dir .. "/" .. name
			if fs.isDir(p) then
				each(p)
			elseif string.find(name, "%.luau$") and not string.find(name, "^Admin") and name ~= "Kit.luau" and name ~= "Ways.luau" and name ~= "Soon.luau" then
				local n = 0
				for l in string.gmatch(fs.readFile(p) .. "\n", "(.-)\n") do
					n += 1
					if string.find(l, "^%s*%-%-") then
						continue
					end
					local isEmpty = string.find(l, "%.empty%(") ~= nil
					if isEmpty then
						if not (string.find(l, "Loading") or string.find(l, "Counting your") or string.find(l, "is coming up") or string.find(l, "Start a life to") or string.find(l, "Try a shorter word")) then
							-- (its way, then the cards of UI/Soon; a window's cards may stand without a way.
							-- "+1 year" belongs to the life's own page, not to a window)
							local id, cards = string.match(l, ', "?(%a+)"?, "(%a+)"%)')
							if not id then
								id = string.match(l, ', "(%a+)"%)')
							end
							if cards and not string.find(soon, "\n\t" .. cards .. " = {", 1, true) then
								table.insert(open, name .. ":" .. n .. " (no such cards: " .. cards .. ")")
							elseif id == "year" and name ~= "SidePanel.luau" then
								table.insert(open, name .. ":" .. n .. " (+1 year in a window)")
							end
							if id == "nil" and cards then
								continue
							end
							if string.find(l, 'nil, if kind == "main" then "story" else "side")', 1, true) then
								continue
							end
							if not ((id and ways[id]) or string.find(l, ", { [\"s]") or string.find(l, "then { [\"s].* else [\"{]") or string.find(l, "then \"%a+\" else {") or string.find(l, "then { see = ", 1, true) or string.find(l, "then { \"Sell", 1, true) or string.find(l, ", toShop, cards)", 1, true)) then
								table.insert(open, name .. ":" .. n)
							elseif id and not ways[id] and not string.find(l, '} else "%a+", "' .. id .. '"%)') then
								table.insert(open, name .. ":" .. n .. " (no such way: " .. id .. ")")
							end
						end
					elseif string.find(l, "Text = ") or string.find(l, "note%(") or string.find(l, "label%(") or string.find(l, "line%(") or string.find(l, "row%(") then
						for w in string.gmatch(l, '"([^"]+)"') do
							if bare(w) then
								table.insert(lone, name .. ":" .. n .. " " .. string.sub(w, 1, 60))
							end
						end
					end
				end
			end
		end
	end
	each("src/client")
	check(#lone == 0, "an empty list's line is Kit.empty's, never a line alone", "\n          " .. table.concat(lone, "\n          "))
	check(#open == 0, "each has a button that gets the first one", table.concat(open, "  "))
	local bad = fails > 0
	for _, d in { "pc1366", "phone" } do
		local a = { "run", "tests/empty_ui_check", "--", "--device", d }
		for _, k in { "where", "dump", "share" } do
			if args[k] then
				table.insert(a, "--" .. k)
				table.insert(a, args[k])
			end
		end
		if not process.exec("lune", a, { stdio = "inherit" }).ok then
			bad = true
		end
	end
	print(if bad then "\nempty_ui_check FAILED" else "\nempty_ui_check: every window has something in it")
	process.exit(if bad then 1 else 0)
end

process.env.RIG_REAL = "1"
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local h = Rig.boot(args.device, { pack = "BitLeveling" })
local TOUCH = Rig.DEVICES[args.device].touch == true
local PARTS = if args.where then string.split(args.where, ",") else { "new", "licence", "city", "dead" }
-- (--share 1/3: every third window, so a busy computer ends in time; the last share presses the buttons too)
local SHARE, SHARES = string.match(args.share or "1/1", "^(%d+)/(%d+)$")
SHARE, SHARES = tonumber(SHARE) or 1, tonumber(SHARES) or 1
local finished = false
local OUT = (args.dump or "tools/ui/shots/empty_fill") .. "/" .. args.device
pcall(fs.removeDir, OUT)
fs.writeDir(OUT)
local pages: { [string]: string } = {}
local silent: { [string]: string } = {} -- (--dump: the windows of a server that says nothing, beside the others)
local dumps: { [string]: string } = {} -- (written once the run is over: a file written in the middle of it stops the rig's clock)

local function eachSeen(root: any, fn: (any) -> ())
	local function down(o: any)
		for _, c in o:GetChildren() do
			if c:IsA("GuiObject") and c.Visible and c.Name ~= "Ripple" and c.Name ~= "FocusRing" then
				fn(c)
				down(c)
			elseif c:IsA("Folder") or c:IsA("CanvasGroup") then
				down(c)
			end
		end
	end
	if root then
		down(root)
		return
	end
	for _, g in h.realPlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "LifeSimFX" and g.Name ~= "HunterCombatHud" and g.Name ~= "HunterCornerGui" then
			down(g)
		end
	end
end
local function isTab(o: any): boolean
	return o:IsA("GuiButton") and (string.find(o.Name, "^Tab_") ~= nil or string.find(o.Name, "^Part_") ~= nil) and o.Name ~= "Tab_refresh"
end
local FURNITURE = { Title = true, Close = true, X = true, Kicker = true, Sub = true, Key = true }
local function under(o: any, name: string): any
	while o and o:IsA("GuiObject") do
		if o.Name == name then
			return o
		end
		o = o.Parent
	end
	return nil
end
local function wayOut(): boolean
	local got = false
	eachSeen(nil, function(o)
		got = got or (o:IsA("GuiButton") and (o.Name == "TryAgain" or o.Name == "EmptyGo"))
	end)
	return got
end

local said: { [string]: string } = {}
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
	h.clearPending()
	h.closeSheets()
	h.ui("FirstTips").stop()
	h.roblox.implementMethod("RemoteEvent", "FireServer", function() end)
	local A, HL = h.actions, h.require(h.clientRoot.HunterLive)
	local Layers, Ways = h.ui("Layers"), h.ui("Ways")
	local answers = 0
	local Notices = h.require(h.clientRoot.Notices)
	for _, t in { { h.ctx, "toast" }, { Notices, "answer" }, { h.ui("Alerts"), "push" } } do
		local was = t[1][t[2]]
		t[1][t[2]] = function(...)
			answers += 1
			return was(...)
		end
	end
	local function clean()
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
		h.wait(0.3)
	end
	local function rootNow(): any
		local top = Layers.top()
		return top and (h.realOf[top.frame] or top.frame)
	end
	local function picture(): string
		local t = {}
		eachSeen(nil, function(o)
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" then
				table.insert(t, o.Name .. o.Text)
			elseif o:IsA("GuiObject") then
				table.insert(t, o.Name)
			end
		end)
		return table.concat(t, "|")
	end

	-- one page as it stands
	local function read(name: string, page: boolean?, dead: boolean?)
		local root = rootNow()
		if not root and not page then
			check(false, name .. ": it opens")
			return
		end
		local words, buttons, bad, waits = {}, 0, {}, nil
		local shownButtons = {}
		eachSeen(nil, function(o)
			if o:IsA("GuiButton") then
				shownButtons[o.Name] = true
			end
		end)
		eachSeen(root, function(o)
			if o:IsA("GuiButton") and not isTab(o) and not string.find(o.Name, "Close$") and o.Name ~= "X" and not string.find(o.Name, "Scrim") then
				buttons += 1
			end
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and #o.Text > 1 and o.TextTransparency < 0.9 and not FURNITURE[o.Name] and not (o.Parent and isTab(o.Parent)) and not isTab(o) then
				local t = string.gsub(string.gsub(o.Text, "<[^>]+>", ""), "%s+", " ")
				table.insert(words, t)
				if string.find(t, "^Loading") or string.find(t, "^%u%a+ing [%a%s']+%.%.%.$") then
					waits = t
				elseif bare(t) and not under(o, "Empty") and not under(o, "Log") then -- (the year's story may begin so)
					table.insert(bad, "alone: " .. string.sub(t, 1, 70))
				end
			end
			if o.Name == "Empty" and o:IsA("Frame") then
				local line = o:FindFirstChild("Words")
				local t = if line then line.Text else ""
				local way = o:GetAttribute("Way")
				if #t > 92 then
					table.insert(bad, #t .. " letters: " .. t)
				end
				if not (o:FindFirstChild("EmptyGo") or o:FindFirstChild("Later") or (way and shownButtons[way])) then
					table.insert(bad, "no button: " .. t)
				end
				local go = o:FindFirstChild("EmptyGo")
				said[t] = string.format("%-26s %s  [%s]", name, t, if go then go.Text else tostring(way))
			end
		end)
		local empty = #words == 0 or (buttons == 0 and #words < 3)
		if empty then
			table.insert(bad, "empty: " .. table.concat(words, " · "))
		end
		if waits then
			table.insert(bad, "still " .. waits)
		end
		if dead then
			for _, w in words do
				if (string.find(w, "didn't load") or string.find(w, "No answer") or string.find(w, "server was busy")) and not wayOut() then
					table.insert(bad, "no way to ask again: " .. w)
				end
			end
		end
		check(#bad == 0, name, table.concat(bad, "\n          "))
		-- (how full it is, in the real layout: at the end, all of them in one go)
		if root and not dead then
			local file = string.gsub(string.lower(name), "[^%w]+", "-")
			root:SetAttribute("FillRoot", true)
			dumps[file] = Rig.dump(h, file, "empty_ui_check")
			root:SetAttribute("FillRoot", nil)
			pages[file] = name
		elseif root and args.dump then
			local file = string.gsub(string.lower(name), "[^%w]+", "-")
			silent[file] = Rig.dump(h, file, "empty_ui_check: a server that doesn't answer")
		end
	end
	-- ... and the pages behind its tabs
	local function walk(name: string, page: boolean?, dead: boolean?)
		read(name, page, dead)
		if page then
			return
		end
		local seen, left = {}, 24
		local function deeper(at: string)
			local list = {}
			local root = rootNow()
			local function ours(o: any): boolean
				return (root ~= nil and (o:IsDescendantOf(root) or under(o, "ClassPages") ~= nil or under(o, "FriendPages") ~= nil))
			end
			eachSeen(nil, function(o)
				if isTab(o) and ours(o) then
					local key = o.Name
					if not seen[key] then
						seen[key] = true
						table.insert(list, key)
					end
				end
			end)
			for i, key in list do
				if left <= 0 then
					return
				end
				left -= 1
				local tab = nil
				-- (this window's own: the life's side panel behind it has a Tab_you as well)
				root = rootNow() or root
				eachSeen(nil, function(o)
					if o.Name == key and isTab(o) and ours(o) then
						tab = tab or o
					end
				end)
				if tab then
					h.fire(h.wrap(tab), "Activated")
					h.wait(if dead then 1.6 else 0.9)
					local label = at .. " / " .. string.gsub(string.gsub(key, "^Tab_", ""), "^Part_", "")
					read(label, nil, dead)
					deeper(label)
				end
			end
		end
		deeper(name)
	end

	local function life(id: string): () -> ()
		return function()
			A[id]()
		end
	end
	local LIFE = {
		{ "do", life("openActivities"), part = not TOUCH },
		{ "life", life("openLife") },
		{ "goals", life("openGoals") },
		{ "crew", life("openCrew") },
		{ "rankings", life("openRankings") },
		{ "news", life("openNews") },
		{ "guide", life("openGuide") },
		{ "gear", life("openGear") },
		{ "journal", life("openJournal") },
		{ "legacy", life("openLegacy") },
		{ "alerts", life("openAlerts") },
		{ "guild", life("openGuild") },
		{ "gate auction", life("openAuction") },
		{ "forge", life("openForge") },
		{ "association", life("openAssociation") },
		{ "places", life("openPlaces") },
		{ "auction house", life("openAuctionHouse") },
		{ "party", life("openParty") },
		{ "wardrobe", life("openWardrobe") },
		{ "family names", life("openSurnames") },
		{ "story", life("openStory"), part = not TOUCH },
		{ "family", life("openFamily"), part = not TOUCH },
		{ "you", life("openYouPanel"), part = not TOUCH },
		{ "more", life("openMorePanel"), part = not TOUCH },
	}
	local function menu(id: string): () -> ()
		return function()
			HL.menu.press(id)
		end
	end
	local CITY = {
		{ "menu", function()
			HL.menu.toggle()
		end },
		{ "map", menu("map") },
		{ "bag", menu("bag") },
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
		{ "home and guild", function()
			HL.openHome()
		end },
		{ "taxi", function()
			HL.openTaxi()
		end },
		{ "city's guild", life("openGuild") },
	}
	local function windows(at: string, list: any, dead: boolean?)
		print("\n" .. at)
		for i, s in list do
			if (i - 1) % SHARES ~= SHARE - 1 then
				continue
			end
			clean()
			local ok, err = pcall(s[2])
			h.wait(if dead then 3 else 1.4)
			if not ok then
				-- (a window this life can't have yet says so with a notice, or has no door)
				check(string.find(tostring(err), "attempt to call a nil") ~= nil and at == "a new life", s[1] .. ": it opens", err)
			elseif not s.part and not Layers.top() then
				print("  --    " .. s[1] .. ": doesn't open here")
			else
				walk(s[1], s.part, dead)
			end
		end
		clean()
	end
	-- the buttons do something
	local function ways(at: string)
		if SHARE < SHARES then
			return
		end
		print("\n" .. at .. ": what an empty window's button does")
		for _, id in { "invite", "shop", "market", "guild", "party", "do", "gate", "year" } do
			clean()
			h.clearPending()
			local way = Ways.of(id)
			if not way then
				print("  --    " .. id .. ": not from here")
				continue
			end
			-- (pressed where it is: in a window. On a wide screen DO stands beside it already, and the
			-- button gives way to it)
			if at ~= "the city" then
				pcall(A.openGoals)
				h.wait(1)
			end
			local was, n, age, walking = picture(), answers, h.state.life and h.state.life.age, HL.walking
			way.go()
			local did = false
			for _ = 1, 10 do
				h.wait(0.3)
				did = did or answers > n or picture() ~= was or (h.state.life and h.state.life.age) ~= age or HL.walking ~= walking
			end
			check(did, string.format("%s: %s", id, way.text))
			if HL.walking ~= walking and at ~= "the city" then
				h.press("Corner_life")
				h.wait(1.5)
			end
		end
		clean()
		h.clearPending()
	end

	if table.find(PARTS, "new") then
		print("(age " .. tostring(h.state.life.age) .. ")")
		windows("a new life", LIFE)
		ways("a new life")
	end
	-- a licence and nothing else
	h.admin({ op = "stat", stat = "age", value = 12 })
	h.clearPending()
	h.closeSheets()
	pcall(h.call, "getLicence", {})
	h.wait(1)
	h.clearPending()
	h.wait(1)
	if not (h.state.life.hw and h.state.life.hw.licensed) then
		h.admin({ op = "rank", rank = 1 })
	end
	clean()
	h.clearPending()
	if table.find(PARTS, "licence") then
		windows("a license at 12", LIFE)
		ways("a license at 12")
	end
	if table.find(PARTS, "dead") then
		h.net.delay, h.net.none = 0.2, true
		windows("your life, and a server that doesn't answer", LIFE, true)
		h.net.delay, h.net.none = nil, nil
	end
	if table.find(PARTS, "city") or table.find(PARTS, "dead") then
		h.vtask.spawn(function()
			local ok, err = pcall(HL.start)
			check(ok, "client/HunterLive starts", err)
		end)
		h.vtask.spawn(function()
			pcall(h.require(h.clientRoot.Movement).start)
		end)
		h.wait(1.5)
		clean()
		h.clearPending()
		A.walkCity()
		h.wait(2.5)
		h.call("hwGuildHome", { op = "return" })
		h.wait(1)
		check(HL.walking, "in the city")
		if table.find(PARTS, "city") then
			windows("the city", CITY)
			ways("the city")
			if not HL.walking then
				h.clearPending()
				A.walkCity()
				h.wait(2.5)
			end
		end
		if table.find(PARTS, "dead") then
			clean()
			h.net.delay, h.net.none = 0.2, true
			windows("the city, and a server that doesn't answer", CITY, true)
			h.net.delay, h.net.none = nil, nil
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
print("\nhow full each window is (" .. args.device .. ")")
do
	-- (--where dead: nothing but the windows of a silent server were opened, so those are measured)
	if next(dumps) == nil then
		dumps = silent
	end
	for file, words in dumps do
		fs.writeFile(OUT .. "/" .. file .. ".json", words)
	end
	if args.dump then
		fs.writeDir(args.dump .. "/silent-" .. args.device)
		for file, words in silent do
			fs.writeFile(args.dump .. "/silent-" .. args.device .. "/" .. file .. ".json", words)
		end
	end
	local r = process.exec("node", { "tools/gui_render/shoot.js", "--dump", OUT, "--textlint", OUT .. "/fill.json", "--fill", "--no-png", "--bg", "dark", "--scale", "1" }, {})
	local ok, res = pcall(function()
		return serde.decode("json", fs.readFile(OUT .. "/fill.json"))
	end)
	check(r.ok and ok, "every window laid out", string.sub(r.stderr, -300))
	local n, worst = 0, {}
	for _, x in if ok then res.results else {} do
		if x.fill then
			n += 1
			local name = pages[x.state] or x.state
			table.insert(worst, { x.fill.fill, string.format("%3d%%  %s (%d px high)", math.floor(x.fill.fill * 100), name, x.fill.height) })
			if x.fill.fill < 0.5 then
				check(false, name .. ": at least half of its height has something in it", string.format("%d%% of %d px", math.floor(x.fill.fill * 100), x.fill.height))
			end
		end
	end
	check(n > 0, n .. " windows at least half full")
	-- (a short note on a card says all of its words: it takes a second line, it never ends in "...")
	local cut, told = 0, {}
	for _, x in if ok then res.results else {} do
		for _, i in x.issues or {} do
			local id = i.path .. i.text
			if i.kind == "truncated" and not told[id] then
				told[id] = true
				cut += 1
				check(false, (pages[x.state] or x.state) .. ": all of its words", string.format("%s: %s", string.match(i.path, "[^/>]+$") or i.path, i.detail and i.detail.full or i.text))
			end
		end
	end
	check(cut == 0, "no words cut off with \"...\"")
	table.sort(worst, function(a, b)
		return a[1] < b[1]
	end)
	for i = 1, math.min(8, #worst) do
		print("          " .. worst[i][2])
	end
end
print("\nwhat the empty ones say (" .. args.device .. ")")
local list = {}
for _, t in said do
	table.insert(list, t)
end
table.sort(list)
for _, t in list do
	print("  " .. t)
end
if fails > 0 then
	print("\nempty_ui_check " .. args.device .. " FAILED: " .. fails)
	process.exit(1)
end
print("\nempty_ui_check " .. args.device .. ": every window has something in it")
