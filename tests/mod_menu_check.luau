--[[
	THE MOD MENU (BitLeveling): its door, its search, and the menu itself on the real client.

	  1. the door (server/AdminTools/Guard): nonsense, floods, what is asked about first
	  2. "put my life back" (Snapshot): the copy, gifts taken back, nothing bought is touched
	  3. the search (client/UI/AdminIndex) over a small menu
	  4. on the real server and client: a player who is no admin gets nothing at all; nonsense
	     arguments to every action never break the server; the menu opens, finds, runs, pins,
	     asks twice, does it again, and gives the life back
	  5. what opening it costs: objects and milliseconds

		lune run tests/mod_menu_check [-- pure]      pure: only 1 to 3, a second
]]

local process = require("@lune/process")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"

local fails, passes = 0, 0
local function check(ok: any, what: string, detail: any?)
	if ok then
		passes += 1
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	end
end

local server = Loader.preload(Loader.node("src/server/AdminTools", "AdminTools", nil))
local Guard = Loader.require(server.Guard)
local Snapshot = Loader.require(server.Snapshot)
local Actions = Loader.require(server.Actions)
local ui = Loader.preload(Loader.node("src/client/UI", "UI", nil))
local Index = Loader.require(ui.AdminIndex)

print("1. the door")
do
	for _, bad in { "text", 5, true, {}, { op = 5 }, { op = "" }, { op = "a b" }, { op = "__index" }, { op = {} }, { op = "stat", id = string.rep("x", 401) } } :: { any } do
		check(Guard.clean(bad) == nil, "refused: " .. (if type(bad) == "table" then "a table without a sound op" else tostring(bad)))
	end
	check(Guard.clean(nil) == nil, "refused: nothing")
	local big = { op = "stat" }
	for i = 1, 40 do
		big["f" .. string.char(96 + (i % 26) + 1) .. i] = i
	end
	check(Guard.clean(big) == nil, "refused: forty fields")
	local c = Guard.clean({ op = "stat", value = 1 / 0, amount = 0 / 0, rank = -1e300, id = { "x" }, fn = print, ["bad key"] = 1, [1] = 2, note = "\255\254", on = false })
	check(c and c.value == nil and c.amount == nil and c.id == nil and c.fn == nil and c["bad key"] == nil and c[1] == nil and c.note == nil, "inf, nan, tables, functions and broken text are dropped")
	check(c and c.rank == -Guard.MAX_NUMBER and c.on == false, "a number is brought in range, no stays no")
	local now = 0
	local L = Guard.limiter(2, 5, function()
		return now
	end)
	local n = 0
	for _ = 1, 50 do
		n += if L.take(1) then 1 else 0
	end
	check(n == 5 and L.take(2), "a flood: five in a burst, then no more; another admin isn't held up", n)
	now = 1
	check(L.take(1) and L.take(1) and not L.take(1), "a second later: two more")
	check(Guard.ask("kill", {}, nil) and Guard.ask("announce", {}, nil) and not Guard.ask("kill", { sure = true }, nil), "ending a life and announcing are asked about once")
	check(Guard.ask("money", {}, "Ann") and not Guard.ask("money", {}, nil) and not Guard.ask("heal", {}, "Ann"), "somebody else's save is asked about; my own and healing are not")
end

print("2. put my life back")
do
	local snap = Snapshot.new()
	local data = { life = { money = 5, stats = { strength = 3 }, flags = {} }, hlProg = { xp = 10 }, rolls = 3, lunacy = 40, owned = { pass = true }, receipts = { "r1" }, cosmetics = { old = true } }
	check(not snap.restore(1, data), "nothing to give back before a change")
	check(snap.take(1, data) and not snap.take(1, data), "the copy is made once")
	data.life.money = 999
	data.life.stats.strength = 99
	data.life.tested = true
	data.hlProg.xp = 1e6
	data.lunacy += 200
	snap.gift(1, "lunacy", 200)
	data.lunacy += 60 -- bought meanwhile
	table.insert(data.receipts, "r2")
	data.cosmetics.hat = true
	data.cosmetics.bought = true
	snap.unlocked(1, "cosmetics", "hat")
	check(snap.restore(1, data), "it comes back")
	check(data.life.money == 5 and data.life.stats.strength == 3 and data.life.tested == nil and data.hlProg.xp == 10, "life and record as they were, and it counts on the boards again")
	check(data.lunacy == 100 and data.receipts[2] == "r2" and data.owned.pass and data.cosmetics.bought and data.cosmetics.old and not data.cosmetics.hat, "the gift is taken back; what was bought meanwhile stays")
	data.life.money = 7
	check(snap.restore(1, data) and data.life.money == 5 and data.lunacy == 100, "and again, as often as asked")
