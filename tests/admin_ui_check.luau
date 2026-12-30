--[[
	THE MOD MENU, END TO END (BitLeveling): the real server and client (tools/ui/rig.luau), a
	life walking the live city, the menu opened from the MOD button, and its buttons pressed one
	by one: each goes client -> server/Admin -> a change the player sees (the life, the Hunter
	record, the character in the city, a Gate, a card on screen, the toast).

	  1. the groups: nothing of the old game's on any of them
	  2. Build: rank, class, level, mastery, stars, limits, the Leveler; Rank Day
	  3. Items: a weapon by class and by name, money, every title, a ride, a chest at their feet
	  4. City: going to a place, a home, a guild, healing the body
	  5. Gates: a Red Gate opened in the city, a Double Dungeon's card to walk into
	  6. City, World and Life: a city event, a world event, a story arc
	  7. Fight: a move's effect, sent to the player's screen
	  8. an answer you can see, whatever has the screen (UI/Layers "mod"): a card, a question,
	     results, a scene, a panel; and from every button in the city, in a Gate and in the life
	(the menu's own search, pins and settings: tests/mod_menu_check)

		lune run tests/admin_ui_check [-- --verbose]
	Prints one line a check; exits 1 on a failure.
]]

local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"

local verbose = table.find(process.args, "--verbose") ~= nil
local h = Rig.boot("pc", { pack = "BitLeveling", verbose = verbose })
local fails, passes = 0, 0
local finished = false
local function check(ok: any, what: string, detail: any?)
	if ok then
		passes += 1
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	end
end

-- the old game's words, on any tab
local OLD = { "make them a color", "blood ", "years old", "technique", "trainer", "wrath", "gluttony", "sloth", "tremor", "rupture", "sinking", "poise", "one in a district", "one in the city", "color_fixer", "set 400", "extreme events", "3:40", "mastery (0-5)" }

Rig.run(h, function()
	-- a life, the way a player gets one: the owner's menu and creator, state by state (as flows_check)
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
	h.wait(3)
	pcall(h.dismissDaily)
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local session = h.session()
	local data = session.profile.Data
	local life = h.serverLife()
	local player = nil
	for p in S.sessions do
		player = p
	end

	-- what the server said to the last press: the menu's own line, or a toast when it stepped aside
	local toasts = {}
	local toast0 = h.ctx.toast
	h.ctx.toast = function(text, ...)
		table.insert(toasts, tostring(text))
		if toast0 then
			return toast0(text, ...)
		end
	end
	local words = ""
	local function lastToast(): string
		return words
	end
	-- the walked city's messages to this player (a move's effect)
	local fired = {}
	if S.HunterLive and S.HunterLive.admin then
		local fire0 = S.HunterLive.admin.fire
		S.HunterLive.admin.fire = function(p, msg)
			table.insert(fired, msg)
			return fire0(p, msg)
		end
	end

	-- walk the city (the owner's rule: a licensed, ranked Hunter; the mod menu's own rank op gives both)
	h.admin({ op = "rank", rank = 1 })
	local walk = h.call("hwWalk", { on = true })
	h.wait(2)
	local ch = player and player.Character
	check(ch ~= nil and ch:FindFirstChild("HumanoidRootPart") ~= nil, "walking the city spawns the character", walk and walk.error)

	-- open the menu
	local AdminMenu = h.ui("AdminMenu")
	local function open()
		if not h.has("ModMenu") then
			h.assert(h.press("QuickMod"), "no MOD button")
			h.wait(1)
		end
	end
	open()
	AdminMenu.mem.stay = true
	local function tab(name: string): boolean
		open()
		local ok = h.press("AdminTab_" .. name)
		h.wait(0.5)
		return ok
	end
	-- (a row by its id: "level", a button in it: "rank/5", a line of its list: "go:park")
	local function press(id: string, what: string, value: any?): boolean
		open()
		if not AdminMenu.mem.index.byId[id] then
			check(false, what, "the menu has no " .. id)
			return false
		end
		h.find("ModSaid").Text = ""
		AdminMenu.run(id, value)
		h.waitFor(function()
			local s = h.find("ModSaid")
			return s ~= nil and s.Text ~= "" and s.Text ~= "..."
		end, 10, "no answer to " .. id)
		words = h.find("ModSaid").Text
		h.wait(0.3)
		return true
	end
	local knobs = AdminMenu.mem.knobs

	print("1. the groups")
	for _, name in { "start", "me", "build", "fight", "gates", "city", "life", "items", "world", "players" } do
		local ok = tab(name)
		local found = {}
		if ok then
			for _, d in h.realPlayerGui:GetDescendants() do
				if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and h.visible(d) then
					local low = string.lower(d.Text .. " " .. (if d:IsA("TextBox") then d.PlaceholderText else ""))
					for _, w in OLD do
						if string.find(low, w, 1, true) then
							table.insert(found, w)
						end
					end
				end
			end
		end
		check(ok and #found == 0, "the " .. name .. " group, nothing of the old game's on it", table.concat(found, ", "))
	end
	for _, gone in { "Server", "Player", "Power", "Fights" } do
		check(not h.has("AdminTab_" .. gone), "no " .. gone .. " group (the old game's)")
	end

	print("2. Build")
	if press("rank/5", "rank B") then
		local f = h.state.life and h.state.life.form
		local shown = if type(f) == "table" then tostring(f.id or f.name) else tostring(f)
		check(life.form == "hunter_b" and life.flags.licensed and (shown == "hunter_b" or string.find(shown or "", "B-rank", 1, true) ~= nil), "rank B: the server's life and the screen's", tostring(shown))
	end
	if press("class/5", "class Ranger") then
		check(life.flags.class_ranger and life.gw.class == "ranger", "class: Ranger", lastToast())
	end
	local Progression = h.require(h.sharedRoot.Hunter.Progression)
	if press("level/5", "level 1,000") then
		check(Progression.levelOf(data.hlProg.xp) == 1000 and string.find(lastToast(), "1000", 1, true) ~= nil, "Hunter Level 1,000", lastToast())
	end
	if press("mastery/3", "mastery V") then
		check(string.find(lastToast(), "mastery V", 1, true) ~= nil and next(data.hlProg.mastery) ~= nil, "every move awakened (mastery V)", lastToast())
	end
	if press("stars/4", "stars 10") then
		check(next(data.hlProg.asc) ~= nil, "ascendant stars at 10", lastToast())
	end
	if press("limits/1", "limit 999") then
		check(S.sim:statCap(life, "strength") >= 999, "limits at 999", S.sim:statCap(life, "strength"))
	end
	if press("leveler/1", "the Leveler") then
		check(life.flags.leveler == true, "the Leveler", lastToast())
	end
	if press("rankDay/5", "Rank Day A") then
		h.wait(0.5)
		check(life.pending == "aw_rankday_A" and h.state.life and h.state.life.pending ~= nil, "Rank Day again: the A-rank card is on screen", tostring(life.pending))
		check(h.has("ModMenu") and h.visible(h.find("ModSaid")), "and the menu is still there, with its answer")
	end
	h.clearPending()
	if press("rank/6", "rank A again") then
		check(life.form == "hunter_a", "rank A", lastToast())
	end

	print("3. Items")
	knobs.class, knobs.shiny = "tanker", true
	local Weapons = h.require(h.sharedRoot.Hunter.Weapons)
	local function weapons(): { [string]: number }
		local out = {}
		for _, id in life.stash or {} do
			out[id] = (out[id] or 0) + 1
		end
		if life.gear and life.gear.weapon then
			out[life.gear.weapon] = (out[life.gear.weapon] or 0) + 1
		end
		return out
	end
	local w0 = weapons()
	if press("weaponGrade/6", "an S-rank weapon") then
		local got = nil
		for id, n in weapons() do
			if n > (w0[id] or 0) then
				got = id
			end
		end
		local base, _, shiny = Weapons.parse(got or "")
		check(base and Weapons.classOf(base) == "tanker" and shiny and string.find(lastToast(), "Gave ", 1, true) == 1, "a weapon: a Tanker's, S-rank, Shiny (" .. lastToast() .. ")", got)
	end
	local m0 = life.money
	if press("money", "ten billion", 10000) then
		check(life.money == m0 + 10000 and h.state.life and h.state.life.money == life.money, "money: +10 billion on the screen", lastToast())
	end
	if press("titleAll", "every title") then
		local n = 0
		for _ in data.hlProg.titles do
			n += 1
		end
		check(n == #Progression.TITLES, "every title", n)
	end
	if press("ride:gw_ride_heli", "a helicopter") then
		check(string.find(lastToast(), "Helicopter", 1, true) ~= nil, "a ride: the helicopter", lastToast())
	end
	local Workspace = require("./loader").globals.game:GetService("Workspace")
	local world = Workspace:FindFirstChild("BitLevelingLive")
	local function chests(): number
		local n = 0
		for _, d in (world and world:GetChildren()) or {} do
			if d.Name == "TestChest" then
				n += 1
			end
		end
		return n
	end
	local c0 = chests()
	if press("chestDrop/3", "a chest at their feet") then
		check(chests() == c0 + 1, "a C-rank chest at their feet", lastToast())
	end

	print("4. City")
	local Travel = h.require(h.serverRoot.HunterLive.Travel)
	local Map = h.require(h.serverRoot.HunterLive.Map)
	if press("go:park", "the taxi to Grand Park") then
		local spot = Travel.spotFor(Map, Travel.byId.park, nil)
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local d = if spot and root then (root.Position - spot).Magnitude else math.huge
		check(d < 8, "the taxi: they're at Grand Park", string.format("%.1f studs away; %s", d, lastToast()))
	end
	if press("home:home_townhouse", "a townhouse") then
		check(life.home and life.home.id == "home_townhouse", "a home", lastToast())
	end
	if press("go:home", "the taxi home") then
		check(string.find(lastToast(), "Home", 1, true) ~= nil, "and the taxi home", lastToast())
	end
	local G = S.Content.hunterWorld.guilds
	local gid = G.list[1].id
	if gid and press("guild:" .. gid, "join a guild") then
		check(G.guildOf(life) and G.guildOf(life).id == gid, "joined " .. tostring(G.byId[gid].name), lastToast())
	end
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Health = math.max(1, hum.MaxHealth * 0.2)
	end
	life.stats.vitality = 5
	if press("heal", "heal") then
		check(life.stats.vitality >= S.sim:maxHealthOf(life) and (not hum or hum.Health >= hum.MaxHealth), "healed, body and life", lastToast())
	end

	print("5. Gates")
	knobs.rank, knobs.kind = 4, "red"
	local n0 = #S.HunterLive.incidents
	if press("gateOpen", "a Red Gate in the city") then
		local inc = S.HunterLive.incidents[#S.HunterLive.incidents]
		check(#S.HunterLive.incidents == n0 + 1 and inc and inc.kind == "red", "a Red Gate opened near them", lastToast())
	end
	if press("gateCard/3", "a Double Dungeon card") then
		h.wait(0.5)
		check(type(life.pending) == "string" and string.match(life.pending, "^hw_double_") ~= nil and h.state.life.pending ~= nil, "a Double Dungeon's card on screen (GO IN walks into it)", tostring(life.pending))
	end
	h.clearPending()
	knobs.rank = 0

	print("6. City, World and Life")
	if press("live:crystalRain", "crystal rain") then
		local on = false
		for _, ev in (S.HunterLive.events and S.HunterLive.events.list) or {} do
			if ev.kind == "crystalRain" then
				on = true
			end
		end
		check(on, "crystal rain falls on the city", lastToast())
	end
	local weId = S.Content.worldEvents.order[1]
	if press("world:" .. weId, "a world event") then
		local cur = S.WorldEvents and S.WorldEvents.current()
		check(cur and cur.id == weId, "a world event: " .. tostring(cur and cur.name), lastToast())
	end
	h.clearPending()
	-- (every Saltwind in the menu is the island with a story: never the card story that was there before it)
	for _, id in { "arc/1", "island/1" } do
		if press(id, "Saltwind Island") then
			h.wait(1)
			local R = S.HunterLive.arcs and S.HunterLive.arcs.islands
			check(R and R.run ~= nil and R.run.arc == "saltwind" and life.pending == nil, id .. ": the island itself is on its way, no card", tostring(life.pending) .. " " .. lastToast())
			if R and R.run then
				R.stop()
			end
			h.wait(1)
		end
	end
	h.clearPending()

	print("7. Fight")
	knobs.awakened = true
	local ult = nil
	for _, ab in h.require(h.sharedRoot.Hunter.Abilities).forClass("mage") do
		if ab.slot == "G" and ab.class == "mage" then
			ult = ab.id
		end
	end
	local f0 = #fired
	if press("moveFx:" .. tostring(ult), "a Mage's ultimate, awakened") then
		h.wait(1)
		local cast, ability = nil, nil
		for i = f0 + 1, #fired do
			if fired[i].fx == "abilityCast" then
				cast = fired[i]
			elseif fired[i].fx == "ability" then
				ability = fired[i]
			end
		end
		check(cast and ability and ability.slot == "G" and ability.awakened == true, "the move's effect goes to their screen (cast, then the move)", lastToast())
	end

	print("8. whatever has the screen")
	local Layers = h.ui("Layers")
	local Kit = h.ui("Kit")
	local function menuThere(what: string)
		local w = h.has("ModMenu") and h.find("ModMenu")
		check(w and h.visible(w) and h.visible(h.find("ModSaid")) and tab("build"), what .. ": the menu stays, and its buttons press", Layers.top() and Layers.top().name)
	end
	h.clearPending()
	open()
	for _, kind in { "panel", "menu", "card", "ask", "results", "scene" } do
		local f = Kit.new("Frame", { Name = "Try_" .. kind, Size = h.roblox.UDim2.fromOffset(300, 200), Parent = h.find("ModMenu").Parent })
		local e = Layers.open(f, { kind = kind })
		h.wait(0.2)
		menuThere("a " .. kind .. " comes up")
		check(f.Visible == not (kind == "panel" or kind == "menu" or kind == "ask"), "  and the " .. kind .. (if f.Visible then " goes on under it" else " steps aside"))
		e.drop()
		f:Destroy()
	end

	-- every row of the menu once: its first button, or the first line of its list. What asks first is
	-- only asked; what types a word, sends you walking through the checks or ends the server is left out
	local SKIP = { walk = true, guided = true, pick = true, report = true }
	local function sweep(where: string)
		local silent, n, hidden, notold = {}, 0, {}, {}
		for _, a in AdminMenu.mem.index.cat.menu.actions do
			if a.form or (a.c and SKIP[a.c]) or (a.p and (a.p.op == "restore" or a.p.op == "codeAdd" or a.p.op == "codeRemove")) or a.g == "players" then
				continue
			end
			local index = AdminMenu.mem.index
			local id = a.id
			if a.list then
				local lines = h.ui("AdminIndex").children(index, a)
				id = lines[1] and lines[1].id
			elseif a.chips then
				id = a.id .. "/1"
			end
			if not id or not index.byId[id] then
				continue
			end
			open()
			local before = life.pending
			local t0 = #toasts
			h.find("ModSaid").Text = ""
			AdminMenu.run(id, if a.inp and not a.chips then (if a.inp[3] then "x" else 3) else nil)
			local t, words2, by = 0, nil, nil
			while t < 6 and not words2 do
				h.wait(0.2)
				t += 0.2
				local s = h.has("ModSaid") and h.find("ModSaid")
				if s and s.Text ~= "" and s.Text ~= "..." then
					words2, by = s.Text, s
				elseif not h.has("ModMenu") and #toasts > t0 then
					words2 = toasts[#toasts]
				end
			end
			n += 1
			if not words2 then
				table.insert(silent, id)
			elseif by and not h.visible(by) then
				table.insert(hidden, id)
			end
			local HL = h.require(h.clientRoot.HunterLive)
			if words2 and HL.walking and life.pending and life.pending ~= before and not a.ask and not string.find(words2, "MY LIFE", 1, true) then
				table.insert(notold, id)
			end
			if not life.alive then
				break
			end
		end
		check(n > 40 and #silent == 0 and #hidden == 0, string.format("%s: %d buttons, an answer you can see from each", where, n), "silent: " .. table.concat(silent, " ") .. "  hidden: " .. table.concat(hidden, " "))
		check(#notold == 0, "  and a card it put into the life is said", table.concat(notold, " "))
	end
	sweep("in the city")
	h.closeSheets()
	h.clearPending()

	h.closeSheets()
	print(string.format("%d passed, %d failed", passes, fails))
	finished = true
end, nil, 1200)
if not finished then
	fails += 1
	print("  FAIL  the walk-through stopped before its end:")
	for i = math.max(1, #h.errors - 3), #h.errors do
		print("        " .. tostring(h.errors[i]))
	end
end
process.exit(if fails > 0 then 1 else 0)
