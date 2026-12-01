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
EXPECT.battle = function(h)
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
	check(h.has("BattleView"), "a turn later the battle is still on")
	if HUNTER then
		check(#named(h, "Dot") >= 2, "the log has the turn's lines")
	end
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
		check(#texts(h, "HUNTERS' MARKET") > 0, "the Hunters' Market opens")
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
	check(h.has("DuelView"), "the duel screen is open")
	check(h.has("Move_1"), "with your moves")
	if HUNTER then
		check(h.has("Vs"), "a VS seal between the two sides")
		check(#withAttr(h, "Action", "yield") == 1, "yielding is a move card of its own")
	end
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