end

print("3. the search")
do
	local cat: any = { stats = { { id = "strength", name = "Strength" } }, classes = { { id = "mage", name = "Mage" } }, talents = {}, traits = {}, events = { { id = "ev_bread", name = "The Bread Line" }, { id = "ev_x", name = "100% Rain" } }, weapons = { { id = "ashwing", name = "Ashwing", sub = "S-rank" } }, moves = {}, dungeons = {}, districts = {}, elements = {}, gear = {}, conditions = {}, worldEvents = {}, lookOrder = {}, looks = {}, live = {}, stops = { { id = "forge", name = "Forge" } }, titles = {}, rides = {}, codes = {} }
	cat.menu = Actions.build(cat, { hunter = true, studio = true, premium = "Crystals", glow = "Light" })
	local ids, twice = {}, nil
	local groups = {}
	for _, g in cat.menu.groups do
		groups[g.id] = true
	end
	for _, a in cat.menu.actions do
		if ids[a.id] or not groups[a.g] then
			twice = a.id
		end
		ids[a.id] = true
	end
	check(twice == nil, "every action has its own id and a group that exists", twice)
	local index = Index.build(cat)
	local function top(q: string): string
		local e = Index.find(index, q)[1]
		return if e then e.n else "nothing"
	end
	check(top("ashw") == "Weapon: Ashwing", "a weapon by a few letters", top("ashw"))
	check(top("bread") == "Card: The Bread Line", "a card by its name", top("bread"))
	check(top("forge") == "Go to Forge", "a place", top("forge"))
	check(top("rank b") == "B-rank" or top("b-rank") == "B-rank", "a button in a row", top("b-rank"))
	local e = Index.find(index, "money 5000")[1]
	check(e and e.value == 5000 and Index.payload(e, {}).amount == 5000, "money 5000 takes its number", e and e.n)
	e = Index.find(index, "level 1k")[1]
	check(e and e.value == 1000, "level 1k", e and e.n)
	check(#Index.find(index, "zzzzqq") == 0, "nothing for nonsense")
	local w = index.byId["weapon:ashwing"]
	local p = Index.payload(w, { stars = 5, shiny = true, rank = 3 })
	check(p.op == "weaponNamed" and p.base == "ashwing" and p.stars == 5 and p.shiny == true and p.rank == nil, "a weapon goes with the page's stars and shine, and nothing it doesn't use")
	local chip = index.byId["rank/3"]
	check(chip and Index.payload(chip, {}).rank == 2, "the third button of Rank is D", chip and Index.payload(chip, {}).rank)
end

if table.find(process.args, "pure") then
	print(string.format("\nmod_menu_check (pure): %d passed, %d failed", passes, fails))
	process.exit(if fails > 0 then 1 else 0)
end

-- ── the real thing ──────────────────────────────────────────────────────────
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local device = "pc1366"
for _, a in process.args do
	if Rig.DEVICES[a] then
		device = a
	end
end
local h = Rig.boot(device, { pack = "BitLeveling" })
local finished = false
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
	h.wait(3)
	pcall(h.dismissDaily)
	local S = h.S
	local session = h.session()
	local data = session.profile.Data
	local player = nil
	for p in S.sessions do
		player = p
	end
	local Admin = h.require(h.serverRoot.Admin)
	h.clearPending()
	h.closeSheets()
	h.serverLife().age = 24

	print("4. nobody else")
	do
		-- a player on the live game who is not on the list
		local stranger = { UserId = 424242, Name = "Stranger", DisplayName = "Stranger" }
		local cfg = h.Config.admin
		local studio, owner = cfg.studio, cfg.owner
		cfg.studio, cfg.owner = false, false
		local before = data.life.money
		check(not Admin.isAdmin(stranger), "a stranger is no admin")
		local res = S.handlers.adminState(stranger, session, { known = false })
		check(res.ok == false and res.admin == nil and res.catalog == nil, "they get no menu and no list of names")
		local through = nil
		for _, set in { Admin.ops, Admin.lifeOps, Admin.cityOps, Admin.dataOps, Admin.tools.ops } do
			for op in set do
				local r = S.handlers.admin(stranger, session, { op = op, amount = 1000, id = "x", target = player.UserId, sure = true, isAdmin = true, admin = true })
				if r.ok or r.error ~= "Not allowed." or r.admin then
					through = op
				end
			end
		end
		check(through == nil and data.life.money == before, "every action says no to them, and nothing changed", through)
		cfg.studio, cfg.owner = studio, owner
	end

	print("   nonsense from an admin")
	do
		Admin.tools.snap.take(player, data)
		local broke, count = {}, 0
		local junk = {
			{}, { id = "nope", kind = "nope", to = "nope", class = "nope", base = "nope", dungeon = "nope", where = "nope", element = "nope", situation = "nope", stat = "nope", category = "nope", text = "", code = "" },
			{ id = -1, kind = 3, to = 4, class = 5, base = 6, stat = 7, rank = "S", level = "many", amount = "x", value = "y", grade = "z", stars = "w" },
			{ rank = 1e12, level = 1e12, amount = -1e12, value = -1e12, grade = -5, stars = 1e9, ranks = -3, count = 1e9, times = 1e9, id = "" },
			{ rank = 0.5, level = -1, amount = 1e12, value = 1e12, grade = 99, stars = -1, ranks = 1e9, count = -4, on = true, id = "__index", stat = "__metatable" },
		}
		-- (tests/mod_tools_check has these: the quick checks look at everything there is, and years can end a life)
		local skip = { announce = true, codeAdd = true, codeRemove = true, kill = true, quick = true, years = true }
		local clock = os.clock()
		for _, set in { Admin.lifeOps, Admin.dataOps, Admin.cityOps, Admin.tools.ops, Admin.ops } do
			for op in set do
				if skip[op] then
					continue
				end
				for _, j in junk do
					local p = table.clone(j)
					p.op = op
					p.target = player.UserId
					count += 1
					local r
					repeat
						r = S.handlers.admin(player, session, p)
						if r.error == "Slow down a little." then
							h.wait(1)
						end
					until r.error ~= "Slow down a little."
					if type(r) ~= "table" or (r.error and string.find(r.error, "It broke", 1, true)) then
						table.insert(broke, op .. ": " .. tostring(r and r.error))
					end
				end
			end
		end
		check(#broke == 0, count .. " presses with nonsense in them: none broke (" .. math.floor((os.clock() - clock) * 1000) .. " ms)", table.concat(broke, "\n          "))
		local life = data.life
		local sound = life ~= nil and life.money == life.money and life.money >= 0 and life.age >= 0 and life.age <= 1000
		for _, v in (life and life.stats) or {} do
			if type(v) ~= "number" or v ~= v or v < 0 or v > 5000 then
				sound = false
			end
		end
		check(sound, "and the life is still a sound one")
		h.wait(4)
		-- (one press at a time: whoever has pressed a lot is held back, which the next check is about)
		local function said(p: any): string?
			local r
			repeat
				r = S.handlers.admin(player, session, p)
				if r.error == "Slow down a little." then
					h.wait(1)
				end
			until r.error ~= "Slow down a little."
			return r.error
		end
		local e1, e2 = said({ op = "nothing" }), said({ op = "stat", target = 999 })
		check(e1 == "Unknown action." and e2 == "Pick a player who's in the server.", "an unknown action and an unknown player: refused", tostring(e1) .. " | " .. tostring(e2))
		local flood = 0
		local from = os.clock()
		for _ = 1, 200 do
			if S.handlers.admin(player, session, { op = "heal" }).error == "Slow down a little." then
				flood += 1
			end
		end
		-- (a busy test machine takes seconds over them: never more than the burst and eight a second)
		local most = 40 + 8 * (os.clock() - from) + 2
		check(200 - flood <= most, "two hundred at once: held back", (200 - flood) .. " went through, at most " .. math.floor(most) .. " may")
		h.wait(6)
		S.handlers.admin(player, session, { op = "restore" })
		check(data.life ~= nil and data.life.tested == nil, "the life is put back as it was")
		h.wait(1)
	end
	h.clearPending()
	h.closeSheets()

	print("   the menu")
	local function count(): number
		return #h.realPlayerGui:GetDescendants()
	end
	local n0 = count()
	h.wait(1)
	local t = os.clock()
	h.wait(1)
	local idle = os.clock() - t
	t = os.clock()
	check(h.press("QuickMod"), "the MOD button")
	h.wait(1)
	local openMs = (os.clock() - t - idle) * 1000
	local openN = count() - n0
	check(h.has("ModMenu") and h.has("Search"), "it opens with a search box")
	local AdminMenu = h.ui("AdminMenu")
	local costs = {}
	for _, g in { "me", "build", "fight", "gates", "city", "life", "items", "world", "players", "checks", "start" } do
		if h.has("AdminTab_" .. g) or h.has("Tab_" .. g) then
			t = os.clock()
			h.press(if h.has("AdminTab_" .. g) then "AdminTab_" .. g else "Tab_" .. g)
			h.wait(0.5)
			table.insert(costs, string.format("%s %d/%.0fms", g, count() - n0, math.max(0, (os.clock() - t - idle / 2) * 1000)))
		end
	end
	local function type_(text: string)
		h.find("Search").Text = text
		h.wait(0.1)
	end
	local function enter()
		h.fire(h.find("Search"), "FocusLost", true)
		h.wait(0.6)
	end
	local function saidNow(): string
		local s = h.find("ModSaid")
		return if s then s.Text else ""
	end
	local function life(): any
		return data.life
	end
	type_("b-rank")
	enter()
	check(life().form == "hunter_b", "type b-rank, Enter: a B-rank Hunter", saidNow())
	type_("class mage")
	enter()
	check(life().flags.class_mage == true, "class mage", saidNow())
	type_("money 5000")
	local m0 = life().money
	enter()
	check(life().money == m0 + 5000, "money 5000", saidNow())
	check(life().tested == true and h.has("ModRestore"), "it is a test life now, and it can be put back")
	h.press("ModAgain")
	h.wait(0.6)
	check(life().money == m0 + 10000, "again: another 5000", saidNow())
	-- a list of thousands is a dozen rows
	t = os.clock()
	type_("card")
	local searchMs = (os.clock() - t) * 1000
	t = os.clock()
	for _ = 1, 10 do
		h.ui("AdminIndex").find(AdminMenu.mem.index, "card")
	end
	print(string.format("        finding alone: %.1f ms", (os.clock() - t) * 100))
	local rows = 0
	for _, d in h.realPlayerGui:GetDescendants() do
		if string.sub(d.Name, 1, 7) == "ModAct_" and h.visible(d) then
			rows += 1
		end
	end
	check(rows > 3 and rows < 30, "a search with a hundred answers draws only what is in sight", rows)
	type_("")
	-- pin one, and find it at the start
	h.press(if h.has("AdminTab_me") then "AdminTab_me" else "Tab_me")
	h.wait(0.3)
	h.press("Pin_unlockAll")
	h.press(if h.has("AdminTab_start") then "AdminTab_start" else "Tab_start")
	h.wait(0.3)
	check(h.has("ModAct_unlockAll") and h.findText("Pinned") ~= nil, "a pinned one is at the start")
	-- asked once
	h.press(if h.has("AdminTab_me") then "AdminTab_me" else "Tab_me")
	h.wait(0.3)
	h.press("ModAct_kill")
	h.wait(0.4)
	check(life().alive == true and string.find(saidNow(), "Press again", 1, true) ~= nil, "ending the life asks first", saidNow())
	h.press("ModRestore")
	h.wait(0.3)
	h.press("ModRestore")
	h.wait(0.6)
	check(life().money == m0 and life().tested == nil, "put my life back: pressed twice, and it is", saidNow() .. " " .. tostring(life().money))
	-- it steps aside for something in the world
	type_("story card")
	type_("the stopped watch")
	enter()
	check(not h.has("ModMenu") and life().pending ~= nil, "a card by name comes up, and the menu steps aside", tostring(life().pending))
	h.clearPending()
	h.wait(0.5)
	t = os.clock()
	h.press("QuickMod")
	h.wait(1)
	local againMs = (os.clock() - t - idle) * 1000
	h.press("QuickMod")
	h.wait(0.5)
	check(not h.has("ModMenu"), "the same button closes it")

	print("   the Checks page")
	h.press("QuickMod")
	h.wait(0.6)
	h.press(if h.has("AdminTab_checks") then "AdminTab_checks" else "Tab_checks")
	h.wait(1.4)
	check(h.has("LiveNumbers") and h.has("Num_fps") and tonumber(h.find("Num_fps").Value.Text) ~= nil, "the numbers are live", h.has("Num_fps") and h.find("Num_fps").Value.Text)
	h.press("Chip_graphics_2")
	h.wait(0.5)
	check(saidNow() == "Graphics: Low.", "graphics: Low, in one press", saidNow())
	h.press("Chip_graphics_1")
	h.wait(0.3)
	AdminMenu.run("report")
	h.wait(0.8)
	local text = h.has("ReportText") and h.find("ReportText").Text or ""
	check(string.find(text, "BITLEVELING TEST REPORT", 1, true) and string.find(text, "NOT LOOKED AT YET", 1, true) and string.find(text, "ERRORS ON THE SERVER", 1, true), "a report to copy", #text)
	local texts = h.realPlayerGui:FindFirstChild("LifeSimModText")
	if texts then
		texts:Destroy()
	end
	AdminMenu.run("guided")
	h.wait(1)
	check(h.has("WalkBar") and not h.has("ModMenu"), "the walk: a small bar, and the menu steps aside")
	local first = h.has("WalkName") and h.find("WalkName").Text
	h.find("WalkNote").Text = "it | is\nodd"
	h.press("WalkBroken")
	h.wait(1)
	check(h.has("WalkBar") and h.find("WalkName").Text ~= first, "Broken: on to the next", h.has("WalkName") and h.find("WalkName").Text)
	h.press("WalkOk")
	h.wait(2.5)
	local walk = AdminMenu.mem.index.cat.menu.walk
	local M = AdminMenu.mem.marks
	check(M[walk[1].id].mark == "broken" and M[walk[2].id].mark == "ok", "both are marked")
	local Checks = h.ui("AdminChecks")
	local back = Checks.unpack(h.session().profile.Data.modTools.marks)
	check(back[walk[1].id].mark == "broken" and back[walk[1].id].note == "it   is odd" and back[walk[2].id].mark == "ok", "and kept in the tester's own save", h.session().profile.Data.modTools.marks)
	local rep = Checks.text({ walk = walk, marks = M, quick = { { name = "Q", n = 3, wrong = 1, bad = { "one" } } }, errors = { "boom\nat x" }, server = { errors = {} } })
	check(string.find(rep, "BROKEN (1)", 1, true) and string.find(rep, "WRONG  Q (3): 1", 1, true) and string.find(rep, "- boom / at x", 1, true), "the report has the marks, the notes, the checks and the errors", rep)
	h.press("WalkClose")
	h.closeSheets()
	h.clearPending()
	h.wait(0.3)
	check(not h.has("WalkBar"), "the bar closes")

	print("5. what it costs (" .. device .. ")")
	local names = #AdminMenu.mem.index.all
	print(string.format("        opening: %d objects, %.0f ms the first time, %.0f ms after that; %d things to find, a search in %.0f ms", openN, openMs, againMs, names, searchMs))
	print("        groups: " .. table.concat(costs, ", "))
	check(openN < 300, "opening makes fewer than 300 objects (it was 544)", openN)
	finished = true
end, nil, 3000)
if not finished then
	fails += 1
	print("  FAIL  the walk-through stopped before its end:")
	for i = math.max(1, #h.errors - 3), #h.errors do
		print("        " .. tostring(h.errors[i]))
	end
end
print(string.format("\nmod_menu_check: %d passed, %d failed", passes, fails))
process.exit(if fails > 0 then 1 else 0)
