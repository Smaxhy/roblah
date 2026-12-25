--[[
	ONE SCREEN AT A TIME (client/UI/Layers; docs/GUI.md, "The order of the screen").
	The play-test: "guis overlay".
		lune run tests/layers_check                      laptop, tablet and phone
		lune run tests/layers_check -- --device phone    one of them (pc1366 | tablet | phone)
		... --alone                                      each screen alone, drawn; no pairs (quick)
	On the real client, in the walked city and on the life screen: every screen is opened over every
	other one, in both orders.
	  - after each pair the second one is on the screen, whole and alone: the first is hidden or gone
	  - each one (and with an answer to a press beside it) is laid out by tools/gui_render: no two rectangles of different screens lie over each other where both take a press or both hold
	    words (what is under a window's shade can't be pressed and is dimmed: it doesn't count)
	and with each one open: MY LIFE is free of it, and an answer to a press has its own place.
	Closing everything leaves nothing behind.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local device = nil
local alone = table.find(process.args, "--alone") ~= nil
for i, a in process.args do
	if a == "--device" then
		device = process.args[i + 1]
	end
end
if not device then
	local bad = {}
	for _, d in { "pc1366", "tablet", "phone" } do
		if not process.exec("lune", { "run", "tests/layers_check", "--", "--device", d, if alone then "--alone" else nil }, { stdio = "inherit" }).ok then
			table.insert(bad, d)
		end
	end
	if #bad > 0 then
		print("\nlayers_check FAILED on " .. table.concat(bad, ", "))
		process.exit(1)
	end
	print("\nlayers_check: every pair of screens keeps out of each other's way")
	return
end

local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local Loader = require("./loader")
States.pack = "BitLeveling"
local h = Rig.boot(device, { pack = "BitLeveling" })
local dev = Rig.DEVICES[device]
local W, H = dev.width, dev.height
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

-- ── what is on the screen ──
-- (the real layout: every screen alone is drawn by tools/gui_render, which measures what lies over
-- what; a pair is right when it leaves exactly the second one's own frames on the screen)
local OUT = "tools/ui/shots/layers/" .. device
local pages: { any } = {}
local function snap(name: string)
	local json = Rig.dump(h, name, "layers_check")
	table.insert(pages, { name = name, json = json })
end
local SKIP = { LifeSimBack = true, LifeSimFX = true, HunterShiftLock = true, HunterPostFx = true, Toasts = true,
	-- (small pieces of the walking HUD, there or not as the city goes: tests/hud_slots_check)
	CrystalChip = true, JobTracker = true, UpgradePrompt = true, GuildWarHud = true, LiveEvents = true, FirstTips = true, MovementGui = true, HunterCombatHud = true }
local function frames(): { string }
	local out = {}
	for _, g in h.realPlayerGui:GetChildren() do
		if not g:IsA("ScreenGui") or not g.Enabled or SKIP[g.Name] then
			continue
		end
		for _, c in g:GetChildren() do
			for _, x in if c.Name == "Column" then c:GetChildren() else { c } do
				if x:IsA("GuiObject") and x.Visible and (x.BackgroundTransparency < 0.98 or x:FindFirstChild("Plate") ~= nil) and not SKIP[x.Name] then
					table.insert(out, g.Name .. "." .. x.Name)
				end
			end
		end
	end
	table.sort(out)
	return out
end

Rig.run(h, function()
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
	h.admin({ op = "rank", rank = 2 })
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local V3, CF = h.roblox.Vector3, h.roblox.CFrame
	local Map = h.require(h.serverRoot.HunterLive.Map)
	h.roblox.implementMethod("RemoteEvent", "FireServer", function() end)
	local HL = h.require(h.clientRoot.HunterLive)
	local Layers = h.ui("Layers")
	local Notices = h.require(h.clientRoot.Notices)
	h.ui("FirstTips").stop() -- (they point at a thing on purpose; and go when a window opens)
	local Prompt = h.ui("Prompt")
	local Kit = h.ui("Kit")
	h.vtask.spawn(function()
		local ok, err = pcall(HL.start)
		check(ok, "client/HunterLive starts", err)
	end)
	h.vtask.spawn(function()
		pcall(h.require(h.clientRoot.Movement).start)
	end)
	h.wait(1.5)

	local function clean()
		for _ = 1, 8 do
			local top = Layers.top()
			if not top then
				break
			end
			if top.kind == "card" then
				h.clearPending()
			elseif not Layers.back() then
				Layers.clear()
			end
			h.wait(0.35)
		end
		h.closeSheets()
		Layers.clear()
		Notices.clear()
		h.wait(0.3)
	end
	local A = h.actions
	local live = h.realPlayerGui:FindFirstChild("HunterLiveGui")
	live = live and h.wrap(live)
	-- (as its key does it: a window may be up, and the corner's other buttons under it)
	local function menu(id: string)
		return function()
			HL.menu.press(id)
		end
	end
	local CITY = {
		{ "menu", function() HL.menu.toggle() end },
		{ "map", menu("map") },
		{ "bag", menu("bag") },
		{ "friends", menu("friends") },
		{ "what's on", menu("whatson") },
		{ "class", function() h.ui("LadderPanel").open(live, { call = h.call, view = { ready = true, next = 1, nextMark = "S+", tier = 0, cap = 1, licensed = true, subs = {} } }) end },
		{ "moves", function() HL.openLoadout() end },
		{ "gear", function() HL.openGear() end },
		{ "settings", function() HL.openSettings() end },
		{ "work board", function() h.require(h.clientRoot.WorkBoards).open(h.call, "JOBS") end },
		{ "auction", function() A.openAuctionHouse() end },
		{ "association", function() A.openAssociation() end },
		{ "forge", function() A.openForge() end },
		-- (the weapon strings are in the fight menu alone: UI/CityMenu)
		{ "a question", function() Kit.window({ parent = live, name = "Ask", title = "Sure?", fit = true, kind = "ask", zIndex = 130 }) end },
	}
	local card = nil
	for _, id in { "bl_story", "ev_school" } do
		if S.sim.eventsById[id] then
			card = id
		end
	end
	if not card then
		for id, e in S.sim.eventsById do
			if e.choices and not e.scene and not e.when and (card == nil or id < card) then
				card = id
			end
		end
	end
	local LIFE = {
		{ "activities", function() A.openActivities() end },
		{ "life", function() A.openLife() end },
		{ "gear", function() A.openGear() end },
		{ "party", function() A.openParty() end },
		{ "menu", function() A.openMenu() end },
		{ "news", function() A.openNews() end },
		{ "goals", function() A.openGoals() end },
		{ "forge", function() A.openForge() end },
		{ "association", function() A.openAssociation() end },
		{ "auction", function() A.openAuctionHouse() end },
		{ "places", function() A.openPlaces() end },
		{ "a question", function() Prompt.show(h.realPlayerGui.LifeSimSheets and h.wrap(h.realPlayerGui.LifeSimSheets.Column), { title = "Sure?", text = "It can't be undone.", buttons = { { label = "Yes" }, { label = "No" } } }) end },
		{ "a card", function()
			if h.state.life.pending then
				A.showDecision(true)
			else
				h.admin({ op = "event", id = card })
			end
		end },
	}

	local function pairsOf(where: string, screens: { any }, ready: () -> ())
		print(string.format("%s, %s (%d x %d)", where, device, W, H))
		-- each alone: it opens, UI/Layers has it, MY LIFE and an answer have room
		local good = {}
		for _, s in screens do
			ready()
			clean()
			local ok, err = pcall(s[2])
			h.wait(0.7)
			local top = Layers.top()
			if ok and not top and where == "your life" then
				print("  --    " .. s[1] .. ": a page of the screen itself here, no window")
				continue
			end
			if not ok or not top then
				check(false, s[1] .. " opens, and is the one on the screen", err or "nothing in UI/Layers")
				continue
			end
			table.insert(good, s)
			s.frames, s.rank = frames(), top.rank
			local slug = string.gsub(where .. " " .. s[1], "[^%w]+", "-")
			snap(slug)
			Notices.answer("That needs one more year first.", "warning")
			h.wait(0.4)
			snap(slug .. "-answer")
			Notices.clear()
		end
		local wrong, n = {}, 0
		for _, a in if alone then {} else good do
			for _, b in good do
				-- (the bag IS the Gear page: opening it again with its own key closes it)
				if a == b or ((a[1] == "bag" or a[1] == "gear") and (b[1] == "bag" or b[1] == "gear")) then
					continue
				end
				ready()
				clean()
				pcall(a[2])
				h.wait(0.5)
				pcall(b[2])
				h.wait(0.6)
				n += 1
				-- (a question stays over what opens under it)
				local want = if a.rank > b.rank then a.frames else b.frames
				local shown = {}
				for _, e in Layers.list() do
					if e.kind ~= "scene" and not e.hidden and (not e.toggle or e.on) and h.visible(e.frame) then
						table.insert(shown, e.name)
					end
				end
				local now, extra, less = frames(), {}, {}
				for _, f in now do
					if not table.find(want, f) then
						table.insert(extra, f)
					end
				end
				for _, f in want do
					if not table.find(now, f) then
						table.insert(less, f)
					end
				end
				if #shown > 1 or #extra > 0 or #less > 0 then
					table.insert(wrong, string.format("%s, then %s: %s%s%s", a[1], b[1], if #shown > 1 then "both show (" .. table.concat(shown, " ") .. ") " else "", if #extra > 0 then "too much: " .. table.concat(extra, " ") .. " " else "", if #less > 0 then "missing: " .. table.concat(less, " ") else ""))
				end
			end
		end
		check(#wrong == 0, string.format("%d pairs: one of them, whole and alone, each time", n), #wrong .. " wrong")
		for i = 1, math.min(12, #wrong) do
			print("          " .. wrong[i])
		end
		ready()
		clean()
		check(not Layers.up(), "closed: nothing is left", Layers.top() and Layers.top().name)
	end

	A.walkCity()
	h.wait(1.5)
	h.call("hwGuildHome", { op = "return" })
	pairsOf("the city", CITY, function()
		if not HL.walking then
			A.walkCity()
			h.wait(1)
		end
		local ch = me.Character
		if ch and ch.PrimaryPart then
			ch:PivotTo(CF.new((Map.spawns[2] or Map.spawns[1]) + V3.new(14, 3, 6)))
		end
	end)
	clean()
	snap("the-city")
	h.press("Corner_life")
	h.wait(1)
	snap("your-life")
	pairsOf("your life", LIFE, function()
		h.clearPending()
	end)
	finished = true
end, nil, 4000)

if #pages > 0 then
	print("what lies over what, in the real layout")
	pcall(fs.removeDir, OUT)
	fs.writeDir(OUT)
	for _, x in pages do
		fs.writeFile(OUT .. "/" .. x.name .. ".json", x.json)
	end
	local r = process.exec("node", { "tools/gui_render/shoot.js", "--dump", OUT, "--textlint", OUT .. "/textlint.json", "--over", "--no-png", "--bg", "dark", "--scale", "1" }, {})
	local okRead, res = pcall(function()
		return serde.decode("json", fs.readFile(OUT .. "/textlint.json"))
	end)
	check(r.ok and okRead and #res.results == #pages, string.format("%d screens drawn", #pages), string.sub(r.stderr, -300))
	if okRead then
		for _, x in res.results do
			local seen, n = {}, 0
			for _, i in x.issues do
				local line = string.format("%s: %s '%s' over %s '%s'", i.sub, i.path, i.text, i.other.path, i.other.text)
				if not seen[line] then
					seen[line] = true
					n += 1
				end
			end
			check(n == 0, x.state .. ": nothing lies over anything", n)
			local k = 0
			for line in seen do
				k += 1
				if k <= 4 then
					print("          " .. line)
				end
			end
		end
	end
end
if not finished then
	check(false, "the check ran to the end")
end
if fails > 0 then
	print(string.format("\nlayers_check (%s): %d FAILED", device, fails))
	process.exit(1)
end
print(string.format("\nlayers_check (%s): every check passed", device))
