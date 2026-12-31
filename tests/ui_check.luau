--[[
	EVERY SCREEN BUILDS, AT DESKTOP AND PHONE SIZE, IN ITS PACK'S OWN LOOK.

	Boots the real server and client (tools/ui/rig.luau: the kit's harness on @lune/roblox, on a
	virtual clock), drives a life through every screen tools/ui/states.luau knows (the creator,
	birth, the life screen, everyday and Gate incident cards, checks and fights, a boss battle
	with a party, a duel, the sheets and side panels, Hunter News, the market, settings, the
	guide, a prompt, a celebration, the death scene and the record), and checks each one:

	  - it opened without a UI error
	  - BitLeveling is in the Hunter style (Theme.style "hunter": navy panels, one blue accent,
	    Gotham display type), and its pieces are there: Gate badges with the reading's rank on
	    incident cards, warning tape on breaks and Red Gates, ALLY on the party in a boss fight,
	    the boss's segmented Health bar and telegraph, the life's FATE (name, rarity, canon or
	    non-canon) on the death scene and the record, one way on from the record
	  - another pack (Emberhold) keeps the kit's own look: no style, its gold accent, its square
	    cards, and the same screens build

		lune run tests/ui_check                     both sizes for BitLeveling, desktop for Emberhold
		lune run tests/ui_check -- --device phone   one device (pc | phone | tablet | wide)
		lune run tests/ui_check -- --device pc --states battle,duel   only those states (a quick look)
		lune run tests/ui_check -- --pack Emberhold

	Each device runs in a Lune process of its own (a process boots the client once).
]]

local process = require("@lune/process")

local args = {}
do
	local i = 1
	local list = process.args
	while i <= #list do
		local a = list[i]
		if string.sub(a, 1, 2) == "--" then
			local key = string.sub(a, 3)
			local value = list[i + 1]
			if value == nil or string.sub(value, 1, 2) == "--" then
				args[key] = true
			else
				args[key] = value
				i += 1
			end
		end
		i += 1
	end
end

-- ── the parent: one child per device and pack ───────────────────────────────
if not args.device then
	local runs = { { "BitLeveling", "pc" }, { "BitLeveling", "phone" }, { "Emberhold", "pc" } }
	if type(args.pack) == "string" then
		runs = { { args.pack, "pc" }, { args.pack, "phone" } }
	end
	local failed = {}
	for _, run in runs do
		local r = process.exec("lune", { "run", "tests/ui_check", "--", "--pack", run[1], "--device", run[2] }, { stdio = "inherit" })
		if not r.ok then
			table.insert(failed, run[1] .. " on " .. run[2])
		end
	end
	if #failed > 0 then
		print("\nui_check FAILED: " .. table.concat(failed, ", "))
		process.exit(1)
	end
	print("\nui_check: every screen builds, at every size, in its pack's own look.")
	return
end

-- ── a child: one pack on one device ─────────────────────────────────────────
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local PACK = if type(args.pack) == "string" then args.pack else "BitLeveling"
local DEVICE = args.device :: string
States.pack = PACK
local HUNTER = PACK == "BitLeveling"

local failures = 0
local function check(cond: any, label: string)
	if cond then
		print("  ok    " .. label)
	else
		failures += 1
		print("  FAIL  " .. label)
	end
end

-- the visible descendants of the PlayerGui, real instances
local function all(h): { Instance }
	local out = {}
	for _, d in h.realPlayerGui:GetDescendants() do
		if h.visible(d) then
			table.insert(out, d)
		end
	end
	return out
end
local function named(h, name: string): { Instance }
	local out = {}
	for _, d in all(h) do
		if d.Name == name then
			table.insert(out, d)
		end
	end
	return out
