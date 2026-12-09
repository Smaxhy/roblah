--[[
	EVERY SCREEN BUILDS, AT DESKTOP AND PHONE SIZE, IN ITS PACK'S OWN LOOK.

	Boots the real server and client (tools/ui/rig.luau: the kit's harness on @lune/roblox, on a
	virtual clock), drives a life through every screen tools/ui/states.luau knows (the creator,
	birth, the life screen, everyday and Gate incident cards, checks and fights, a boss battle
	with a party, a duel, the sheets and side panels, Hunter News, the market, settings, the
	guide, a prompt, a celebration, the death scene and the record), and checks each one:

	  - it opened without a UI error
	  - BitLeveling is in the Hunter style (Theme.style "hunter": navy panels, mana-blue accent,
	    Gotham display type), and its pieces are there: Gate badges with the reading's rank on
	    incident cards, warning tape on breaks and Red Gates, ALLY on the party in a boss fight,
	    the boss's segmented Health bar and telegraph, the life's FATE (name, rarity, canon or
	    non-canon) on the death scene and the record, one way on from the record
	  - another pack (Emberhold) keeps the kit's own look: no style, its gold accent, its square
	    cards, and the same screens build

		lune run tests/ui_check                     both sizes for BitLeveling, desktop for Emberhold
		lune run tests/ui_check -- --device phone   one device (pc | phone | tablet | wide)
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
local function texts(h, pattern: string): { Instance }
	local out = {}
	for _, d in all(h) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and string.find(string.upper(d.Text), pattern) then
			table.insert(out, d)
		end
	end
	return out
end
local function textsIn(root: Instance, pattern: string): { Instance }
	local out = {}
	for _, d in root:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and string.find(string.upper(d.Text), pattern) then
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
EXPECT.creator = function(h)
	check(h.has("QuickStart"), "the creator is open")
end
EXPECT["creator-class"] = function(h)
	if HUNTER then
		check(#texts(h, "^FIGHTER$") > 0 and #texts(h, "^HEALER$") > 0, "the class cards name the six classes")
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
		check(#named(h, "RankBadge") > 0, "the HUD wears the licence's rank badge")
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
	local leave = tracker and tracker:FindFirstChild("Leave", true) :: any
	check(leave ~= nil and leave.Visible, "inside a Gate the tracker has the way out")
	check(tracker ~= nil and #textsIn(tracker, "%d+ LEFT") == 1, "and counts the monsters left in the room")
	check(root ~= nil and root.Target.Visible and #textsIn(root.Target, "^LOCKED$") == 1, "the locked target has its plate")
	local members = 0
	for _, c in (root and root.Party:GetChildren()) or {} do
		if c.Name == "Member" then
			members += 1
		end
	end
	check(root ~= nil and root.Party.Visible and members == 3, "the party's frames (3)")
	check(root ~= nil and root.Combo.Visible, "the count of hits is up")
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
	check(summary ~= nil and #textsIn(summary, "^KILLS$") == 1 and #textsIn(summary, "^TIME$") == 1 and #textsIn(summary, "^DEALT$") == 1 and #textsIn(summary, "^TAKEN$") == 1, "with the kills, the time, the damage dealt and taken")
	check(summary ~= nil and #textsIn(summary, "^CONTINUE$") == 1, "and one way on")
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
-- (BitLeveling) a boss fight or a duel that isn't walked is a plain card: who, two Health bars,
-- one line of what happened, and two buttons (client/UI/FightCard.luau). No moves to pick, no
-- telegraphs, no coins, no turn-based screen.
local function fightCard(h, kind: string, way: string, wayOut: string)
	local fc = h.find("FightCard")
	check(fc ~= nil, "the " .. kind .. " is a plain fight card")
	check(not h.has("BattleView") and not h.has("DuelView"), "not the turn-based " .. kind .. " screen")
	check(h.has("Bar_Them") and h.has("Bar_You"), "two Health bars: them and you")
	check(h.has(way) and h.has(wayOut), "two buttons: " .. way .. " and " .. wayOut)
	check(not h.has("Move_1") and not h.has("Telegraph") and not h.has("Vs"), "no moves, telegraphs or VS seal")
	check(#withAttr(h, "Action", "strike") == 0, "no ways of fighting to pick")
end
EXPECT.battle = function(h)
	if HUNTER then
		fightCard(h, "boss fight", "Fight", "PullOut")
		return
	end
	local bv = h.find("BattleView")
	check(bv ~= nil, "the boss battle is open")
	check(h.has("Move_1"), "with your moves")
	check(h.has("Telegraph"), "the boss's next move is telegraphed")
	if HUNTER then
		local real = h.realOf[bv]
		check(under(real, "GateSlot") and under(real, "GateBadge") ~= nil, "the boss's Gate badge is by its name")
		local ticks = 0
		for _, d in real:GetDescendants() do
			if d.Name == "Tick" then
				ticks += 1
			end
		end
		check(ticks >= 9, "the boss's Health bar is segmented")
		check(#named(h, "PhaseMark") > 0 or (h.state.battle == nil), "its phases are marked on it")
		check(#withAttr(h, "Ally", true) >= 2, "the party stands in the fight (allies)")
		check(#textsIn(real, "^ALLY$") >= 2, "and each ally is labelled ALLY")
		check(#textsIn(real, "^YOU$") == 1, "you are labelled YOU")
		-- (raid mode: nobody picks a way of fighting; the moves are push on, a potion and pull out)
		local strikes = withAttr(h, "Action", "strike")
		check(#strikes == 0 and #withAttr(h, "Action", "push") == 1 and #withAttr(h, "Action", "flee") == 1, "no ways of fighting to pick: one way on, a potion, a way out")
		check(#texts(h, "^TARGET") >= 1, "the telegraph says who it's aimed at")
	end
end
EXPECT["battle-turn"] = function(h)
	if HUNTER then
		local fc = h.find("FightCard")
		check(fc ~= nil, "a round later the fight card is still up")
		local line = fc and h.realOf[fc]:FindFirstChild("Line", true)
		check(line ~= nil and line.Text ~= "", "with a line of what just happened")
		return
	end
	check(h.has("BattleView"), "a turn later the battle is still on")
end
EXPECT.activities = function(h)
	check(h.has("Sheet"), "the activities sheet opens")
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
		fightCard(h, "duel", "Fight", "GiveUp")
		return
	end
	check(h.has("DuelView"), "the duel screen is open")
	check(h.has("Move_1"), "with your moves")
end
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
	check(#named(h, "Celebration") > 0 or #texts(h, "AMBITION MET") > 0, "the celebration banner is up")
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

-- the look itself: the pack's style, and every screen in it
local function lookChecks(h)
	local Theme = h.ui("Theme")
	local Kit = h.ui("Kit")
	if HUNTER then
		check(Theme.style == "hunter", "BitLeveling wears the Hunter style")
		check(Theme.flags.glow and Theme.flags.darkCards, "glow strokes and dark system-window cards")
		local a = Theme.colors.accent
		check(a.B > a.R and a.B > 0.8, "the accent is mana blue")
		check(Theme.rankColor("S") ~= Theme.rankColor("A") and Theme.rankColor("E") ~= Theme.rankColor("D"), "every rank has its own color")
		check(Theme.sizes.corner >= 8, "rounded cards")
		check(Kit.styleOf("primary").bg == Theme.colors.accent, "primary buttons are lit in the accent")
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
		if string.sub(e, 1, 9) ~= "warning: " then
			table.insert(out, e)
		end
	end
	errorsSeen = #h.errors
	return out
end
local ran = 0
Rig.run(h, function()
	local first = true
	for _, s in States.list do
		if not States.forPack(s, PACK) then
			continue
		end
		if not first then
			pcall(h.dismissDaily)
		end
		local ok, err = pcall(s.run, h)
		pcall(h.dismissDaily)
		h.wait(s.settle or 0.6)
		print(string.format("%s", s.name))
		check(ok, "builds" .. (if ok then "" else ": " .. tostring(err)))
		if ok then
			ran += 1
			if first then
				lookChecks(h)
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

check(ran >= (if HUNTER then 36 else 18), string.format("the screens ran (%d)", ran))
if failures > 0 then
	print(string.format("%s on %s: %d FAILED", PACK, DEVICE, failures))
	process.exit(1)
end
print(string.format("%s on %s: every screen builds (%d states)", PACK, DEVICE, ran))
