--[[
	THE MOD MENU, END TO END (BitLeveling): the real server and client (tools/ui/rig.luau), a
	life walking the live city, the menu opened from the MOD button, and its buttons pressed one
	by one: each goes client -> server/Admin -> a change the player sees (the life, the Hunter
	record, the character in the city, a Gate, a card on screen, the toast).

	  1. the tabs: BitLeveling's ten, and nothing of the old game's on any of them
	  2. Hunter: rank, class, level, mastery, stars, limits, the Leveler, Rank Day
	  3. Gear: a weapon by class, money in billions, every title, a ride, a chest at their feet
	  4. City: the taxi, a home, a guild, healing the body
	  5. Gates: a Red Gate opened in the city, a Double Dungeon's card to walk into
	  6. World and Story: a city event, a world event, a world arc
	  7. Effects: a move's effect, sent to the player's screen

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

	-- the toasts the menu shows (what the server said)
	local toasts = {}
	local toast0 = h.ctx.toast
	h.ctx.toast = function(text, ...)
		table.insert(toasts, tostring(text))
		if toast0 then
			return toast0(text, ...)
		end
	end
	local function lastToast(): string
		return toasts[#toasts] or ""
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
	h.assert(h.press("QuickMod"), "no MOD button")
	h.wait(1)
	local function tab(name: string): boolean
		local ok = h.press("AdminTab_" .. name)
		h.wait(0.5)
		return ok
	end
	local function press(name: string, what: string): boolean
		local n0 = #toasts
		local ok = h.press(name)
		if not ok then
			check(false, what, "no " .. name .. " button")
			return false
		end
		h.waitFor(function()
			return #toasts > n0
		end, 10, "no answer to " .. name)
		h.wait(0.3)
		return true
	end

	print("1. the tabs")
	for _, name in { "World", "Gates", "Hunter", "Gear", "City", "Story", "Look", "Talents", "Codes", "Effects" } do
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
		check(ok and #found == 0, "the " .. name .. " tab, nothing of the old game's on it", table.concat(found, ", "))
	end
	for _, gone in { "Server", "Player", "Power", "Fights" } do
		check(not h.has("AdminTab_" .. gone), "no " .. gone .. " tab (the old game's)")
	end

	print("2. Hunter")
	tab("Hunter")
	if press("Rank_B", "rank B") then
		local f = h.state.life and h.state.life.form
		local shown = if type(f) == "table" then tostring(f.id or f.name) else tostring(f)
		check(life.form == "hunter_b" and life.flags.licensed and (shown == "hunter_b" or string.find(shown or "", "B-rank", 1, true) ~= nil), "rank B: the server's life and the screen's", tostring(shown))
	end
	if press("Class_ranger", "class Ranger") then
		check(life.flags.class_ranger and life.gw.class == "ranger", "class: Ranger", lastToast())
	end
	local Progression = h.require(h.sharedRoot.Hunter.Progression)
	if press("Level_1000", "level 1,000") then
		check(Progression.levelOf(data.hlProg.xp) == 1000 and string.find(lastToast(), "1000", 1, true) ~= nil, "Hunter Level 1,000", lastToast())
	end
	if press("Mastery_5", "mastery V") then
		check(string.find(lastToast(), "mastery V", 1, true) ~= nil and next(data.hlProg.mastery) ~= nil, "every move awakened (mastery V)", lastToast())
	end
	if press("Stars_10", "stars 10") then
		check(next(data.hlProg.asc) ~= nil, "ascendant stars at 10", lastToast())
	end
	if press("Limit999", "limit 999") then
		check(S.sim:statCap(life, "strength") >= 999, "limits at 999", S.sim:statCap(life, "strength"))
	end
	if press("MakeLeveler", "the Leveler") then
		check(life.flags.leveler == true, "the Leveler", lastToast())
	end
	if press("RankDay_A", "Rank Day A") then
		h.wait(0.5)
		check(life.pending == "aw_rankday_A" and h.state.life and h.state.life.pending ~= nil, "Rank Day again: the A-rank card is on screen", tostring(life.pending))
	end
	h.clearPending()
	-- (the card closed: the menu opens again where it was)
	if not h.has("AdminTab_Hunter") then
		h.press("QuickMod")
		h.wait(1)
	end
	tab("Hunter")
	if press("Rank_A", "rank A again") then
		check(life.form == "hunter_a", "rank A", lastToast())
	end

	print("3. Gear")
	tab("Gear")
	h.press("WClass_tanker")
	h.wait(0.3)
	h.press("WShiny")
	h.wait(0.3)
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
	if press("Weapon_S", "an S-rank weapon") then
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
	if press("Money_10000", "ten billion") then
		check(life.money == m0 + 10000 and h.state.life and h.state.life.money == life.money, "money: +10 billion on the screen", lastToast())
	end
	if press("TitleAll", "every title") then
		local n = 0
		for _ in data.hlProg.titles do
			n += 1
		end
		check(n == #Progression.TITLES, "every title", n)
	end
	if press("Ride_gw_ride_heli", "a helicopter") then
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
	if press("DropChest_C", "a chest at their feet") then
		check(chests() == c0 + 1, "a C-rank chest at their feet", lastToast())
	end

	print("4. City")
	tab("City")
	local Travel = h.require(h.serverRoot.HunterLive.Travel)
	local Map = h.require(h.serverRoot.HunterLive.Map)
	if press("Go_park", "the taxi to Grand Park") then
		local spot = Travel.spotFor(Map, Travel.byId.park, nil)
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local d = if spot and root then (root.Position - spot).Magnitude else math.huge
		check(d < 8, "the taxi: they're at Grand Park", string.format("%.1f studs away; %s", d, lastToast()))
	end
	if press("Home_home_townhouse", "a townhouse") then
		check(life.home and life.home.id == "home_townhouse", "a home", lastToast())
	end
	if press("Go_home", "the taxi home") then
		check(string.find(lastToast(), "Home", 1, true) ~= nil, "and the taxi home", lastToast())
	end
	local G = S.Content.hunterWorld.guilds
	local gid = nil
	for _, d in h.realPlayerGui:GetDescendants() do
		if d:IsA("GuiButton") and string.sub(d.Name, 1, 6) == "Guild_" and h.visible(d) then
			gid = string.sub(d.Name, 7)
			break
		end
	end
	if gid and press("Guild_" .. gid, "join a guild") then
		check(G.guildOf(life) and G.guildOf(life).id == gid, "joined " .. tostring(G.byId[gid].name), lastToast())
	end
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Health = math.max(1, hum.MaxHealth * 0.2)
	end
	life.stats.vitality = 5
	if press("Revive", "heal") then
		check(life.stats.vitality >= S.sim:maxHealthOf(life) and (not hum or hum.Health >= hum.MaxHealth), "healed, body and life", lastToast())
	end

	print("5. Gates")
	tab("Gates")
	h.press("GateRank_B")
	h.wait(0.3)
	h.press("GateKind_red")
	h.wait(0.3)
	local n0 = #S.HunterLive.incidents
	if press("OpenGate", "a Red Gate in the city") then
		local inc = S.HunterLive.incidents[#S.HunterLive.incidents]
		check(#S.HunterLive.incidents == n0 + 1 and inc and inc.kind == "red", "a Red Gate opened near them", lastToast())
	end
	if press("GateCard_double", "a Double Dungeon card") then
		h.wait(0.5)
		check(type(life.pending) == "string" and string.match(life.pending, "^hw_double_") ~= nil and h.state.life.pending ~= nil, "a Double Dungeon's card on screen (GO IN walks into it)", tostring(life.pending))
	end
	h.clearPending()
	if not h.has("AdminTab_World") then
		h.press("QuickMod")
		h.wait(1)
	end

	print("6. World and Story")
	tab("World")
	if press("Live_crystalRain", "crystal rain") then
		local on = false
		for _, ev in (S.HunterLive.events and S.HunterLive.events.list) or {} do
			if ev.kind == "crystalRain" then
				on = true
			end
		end
		check(on, "crystal rain falls on the city", lastToast())
	end
	local weId = S.Content.worldEvents.order[1]
	if press("World_" .. weId, "a world event") then
		local cur = S.WorldEvents and S.WorldEvents.current()
		check(cur and cur.id == weId, "a world event: " .. tostring(cur and cur.name), lastToast())
	end
	h.clearPending()
	if not h.has("AdminTab_Story") then
		h.press("QuickMod")
		h.wait(1)
	end
	tab("Story")
	if press("Arc_isle", "Saltwind Island") then
		h.wait(0.5)
		check(type(life.pending) == "string" and string.match(life.pending, "^ws_isle_") ~= nil, "Saltwind Island begins, its card on screen", tostring(life.pending))
	end
	h.clearPending()
	if not h.has("AdminTab_Effects") then
		h.press("QuickMod")
		h.wait(1)
	end

	print("7. Effects")
	tab("Effects")
	h.press("FxClass_mage")
	h.wait(0.3)
	h.press("FxSlot_G")
	h.wait(0.3)
	h.press("FxAwake")
	h.wait(0.3)
	local f0 = #fired
	if press("PlayFx", "a Mage's ultimate, awakened") then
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