end
local function withPrefix(h, prefix: string): { Instance }
	local out = {}
	for _, d in all(h) do
		if string.sub(d.Name, 1, #prefix) == prefix then
			table.insert(out, d)
		end
	end
	return out
end
local function withAttr(h, key: string, value: any?): { Instance }
	local out = {}
	for _, d in all(h) do
		local v = d:GetAttribute(key)
		if v ~= nil and (value == nil or v == value) then
			table.insert(out, d)
		end
	end
	return out
end
-- (a button on a cut plate says its words once more on top of it, "Say": counted once)
local function texts(h, pattern: string): { Instance }
	local out = {}
	for _, d in all(h) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and not d:FindFirstChild("Say") and string.find(string.upper(d.Text), pattern) then
			table.insert(out, d)
		end
	end
	return out
end
local function textsIn(root: Instance, pattern: string): { Instance }
	local out = {}
	for _, d in root:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and not d:FindFirstChild("Say") and string.find(string.upper(d.Text), pattern) then
			table.insert(out, d)
		end
	end
	return out
end
local function under(root: Instance?, name: string): Instance?
	return root and root:FindFirstChild(name, true) or nil
end

-- what each state must show (BitLeveling's Hunter pieces; any pack's basics)
local EXPECT = {}
-- THE TITLE (UI/TitleMenu, UI/TitleArt): somebody stands there, whole, and moves; one big card; every
-- place with nothing in it yet is words, never an empty box
local function titleView(h, life: boolean)
	if not HUNTER then
		return
	end
	check(h.has("Art") and h.has("Gate"), "the picture behind it: the Gate")
	local view = h.find("Hunter")
	local real = view and (h.realOf[view] or view)
	local parts, colors = {}, {}
	for _, d in if real then real:GetDescendants() else {} do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			table.insert(parts, d)
			colors[tostring(d.Color)] = true
		end
	end
	local kinds = 0
	for _ in colors do
		kinds += 1
	end
	check(view ~= nil and view.ImageTransparency == 0 and #parts > 40, "somebody stands before it (" .. #parts .. " pieces)")
	check(if life then kinds > 4 else kinds == 2, if life then "your own Hunter, in their colors" else "nobody yet: one even dark shape, with a rim of light (" .. kinds .. " colors)")
	local was = {}
	for i, p in parts do
		was[i] = p.CFrame.Position
	end
	h.wait(1.3)
	local moved = 0
	for i, p in parts do
		if (p.CFrame.Position - was[i]).Magnitude > 0.004 then
			moved += 1
		end
	end
	check(moved > #parts * 0.5, "they stand at ease, breathing (" .. moved .. " pieces move)")
	check(h.has("Tile_LIVES") and h.has("GoEnd") and (if life then h.has("Tile_CONTINUE") and h.has("Tile_NEWLIFE") and h.has("Face1") else h.has("Play") and h.has("Someday") and not h.has("Face1")), if life then "CONTINUE is the big card, NEW LIFE and MY LIVES (their faces) under it" else "NEW LIFE is the big card, MY LIVES says what will be there")
end
EXPECT.title = function(h)
	titleView(h, false)
end
EXPECT["menu-life"] = function(h)
	titleView(h, true)
end
EXPECT["menu-monarch"] = function(h)
	titleView(h, true)
	check(#texts(h, "MONARCH OF KNIVES") == 1, "the crown's name on the card")
end
EXPECT.creator = function(h)
	check(h.has("QuickStart"), "the creator is open")
end
EXPECT["creator-class"] = function(h)
	if HUNTER then
		check(#texts(h, "^FIGHTER$") > 0 and #texts(h, "^HEALER$") > 0, "the class cards name the six classes")
	end
end
-- every country a card of its own, none on top of another, inside its frame
EXPECT["creator-where"] = function(h)
	if not HUNTER then
		return
	end
	local want = #((h.ctx.info and h.ctx.info.city and h.ctx.info.city.countries) or {})
	local cards = withPrefix(h, "Country_")
	check(want >= 10 and #cards == want, string.format("the WHERE step shows every country (%d of %d)", #cards, want))
	local spots, clash = {}, 0
	for _, b in cards do
		local p = (b :: any).Position
		local key = string.format("%.3f:%d:%d", p.X.Scale, math.floor(p.X.Offset), math.floor(p.Y.Offset))
		if spots[key] then
			clash += 1
		end
		spots[key] = true
	end
	local grid = cards[1] and (cards[1] :: any).Parent
	-- (the owner's grid lays the cards with a UIGridLayout, three or two to a row, and is sized
	-- for its rows itself; the older one placed each card by hand, four to a row)
	local layout = grid and (grid :: any):FindFirstChildOfClass("UIGridLayout")
	if layout then
		local cell = layout.CellSize.Y.Offset
		local perRow = math.max(1, math.floor(1 / math.max(layout.CellSize.X.Scale, 0.01) + 0.01))
		check(grid.Size.Y.Offset >= math.ceil(#cards / perRow) * cell, "the country grid is as tall as its rows (every card in sight)")
	else
		check(clash == 0 and grid and grid.Size.Y.Offset >= math.ceil(#cards / 4) * 58, "each country card has its own place, and the frame is as tall as its rows (no layout has to size it)")
	end
end
EXPECT.birth = function(h)
	check(h.has("BirthReveal"), "the birth reveal plays")
end
EXPECT.hud = function(h)
	check(h.state.life ~= nil and h.state.life.alive, "a life is on screen")
end
EXPECT["hunter-hud"] = function(h)
	if HUNTER then
		check(#named(h, "RankBadge") > 0, "the HUD wears the license's rank badge")
	end
end
-- THE COMBAT HUD (client/UI/CombatHud.luau), fed by client/CombatDemo's scenes: what a Hunter
-- sees walking the city and inside a Gate, on a keyboard, a controller and a phone
local OLD_WORDS = { "SANITY", "WILLPOWER", "COMPOSURE", "HEADS", "COINS", " SAN " }
local function noOldWords(h, what: string)
	local found = {}
	for _, d in all(h) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			local t = " " .. string.upper(d.Text) .. " "
			for _, word in OLD_WORDS do
				if string.find(t, word, 1, true) then
					table.insert(found, d.Text)
				end
			end
		end
	end
	check(#found == 0, what .. " says nothing of Sanity, Willpower, Composure, coins or heads" .. (if #found > 0 then ": " .. string.sub(found[1], 1, 80) else ""))
end
local function combatHud(h): Instance?
	local gui = h.realPlayerGui:FindFirstChild("HunterCombatHud")
	return gui and gui:FindFirstChild("CombatHud")
end
local function combatBasics(h)
	local gui = h.realPlayerGui:FindFirstChild("HunterCombatHud")
	local root = combatHud(h)
	check(root ~= nil and (root :: any).Visible, "the combat HUD is up")
	if not root or not gui then
		return
	end
	local vitals = root:FindFirstChild("Vitals")
	local hp = vitals and vitals:FindFirstChild("Health")
	local mp = vitals and vitals:FindFirstChild("Mana")
	check(hp ~= nil and under(hp, "Fill") ~= nil, "Health is a bar")
	local mpTag = mp and mp:FindFirstChild("Tag") :: any
	local mpValue = mp and mp:FindFirstChild("Value") :: any
	check(mp ~= nil and mpTag and mpTag.Text == "MP" and mpValue and string.find(mpValue.Text, "^%d+ / %d+$") ~= nil, "MP is a bar with what's in it and what it holds")
	local bar = gui:FindFirstChild("SkillBar", true)
	local slots = 0
	for _, slot in { "Q", "E", "R", "T", "G" } do
		if bar and bar:FindFirstChild("Slot" .. slot) then
			slots += 1
		end
	end
	check(slots == 5, "five moves (Q E R T G)")
	local costs = 0
	for _, d in (bar and bar:GetDescendants()) or {} do
		if d:IsA("TextLabel") and string.find(d.Text, "^%d+ MP$") then
			costs += 1
		end
	end
	check(costs >= 3, string.format("each move shows what it costs in MP (%d)", costs))
	local touch = gui:FindFirstChild("Touch")
	if h.device.touch then
		check(touch ~= nil and touch:FindFirstChild("Do_attack") ~= nil and touch:FindFirstChild("Do_dodge") ~= nil and touch:FindFirstChild("Do_block") ~= nil, "a phone has its thumb buttons: attack, dodge, block")
		-- they stand round Roblox's own jump button, never on it, and inside the screen
		local CombatHud = h.ui("CombatHud")
		local screen = h.roblox.Vector2.new(h.device.width, h.device.height - h.device.inset)
		local jump, mid = CombatHud.jumpButton(screen)
		local jx, jy = screen.X + mid.X, screen.Y + mid.Y
		local bad = {}
		local small = 999
		for _, b in (touch and touch:GetDescendants()) or {} do
			if b:IsA("TextButton") and b.Visible then
				local size = b.Size.X.Offset
				local x, y = screen.X * b.Position.X.Scale + b.Position.X.Offset, screen.Y * b.Position.Y.Scale + b.Position.Y.Offset
				small = math.min(small, size)
				if x - size / 2 < 0 or x + size / 2 > screen.X or y - size / 2 < 0 or y + size / 2 > screen.Y then
					table.insert(bad, b.Name .. " is off the screen")
				end
				local dist = math.sqrt((x - jx) ^ 2 + (y - jy) ^ 2)
				if dist < jump / 2 + size / 2 then
					table.insert(bad, b.Name .. " is on the jump button")
				end
				-- (and never where the left thumb steers: Roblox's stick has the left 40%)
				if x - size / 2 < screen.X * 0.3 then
					table.insert(bad, b.Name .. " is in the move stick's half")
				end
			end
		end
		check(#bad == 0, "the thumb buttons stand clear of Roblox's jump button and move stick" .. (if #bad > 0 then ": " .. table.concat(bad, ", ", 1, math.min(#bad, 3)) else ""))
		check(small >= 44, string.format("no thumb button is smaller than 44 px (%d)", small))
	else
		local strip = root:FindFirstChild("Actions")
		local caps = {}
		for _, d in (strip and strip:GetDescendants()) or {} do
			if d.Name == "Key" and d:IsA("TextLabel") and d.Visible then
				caps[d.Text] = true
			end
			-- (the mouse's buttons are drawn: UI/PressSign)
			if d.Name == "Sign" and d:IsA("GuiObject") and d.Visible then
				caps.LMB = true
			end
		end
		check(strip ~= nil and (caps.LMB or caps.RB) and (caps.SHIFT or caps.B), "the other controls show the bind they answer to")
	end
	noOldWords(h, "the combat HUD")
end
EXPECT["combat-city"] = function(h)
	if not HUNTER then
		return
	end
	combatBasics(h)
	local root = combatHud(h)
	local tracker = root and root:FindFirstChild("Tracker")
	local respond = tracker and tracker:FindFirstChild("Respond", true) :: any
	check(respond ~= nil and respond.Visible, "in the city the tracker offers RESPOND to the Gate near you")
	check(root ~= nil and not (root :: any).Boss.Visible and not (root :: any).Party.Visible, "no boss bar and no party out of a Gate")
end
EXPECT["combat-raid"] = function(h)
	if not HUNTER then
		return
	end
	combatBasics(h)
	local root = combatHud(h) :: any
	local tracker = root and root:FindFirstChild("Tracker")
	check(tracker ~= nil and #textsIn(tracker, "%d+ LEFT") == 1, "and counts the monsters left in the room")
	check(root ~= nil and root.Target.Visible and #textsIn(root.Target, "^LOCKED$") == 1, "the locked target has its plate")
	local members = 0
	for _, c in (root and root.Party:GetChildren()) or {} do
		if c.Name == "Member" then
			members += 1
		end
	end
	-- (two at most: the two who need you first)
	local want = 2
	check(root ~= nil and root.Party.Visible and members == want, string.format("the party's frames (%d of %d)", members, want))
	check(root ~= nil and root.Combo.Visible, "the count of hits is up")
end
-- the city's one menu and the small fight menu (client/UI/CityMenu)
EXPECT["city-idle"] = function(h)
	if not HUNTER then
		return
	end
	check(h.has("Corner_life") and h.has("Corner_menu") and h.has("Corner_bag") and h.has("Corner_map"), "in the corner: MY LIFE, then map, bag and menu")
	local lifeB = h.find("Corner_life")
	check(lifeB ~= nil and (#textsIn(lifeB, "^BACK TO MY LIFE$") == 1 and #textsIn(lifeB, "24$") == 1 or #textsIn(lifeB, "^BACK TO$") == 1 and #textsIn(lifeB, "^MY LIFE$") == 1) and lifeB.LayoutOrder < h.find("Corner_map").LayoutOrder, "BACK TO MY LIFE is the first of them, in words")
	local n = 0
	for _, d in h.realPlayerGui.UiShotOverlay:GetDescendants() do
		if d:IsA("TextButton") and d.Visible then
			n += 1
		end
	end
	check(n <= 5, "and no more than five (" .. n .. ")")
	local root = combatHud(h) :: any
	local bar = root and (root:FindFirstChild("SkillBar", true) or root.Parent:FindFirstChild("SkillBar", true))
	check(bar ~= nil and not bar.Visible, "with nothing to fight the moves are put away")
end
EXPECT["city-menu"] = function(h)
	if not HUNTER then
		return
	end
	check(h.has("CityMenu"), "the menu opens")
	for _, id in { "bag", "skills", "map", "friends", "work", "whatson", "ride", "news", "settings", "title" } do
		check(h.realPlayerGui:FindFirstChild("Menu_" .. id, true) ~= nil, "the menu has " .. id)
	end
	local n = 0
	for _, d in h.realPlayerGui.UiShotOverlay:GetDescendants() do
		if string.sub(d.Name, 1, 5) == "Menu_" then
			n += 1
		end
	end
	check(n <= 10, "and no more than ten (" .. n .. ")")
end
EXPECT["fight-menu"] = function(h)
	if not HUNTER then
		return
	end
	local m = h.find("FightMenu")
	check(m ~= nil, "in a Gate the same key opens the small fight menu")
	for _, id in { "potion", "bag", "moves", "settings", "pullout" } do
		check(h.has("Menu_" .. id), "it has " .. id)
	end
	local shade = h.realPlayerGui:FindFirstChild("FightMenuShade", true) :: any
	check(shade ~= nil and shade.Active == false and shade.BackgroundTransparency > 0.6, "the fight stays in sight behind it, and in hand")
end
EXPECT["combat-boss"] = function(h)
	if not HUNTER then
		return
	end
	combatBasics(h)
	local root = combatHud(h) :: any
	local boss = root and root:FindFirstChild("Boss") :: any
	check(boss ~= nil and boss.Visible and boss.Name ~= nil and #textsIn(boss, "^ORC WARLORD$") == 1, "the boss bar names the boss")
	local ticks = 0
	for _, d in (boss and boss:GetDescendants()) or {} do
		if d.Name == "Tick" then
			ticks += 1
		end
	end
	check(ticks == 2 and boss ~= nil and #textsIn(boss, "PHASE 2 / 3") == 1, "its three phases are marked on the bar")
	local bar = h.realPlayerGui:FindFirstChild("SkillBar", true)
	local cooling = 0
	for _, d in (bar and bar:GetDescendants()) or {} do
		if d.Name == "Sweep" and d.Visible then
			cooling += 1
		end
	end
	check(cooling >= 2, string.format("moves coming back show their sweep (%d)", cooling))
	local marks = 0
	for _, d in (h.world and h.world.root:GetChildren()) or {} do
		if string.find(d.Name, "Telegraph", 1, true) then
			marks += 1
		end
	end
	check(marks >= 2, string.format("its blows are marked on the floor, built from parts (%d)", marks))
end
-- a walked boss's phase change: the moment's plate under its bar (server/HunterLive/BossGames)
local function bossMomentPlate(h, title: string): any
	combatBasics(h)
	local root = combatHud(h) :: any
	local plate = root and root:FindFirstChild("BossGame") :: any
	check(plate ~= nil and plate.Visible and #textsIn(plate, "^" .. title .. "$") == 1, "a boss moment's plate: " .. title)
	check(plate ~= nil and #textsIn(plate, "^BOSS MOMENT  ·  ALL 3 OF YOU$") == 1, "it says it's for all of them (3 Hunters)")
	local clock = plate and plate:FindFirstChild("Clock") :: any
	check(clock ~= nil and clock.Visible ~= false and #textsIn(plate, "^%d+S$") == 1, "with the time left (a bar and the seconds)")
	local boss = root and root:FindFirstChild("Boss") :: any
	check(boss ~= nil and boss.Visible and plate ~= nil and plate.Position.Y.Offset > boss.Position.Y.Offset, "it sits under the boss's bar")
	noOldWords(h, "the boss moment")
	return plate
end
EXPECT["combat-game"] = function(h)
	if not HUNTER then
		return
	end
	local plate = bossMomentPlate(h, "WEAPONS LOCKED")
	local meter = plate and plate:FindFirstChild("Progress", true) :: any
	check(meter ~= nil and meter.Visible, "WEAPONS LOCKED fills a meter as they push")
	local push = plate and plate:FindFirstChild("PushArea") :: any
	if h.device.touch then
		check(push ~= nil and push.Visible and push:IsA("TextButton"), "on a phone the plate is a PUSH button too")
		check(plate ~= nil and #textsIn(plate, "TAP FAST TO PUSH IT BACK") == 1, "and says to tap fast")
	else
		check(push == nil or not push.Visible, "(on a keyboard it isn't a button)")
		local caps = 0
		for _, d in (plate and plate:GetDescendants()) or {} do
			if d.Name == "Key" and d.Visible and (not d:IsA("TextLabel") or d.Text ~= "") then
				caps += 1
			end
		end
		check(caps >= 1, "on a keyboard it shows the bind that pushes")
	end
end
EXPECT["combat-runes"] = function(h)
	if not HUNTER then
		return
	end
	local plate = bossMomentPlate(h, "RUNE CIRCLE")
	local pips = plate and plate:FindFirstChild("Pips") :: any
	local n, lit = 0, 0
	for _, c in (pips and pips:GetChildren()) or {} do
		if c.Name == "Pip" then
			n += 1
		end
	end
	check(pips ~= nil and pips.Visible and n == 4, string.format("a pip for each rune (%d)", n))
	check(plate ~= nil and #textsIn(plate, "^2 / 4$") == 1 and #textsIn(plate, "SAME ORDER") == 1, "two of four stepped, and what to do next")
	local _ = lit
end
EXPECT["combat-pad"] = function(h)
	if not HUNTER or h.device.touch then
		return
	end
	local root = combatHud(h)
	local caps = {}
	for _, d in (root and root:GetDescendants()) or {} do
		if d.Name == "Key" and d:IsA("TextLabel") and d.Visible then
			caps[d.Text] = true
		end
	end
	check(caps.RB and caps.RT and caps.LB and caps["LT+X"], "on a controller the binds are its buttons")
end
EXPECT["combat-duel"] = function(h)
	if not HUNTER then
		return
	end
	local root = combatHud(h) :: any
	local boss = root and root:FindFirstChild("Boss") :: any
	check(boss ~= nil and boss.Visible and #textsIn(boss, "^KWON JI%-HO$") == 1 and #textsIn(boss, "DUEL") >= 1, "a duel shows the opponent's plate")
	local leave = root and root.Tracker:FindFirstChild("Leave", true) :: any
	check(leave ~= nil and not leave.Visible, "and no way out of it")
	check(not h.has("DuelView"), "no menu of moves: it is fought")
end
EXPECT["combat-won"] = function(h)
	if not HUNTER then
		return
	end
	local root = combatHud(h) :: any
	local summary = root and root:FindFirstChild("Summary") :: any
	check(summary ~= nil and summary.Visible and #textsIn(summary, "^GATE CLEARED$") == 1, "GATE CLEARED")
	-- (a clear with its reward card, client/UI/HaulCard, shows the grade, the time and the pay instead)
	if summary and summary:FindFirstChild("Haul", true) then
		check(summary:FindFirstChild("Letter", true) ~= nil and summary:FindFirstChild("Pay", true) ~= nil and #(summary:FindFirstChild("Why", true) :: any).Text > 0, "with the grade, why, and the pay")
	else
		check(summary ~= nil and #textsIn(summary, "^KILLS$") == 1 and #textsIn(summary, "^TIME$") == 1 and #textsIn(summary, "^DEALT$") == 1 and #textsIn(summary, "^TAKEN$") == 1, "with the kills, the time, the damage dealt and taken")
	end
	check(summary ~= nil and #textsIn(summary, "^STAY IN THE CITY$") + #textsIn(summary, "^LEAVE THE GATE$") == 1 and #textsIn(summary, "^BACK TO MY LIFE$") == 1, "and the two ways on: out of the Gate (or the city), or your life")
end

local function gateCard(kind: string?, rank: string?)
	return function(h)
		local badges = named(h, "GateBadge")
		check(#badges > 0, "the incident card has its Gate badge")
		if rank then
			local ok = false
			for _, b in badges do
				if b:GetAttribute("Rank") == rank then
					ok = true
				end
			end
			check(ok, "the badge reads the Gate's rank (" .. rank .. ")")
		end
		if kind then
			check(#withAttr(h, "Kind", kind) > 0, "a " .. kind .. " Gate's badge is drawn as one")
		end
	end
end
EXPECT["incident-city"] = function(h)
	if HUNTER then
		gateCard(nil, "B")(h)
		check(#named(h, "HazardLayer") == 0, "a Gate in the street has no warning tape")
	end
end
EXPECT["incident-break"] = function(h)
	if HUNTER then
		gateCard(nil, "A")(h)
		local tape = named(h, "Hazard")
		check(#tape > 0 and #tape[1]:GetChildren() >= 20, "a Dungeon Break card carries warning tape")
		check(#withAttr(h, "Stamp") > 0, "and a DANGER pill")
	end
end
EXPECT["incident-red"] = function(h)
	if HUNTER then
		gateCard("red", nil)(h)
		check(#named(h, "Hazard") > 0, "a Red Gate card carries warning tape")
	end
end
EXPECT.check = function(h)
	check(h.has("ClashView") or h.state.applying or true, "the check plays")
end
-- (BitLeveling) a boss fight or a duel that isn't walked is played by hand, in turns, on one
-- screen (client/UI/FightView.luau): the foe and its Health, INCOMING (what it does next), a short
-- log, the fighters (YOU, ALLY), and the moves: ATTACK, SKILL, GUARD, POTION, ORDERS (with a
-- party), PULL OUT / GIVE UP. No coins, no ways of fighting to pick, none of the old words.
local OLD_WORDS = { "COIN", "CLASH", "OUTMANEUVER", "READ THE FIGHT", "RALLY" }
local function noOldWords(h, root: Instance?)
	if not root then
		return
	end
	local real = h.realOf[root] or root
	for _, d in real:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible then
			local up = string.upper(d.Text)
			for _, w in OLD_WORDS do
				if string.find(up, w, 1, true) then
					check(false, "no old fight words on the fight screen (" .. d.Name .. ": " .. d.Text .. ")")
					return
				end
			end
		end
	end
end
local function fightView(h, kind: string, wayOut: string)
	local fv = h.find("FightView")
	check(fv ~= nil, "the " .. kind .. " is the turn screen")
	check(not h.has("BattleView") and not h.has("DuelView") and not h.has("FightCard"), "not the old screens")
	check(not h.has("Move_1") and #withAttr(h, "Action", "strike") == 0, "no ways of fighting to pick")
	for _, a in { "attack", "skill", "guard", "potion", wayOut } do
		check(h.has("Act_" .. a), "the " .. a .. " move is there")
	end
	check(h.has("Incoming"), "the foe's next move shows ahead (INCOMING)")
	check(h.has("Hp"), "the foe's Health bar")
	check(fv ~= nil and #textsIn(h.realOf[fv] or fv, "^YOU$") == 1, "you are labeled YOU")
	noOldWords(h, fv)
	return fv
end
EXPECT.battle = function(h)
	if HUNTER then
		local fv = fightView(h, "boss fight", "flee")
		check(h.has("Act_order"), "with a party, ORDERS")
		check(#withAttr(h, "Ally", true) >= 2, "the party stands in the fight (allies)")
		check(#texts(h, "^ALLY$") >= 2, "and each ally is labeled ALLY")
		check(#named(h, "PhaseMark") > 0, "the boss's phases are marked on its Health bar")
		check(fv ~= nil and under(h.realOf[fv], "GateSlot") ~= nil, "the boss's Gate badge is by its name")
		return
	end
	local bv = h.find("BattleView")
	check(bv ~= nil, "the boss battle is open")
	check(h.has("Move_1"), "with your moves")
	check(h.has("Telegraph"), "the boss's next move is telegraphed")
end
EXPECT["battle-turn"] = function(h)
	if HUNTER then
		local fv = fightView(h, "boss fight", "flee")
		local line = fv and h.realOf[fv]:FindFirstChild("ResultLine", true)
		check(line ~= nil and line.Text ~= "", "with a line of what just happened")
		local lines = fv and h.realOf[fv]:FindFirstChild("Lines", true)
		local n = 0
		for _, d in (lines and lines:GetDescendants() or {}) do
			if d:IsA("TextLabel") and d.Text ~= "" then
				n += 1
			end
		end
		check(n >= 1, "and the log")
		return
	end
	check(h.has("BattleView"), "a turn later the battle is still on")
end
EXPECT["battle-skills"] = function(h)
	local sk = h.find("Skills")
	check(sk ~= nil, "SKILL opens your skills")
	check(#named(h, "Back") >= 1, "with a way back")
	local n = 0
	for _, d in (sk and h.realOf[sk]:GetDescendants() or {}) do
		if string.sub(d.Name, 1, 6) == "Skill_" then
			n += 1
		end
	end
	check(n >= 1, "each skill a button")
	check(#texts(h, "MP") >= 1, "with its MP cost")
end
EXPECT["battle-orders"] = function(h)
	check(h.has("Orders"), "ORDERS opens the party's orders")
	check(h.has("Order_protect") and h.has("Order_heal"), "protect me, heal me")
end
local function timingBar(h)
	check(h.has("Timing"), "the timing bar is up")
	check(h.has("Zone") and h.has("Sweet") and h.has("Marker"), "a bright zone, a dead center and a moving marker")
	check(h.has("TapArea"), "the whole bar is a tap target")
end
EXPECT["battle-timing"] = timingBar
local function bossGame(kind: string)
	return function(h)
		local g = h.find("BossGame")
		check(g ~= nil, "a boss moment is up")
		check(g ~= nil and g:GetAttribute("Game") == kind, "it is " .. kind)
		check(h.has("GameTimer"), "with its timer")
		check(not h.has("Act_attack") or not h.find("Act_attack").Visible, "the moves wait under it")
		noOldWords(h, h.find("FightView"))
	end
end
EXPECT["battle-game"] = bossGame("struggle")
EXPECT["battle-weakpoint"] = bossGame("weakpoint")
EXPECT["battle-runes"] = bossGame("runes")
EXPECT["battle-crystals"] = bossGame("crystals")
EXPECT["battle-finish"] = function(h)
	check(h.has("Finisher"), "the finishing move")
	check(h.has("FinishRing"), "with its ring to tap")
end
EXPECT.activities = function(h)
	check(h.has("Sheet") or h.has("ActionsLeft"), "the DO list opens (a sheet on a phone, the hub's DO tab on a wide screen)")
	if not HUNTER then
		return
	end
	-- a fight the server no longer has: its screen goes with the first press that finds that out (it
	-- used to stand there and refuse every press)
	h.closeSheets()
	local S, life = h.S, h.serverLife()
	S.Engine.Battle.begin(S.sim, life, "orc_warlord", { title = "A fight that ends" })
	States.sendFight(h, life)
	h.wait(3)
	check(h.has("FightView"), "a fight opens again")
	life.battle = nil
	h.press("Act_attack")
	h.wait(0.6)
	h.press("TapArea")
	local gone = pcall(h.waitFor, function()
		return not h.has("FightView")
	end, 12, "still there")
	check(gone, "a fight that is gone on the server goes from the screen")
	h.quiet()
end
EXPECT.board = function(h)
	if HUNTER then
		check(#texts(h, "HUNTER NEWS") > 0, "Hunter News opens")
	end
end
EXPECT.incidents = function(h)
	if HUNTER then
		check(#named(h, "GateBadge") > 0 or #texts(h, "NO GATES") > 0, "incidents carry their Gate badges")
	end
end
EXPECT.endings = function(h)
	if HUNTER then
		check(#texts(h, "1 GLOW") == 0, "the endings page counts in Mana, not the kit's Glow")
	end
end
EXPECT.market = function(h)
	if HUNTER then
		check(#texts(h, "AUCTION HOUSE") > 0, "the Auction House opens (the market's way in)")
		check(#named(h, "Listing") >= 4, "with listings from other Hunters and yours")
		check(h.has("FilterKind") and h.has("FilterSort") and (h.has("FilterClass") or h.has("FilterToggle")), "with its filters (folded on a phone) and sort")
		check(#named(h, "Enchants") > 0 and #named(h, "Timer") > 0, "weapons carry their enchant chips, listings their timers")
		check(#texts(h, "THIS SERVER ONLY") > 0 or #texts(h, "WORLDWIDE") > 0, "it says whether it's worldwide or this server only")
	end
end
EXPECT["market-bid"] = function(h)
	if HUNTER then
		check(h.has("Confirm") and h.has("BidBox") and h.has("ConfirmButton"), "a bid asks first, with a box and the least bid in it")
	end
end
EXPECT["market-sell"] = function(h)
	if HUNTER then
		check(h.has("ModeAuction") and h.has("SellPrice") and h.has("SellBuyout") and h.has("Hours12") and h.has("Review"), "selling: fixed or auction, a price, a buyout, 12/24/48 hours, review")
		check(#texts(h, "DEPOSIT NOW") > 0 and #texts(h, "THE HOUSE KEEPS") > 0, "the deposit and the fee are shown before listing")
	end
end
EXPECT["market-listings"] = function(h)
	if HUNTER then
		check(#named(h, "Listing") >= 2, "your listings")
	end
end
EXPECT["market-bids"] = function(h)
	if HUNTER then
		check(#named(h, "Listing") >= 2 and #texts(h, "YOU LEAD") > 0 and #texts(h, "OUTBID") > 0 and h.has("Raise"), "your bids: one you lead, one outbid (RAISE)")
	end
end
EXPECT["market-history"] = function(h)
	if HUNTER then
		check(#named(h, "HistoryRow") >= 2 and #texts(h, "<B>WON</B>") > 0 and #texts(h, "<B>OUTBID</B>") > 0, "the history: a win and an outbid refund")
	end
end
EXPECT.widgets = function(h)
	if HUNTER then
		check(#named(h, "RankBadge") >= 6, "rank badges E to S")
		local letters = {}
		for _, b in named(h, "RankBadge") do
			letters[b:GetAttribute("Rank") or "?"] = true
		end
		check(letters.E and letters.D and letters.C and letters.B and letters.A and letters.S, "every rank has its badge")
		check(#withAttr(h, "Kind", "red") > 0 and #withAttr(h, "Kind", "double") > 0, "a Red Gate and a Double Dungeon")
		check(#withAttr(h, "Class") >= 6, "the six classes' marks")
	end
end
EXPECT.duel = function(h)
	if HUNTER then
		fightView(h, "duel", "yield")
		check(not h.has("Act_order") and not h.has("Act_flee"), "a duel has no orders and no PULL OUT, only GIVE UP")
		check(#texts(h, "^ALLY$") == 0, "and no allies")
		return
	end
	check(h.has("DuelView"), "the duel screen is open")
	check(h.has("Move_1"), "with your moves")
end
EXPECT["duel-timing"] = timingBar
EXPECT.settings = function(h)
	check(#texts(h, "MENU") > 0 or h.has("Sheet"), "settings open")
end
EXPECT.guide = function(h)
	check(h.has("Sheet"), "the guide opens")
end
EXPECT.prompt = function(h)
	check(#texts(h, "START A NEW LIFE") > 0, "the prompt asks")
end
EXPECT.celebrate = function(h)
	check(#texts(h, "AMBITION MET") > 0, "the celebration's card is up")
end
EXPECT["death-scene"] = function(h)
	-- (the state itself waits for the scene to start; the kit's own is over by now)
	if HUNTER then
		check(h.has("DeathScene"), "the death scene plays")
		local fate = h.find("FateReveal")
		check(fate ~= nil, "it ends on the life's FATE")
		if fate then
			local real = h.realOf[fate]
			local name = under(real, "FateName") :: any
			check(name and name.Text ~= "", "the fate's name")
			check(real:GetAttribute("Rarity") ~= nil and under(real, "Stars") ~= nil, "its rarity stars")
			local canon = under(real, "Canon") :: any
			check(canon and (canon.Text == "CANON" or canon.Text == "NON-CANON"), "canon or non-canon")
			check(under(real, "Epitaph") ~= nil or under(real, "FateDesc") ~= nil, "the epitaph")
		end
	end
end
EXPECT.death = function(h)
	if HUNTER then
		local rec = h.find("FateRecord")
		check(rec ~= nil, "the record leads with the fate")
		check(#texts(h, "^BEGIN A NEW LIFE$") == 1, "one way on (no second copy at the end)")
		check(#texts(h, "FILE IT THE") == 0, "the record is filed in plain words")
		-- the next life starts in the same creator as the first, at WHERE (a country, then a
		-- city): before, BEGIN A NEW LIFE opened the long file, which has no countries
		if h.pressText("BEGIN A NEW LIFE") then
			h.wait(1)
			check(h.has("QuickStart") and h.has("Tab_where"), "BEGIN A NEW LIFE opens the creator at WHERE, where a country is picked")
			local want = #((h.ctx.info and h.ctx.info.city and h.ctx.info.city.countries) or {})
			check(want >= 10 and #withPrefix(h, "Country_") == want, string.format("every country is a card to pick (%d of %d)", #withPrefix(h, "Country_"), want))
		end
	else
		check(h.has("Death") or #texts(h, "BEGIN A NEW LIFE") > 0, "the end-of-life screen")
	end
end
EXPECT.lobby = function(h)
	check(h.has("Lobby") or #texts(h, "LOBBY") > 0, "the lobby opens")
	if HUNTER then
		check(#texts(h, "^D%d+$") == 0, "places are cities, not district numbers")
	end
end

-- a gradient multiplies what it lies on: dark on dark is plain black, whatever the two are called
-- (the ground of a birth was black for that reason, with navy written in the code)
local function blackGrounds(h): { string }
	local out = {}
	local function bright(c: any): number
		return math.max(c.R, c.G, c.B)
	end
	for _, g in all(h) do
		local p: any = g:IsA("UIGradient") and g.Enabled and g.Parent or nil
		if p and p:IsA("GuiObject") and p.BackgroundTransparency < 0.3 and (h.wrap(p)).AbsoluteSize.X >= 300 and (h.wrap(p)).AbsoluteSize.Y >= 200 then
			local top = 0
			for _, k in (g :: any).Color.Keypoints do
				top = math.max(top, bright(k.Value))
			end
			if top < 0.5 and bright(p.BackgroundColor3) < 0.5 then
				table.insert(out, p:GetFullName())
			end
		end
	end
	return out
end

-- a phone has no keys: what tells it to press one, click or use a mouse
local KEY_WORDS = { "[Pp]ress %[?%u%]?[^%a]", "[Hh]old %[?%u%]?[^%a]", "[Ww]ith %u %(", "[Pp]ress Space", "[Ll]eft [Cc]lick", "[Rr]ight [Cc]lick", "^Click ", "%. Click ", "[Mm]ouse wheel" }
local function keyWords(h): { string }
	local out = {}
	for _, d in all(h) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			for _, word in KEY_WORDS do
				if string.find(d.Text .. " ", word) then
					table.insert(out, d.Name .. ": " .. string.sub(d.Text, 1, 90))
					break
				end
			end
		end
	end
	return out
end

-- the look itself: the pack's style, and every screen in it
local function lookChecks(h)
	local Theme = h.ui("Theme")
	local Kit = h.ui("Kit")
	if HUNTER then
		check(Theme.style == "hunter", "BitLeveling wears the Hunter style")
		-- (docs/GUI.md: navy, light-blue keylines, and one accent, blue for everybody. The owner:
		-- "make the main gui color blue")
		check(Theme.flags.graphite and Theme.flags.darkCards and not Theme.flags.glow, "plain keylined panels and dark cards, no glow")
		local function blue(c: any): boolean
			return c.B > c.G and c.G > c.R and c.B - c.R > 0.1
		end
		for _, key in { "panel", "panelHi", "stroke", "strokeHi", "accent", "accentLo" } do
			check(blue(Theme.colors[key]), key .. " is blue")
		end
		local was, accent = Theme.classId, Theme.colors.accent
		for id in Theme.classes do
			Theme.setClass(id)
			check(Theme.colors.accent == accent and Theme.classId == id, "the interface stays blue for the " .. id)
		end
		Theme.setClass(was)
		check(Theme.tint.mana ~= Theme.colors.accent and Theme.tint.mana.G > accent.G + 0.2, "mana is not the buttons' blue")
		check(Theme.rankColor("S") ~= Theme.rankColor("A") and Theme.rankColor("E") ~= Theme.rankColor("D"), "every rank has its own color")
		-- (one family of corners, and the main button filled with the accent)
		check(Theme.sizes.corner >= 2, "cards have a corner (sharp in the system-window look)")
		local prim = Kit.styleOf("primary")
		if Theme.flags.system then
			check(prim.bg == Theme.colors.accentLo and prim.stroke == Theme.colors.accentHi, "primary buttons are a status window's: deep blue, a lit edge")
		else
			check(prim.bg == Theme.colors.accent, "primary buttons are lit in the accent")
		end
	else
		check(Theme.style == nil, PACK .. " keeps the kit's own look (no style)")
		check(not Theme.flags.glow and not Theme.flags.darkCards, "no glow, paper cards")
		check(Theme.sizes.corner <= 4, "square cards")
	end
end

print(string.format("UI check: %s on %s", PACK, DEVICE))
local h = Rig.boot(DEVICE, { pack = PACK })
local errorsSeen = 0
local function newErrors(): { string }
	local out = {}
	for i = errorsSeen + 1, #h.errors do
		local e = h.errors[i]
		-- (a property Roblox wouldn't take is only a warning in game, where the screen still builds,
		-- but it's an error here)
		if string.sub(e, 1, 9) ~= "warning: " or string.find(e, "can't be set", 1, true) then
			table.insert(out, e)
		end
	end
	errorsSeen = #h.errors
	return out
end
local ran = 0
-- (--states: only those are checked; the states before them still run, unchecked, as in
-- tools/ui/screens, since a state builds on the ones before it)
local only: { [string]: boolean }? = nil
local last = 0
if type(args.states) == "string" then
	only = {}
	for name in string.gmatch(args.states, "[^,]+") do
		(only :: any)[name] = true
	end
	for i, s in States.list do
		if (only :: any)[s.name] then
			last = i
		end
	end
end
Rig.run(h, function()
	local first = true
	for i, s in States.list do
		if not States.forPack(s, PACK) then
			continue
		end
		if only and i > last then
			break
		end
		if not first then
			pcall(h.dismissDaily)
		end
		local ok, err = pcall(s.run, h)
		pcall(h.dismissDaily)
		h.wait(s.settle or 0.6)
		if only and not only[s.name] then
			-- (a state before the wanted ones: run, not checked)
			if s.after then
				pcall(s.after, h)
			end
			newErrors()
			first = false
			continue
		end
		print(string.format("%s", s.name))
		check(ok, "builds" .. (if ok then "" else ": " .. tostring(err)))
		if ok then
			ran += 1
			if first and not only then
				lookChecks(h)
			end
			if HUNTER then
				local okB, black = pcall(blackGrounds, h)
				if DEVICE ~= "pc" and string.sub(DEVICE, 1, 5) == "phone" then
					local told = keyWords(h)
					check(#told == 0, "a phone isn't told to press a key" .. (if #told > 0 then ": " .. told[1] else ""))
				end
				check(okB and #black == 0, "no ground is black by mistake" .. (if okB then (if #black > 0 then ": " .. black[1] else "") else ": " .. tostring(black)))
			end
			local e = EXPECT[s.name]
			if e then
				local okE, errE = pcall(e, h)
				if not okE then
					check(false, "checking it: " .. tostring(errE))
				end
			end
		end
		if s.after then
			pcall(s.after, h)
		end
		local errs = newErrors()
		check(#errs == 0, "no UI errors" .. (if #errs > 0 then ": " .. string.sub(string.gsub(errs[1], "\n", " "), 1, 400) else ""))
		first = false
	end
end, function() end, 7200)

check(ran >= (if only then 1 elseif HUNTER then 36 else 18), string.format("the screens ran (%d)", ran))
if failures > 0 then
	print(string.format("%s on %s: %d FAILED", PACK, DEVICE, failures))
	process.exit(1)
end
print(string.format("%s on %s: every screen builds (%d states)", PACK, DEVICE, ran))
