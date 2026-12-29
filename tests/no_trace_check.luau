--[[
	BITLEVELING SHOWS NOTHING OF THE GAMES BEFORE IT.

	The kit grew out of other games (the City pack, Undermere, Emberhold). Their words still live
	in the kit's defaults, and another pack may keep them. BitLeveling must not show one: no crew
	or captain, no expeditions or episodes, no Sanity or Willpower, no guidebook, no sins or
	virtues, no Lunacy, no Workshops or Fixers, no old pack names, no presets.

	Boots the real server and client (tools/ui/rig.luau), drives BitLeveling through every
	screen tools/ui/states.luau knows, and reads the text of each one: every visible label,
	button and text box, and the hover tip of everything on screen that has one. Also reads
	the whole guide the server sends, every tab of the mod menu (admins see it too), the
	chat tag the server gives the player, and every news line, toast and alert the server
	pushes while the states run (news goes to the chat, not the screen). Any word on the list
	below fails the check, with the state and the line it was found in.

		lune run tests/no_trace_check                     pc and phone
		lune run tests/no_trace_check -- --device phone   one device
		  ... -- --device pc --states hud,death           only these states (a quick look)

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

-- ── the parent: one child per device ────────────────────────────────────────
if not args.device then
	local failed = {}
	for _, device in { "pc", "phone" } do
		local argv = { "run", "tests/no_trace_check", "--", "--device", device }
		if type(args.states) == "string" then
			table.insert(argv, "--states")
			table.insert(argv, args.states)
		end
		local r = process.exec("lune", argv, { stdio = "inherit" })
		if not r.ok then
			table.insert(failed, device)
		end
	end
	if #failed > 0 then
		print("\nno_trace_check FAILED on " .. table.concat(failed, ", "))
		process.exit(1)
	end
	print("\nno_trace_check: BitLeveling shows nothing of the games before it.")
	return
end

-- ── the words ───────────────────────────────────────────────────────────────
-- whole words, any case
local WORDS = {
	"crew", "crews", "crewmate", "crewmates", "captain", "captains",
	"expedition", "expeditions", "episode", "episodes",
	"sanity", "willpower", "lunacy", "guidebook",
	"sin", "sins", "virtue", "virtues", "ledger",
	"archive", "archives",
	"undermere", "emberhold", "project moon", "lobotomy", "k corp", "l corp",
	"workshop", "workshops", "fixer", "fixers", "backstreets", "the nest", "the wings",
	"distortion", "distortions",
	"preset", "presets", "lost the thread", "daily lantern", "3:13",
	"coin flip", "flip coins", "heads in every clash",
	-- the City pack's people and powers
	"sinner", "sinners", "ego", "e g o", "bloodfiend", "bloodfiends", "limbus", "abnormality", "abnormalities",
	"tremor", "rupture", "sinking", "poise",
	-- the old mod menu's (a Color's name, old blood, the City's rarities)
	"make them a color", "blood years", "one in a district",
}
-- capitalised only: the City pack's proper name (BitLeveling's city is a plain "city")
local CASED = { "the City", "The City" }
-- BitLeveling's own phrases that hold a word on the list
local ALLOW = {
	-- the codex and the record office: the Association Archive, "the Archive" for short
	-- (meta.ledgerName, Lore.luau, Legacy.luau, JourneyQuests.luau)
	"association archive", "the archive", "archive pages", "archive page", "archive key",
	"collection crew", -- a career (Careers.luau)
	"party captain", "crew chief", -- career ranks (Careers.luau)
	"captain ros", -- who sails the Tern, a boat (IslandStory.luau)
	"ledger halls", -- where the Measure's clerks sit (MeasureArc.luau, act two)
	"ferry crew", "railyard crew", "salvage crew", -- guild names (GuildList.luau)
	"strike captains", "strike captain", "assault captain", "raid captain", -- guild officer titles, a Hunter title
	"cleaning crews", -- a goal's line (JourneyQuests.luau)
	"bicycle workshop", -- a family's seat (Houses_Known.luau: a bike repair shop, not a City Workshop)
	"hobgoblin captain", "bone captain", "captain tinplate", -- monsters
	"pulse ledger", -- the owner's lightning tome (Weapons.luau)
	"workshop supplies", -- the owner's test kit in the mod menu's control room (AdminMenu.luau)
	"expedition dyes", -- the owner's outfit colour header in the look editor (UI/R6Creator.luau)
	"crew hard hat", "crew work gloves", "crew steel toe boots", -- a collection crew's work gear (Hunter/WearablesMore.luau)
}
-- and in one state only
local STATE_ALLOW = {
	["surnames-album"] = { "sin" }, -- a Korean family name (Houses.luau: "the same name as Shin")
	-- the owner's Forge has a WORKSHOP (shifts, blueprints) where you sell to the smiths (ForgeUI.luau)
	["forge"] = { "workshop" }, ["forge-enchant"] = { "workshop" }, ["forge-list"] = { "workshop" }, ["forge-rules"] = { "workshop" }, ["forge-craft"] = { "workshop" },
}

local function hits(text: string, where: string): { string }
	local out = {}
	local plain = string.gsub(text, "<[^>]+>", " ") -- (rich text tags)
	local low = " " .. string.lower(plain) .. " "
	low = string.gsub(low, "[^%w%s:']", " ")
	low = string.gsub(low, "%s+", " ")
	for _, a in ALLOW do
		low = string.gsub(low, "%f[%w]" .. a .. "%f[^%w]", " ")
	end
	for _, a in STATE_ALLOW[where] or {} do
		low = string.gsub(low, "%f[%w]" .. a .. "%f[^%w]", " ")
	end
	if string.match(low, "^%s*archive%s*$") then
		low = " " -- (a label that is only the Archive's name)
	end
	for _, w in WORDS do
		local pat = "%f[%w]" .. string.gsub(w, "%s", "%%s") .. "%f[^%w]"
		if string.find(low, pat) then
			table.insert(out, w)
		end
	end
	-- (all-capital text can't tell the City from a city)
	if string.upper(plain) ~= plain then
		for _, w in CASED do
			if string.find(" " .. plain .. " ", "%f[%w]" .. w .. "%f[^%w]") then
				table.insert(out, w)
			end
		end
	end
	return out
end

-- ── a child: BitLeveling on one device ──────────────────────────────────────
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local DEVICE = args.device :: string
States.pack = "BitLeveling"

local found = 0
local seen = {}
local tipsRead, pushesRead = 0, 0 -- (so a reader that quietly reads nothing fails)
local function scan(where: string, text: string?)
	if type(text) ~= "string" or text == "" then
		return
	end
	local list = hits(text, where)
	if #list > 0 then
		local key = table.concat(list, ",") .. "|" .. text
		if not seen[key] then
			seen[key] = true
			found += 1
			print(string.format("  FAIL  %s: \"%s\" in %q", where, table.concat(list, "\", \""), string.sub(string.gsub(text, "\n", " "), 1, 160)))
		end
	end
end

local function scanScreen(h, where: string)
	for _, d in h.realPlayerGui:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and h.visible(d) then
			scan(where, (d :: any).Text)
			if d:IsA("TextBox") then
				scan(where, (d :: any).PlaceholderText)
			end
		end
	end
	-- the hover tips of what's on screen (UI/Tip.luau keeps each attached tip's words)
	local okT, Tip = pcall(h.ui, "Tip")
	if okT and type(Tip) == "table" and type(Tip.attached) == "table" then
		for target, t in Tip.attached do
			local real = h.realOf[target] or target
			local okV, shown = pcall(h.visible, real)
			if okV and shown then
				tipsRead += 1
				scan(where .. " (tip)", Tip.textOf(t.title))
				scan(where .. " (tip)", Tip.textOf(t.body))
			end
		end
	end
	-- the chat tag the server gives the player ("[Rank E Hunter]")
	local okA, tag = pcall(function()
		return h.gui.Parent:GetAttribute("LifeSimTag")
	end)
	if okA then
		scan(where .. " (chat tag)", tag)
	end
end

-- every string in a table (the guide)
local function scanTable(where: string, t: any, depth: number?)
	if (depth or 0) > 6 then
		return
	end
	for k, v in t do
		if type(v) == "string" and k ~= "id" then
			scan(where, v)
		elseif type(v) == "table" then
			scanTable(where, v, (depth or 0) + 1)
		end
	end
end

-- (--states a,b: only those states, for a quick look; the full run needs them all)
local only = nil
if type(args.states) == "string" then
	only = {}
	for name in string.gmatch(args.states, "[^,]+") do
		only[name] = true
	end
end

-- what the server pushes that isn't on the screen: news (shown in the chat), toasts that may be
-- gone by the time a state is read, alerts. Each is read as it arrives.
local PUSHED_TEXT = { "news", "toast", "world", "celebrate", "chronicle", "gateAlert", "invite", "daily", "battleDone", "duelDone" }
local current = "boot"
local function onPush(payload: any)
	if type(payload) ~= "table" then
		return
	end
	pushesRead += 1
	for _, key in PUSHED_TEXT do
		local v = payload[key]
		if type(v) == "string" then
			scan(current .. " (pushed " .. key .. ")", v)
		elseif type(v) == "table" then
			scanTable(current .. " (pushed " .. key .. ")", v)
		end
	end
end

print(string.format("No-trace check: BitLeveling on %s", DEVICE))
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local ran = 0
-- listen to the Push remote the app listens to (the server makes it when it starts, in a state)
local listening = false
local function listen()
	if listening then
		return
	end
	pcall(function()
		local remotes = h.sharedRoot:FindFirstChild("Remotes")
		local push = remotes and remotes:FindFirstChild("Push")
		if push then
			local remote = if h.realOf[push] then push else h.wrap(push) -- (a proxy already, or not)
			remote.OnClientEvent:Connect(onPush)
			listening = true
		end
	end)
end
local startApp = h.startApp
function h.startApp(...)
	startApp(...)
	listen()
end
-- (--states: every state up to the last one asked for runs, as each builds on the one before;
-- only those asked for are read)
local last = 0
for i, s in States.list do
	if States.forPack(s, "BitLeveling") and (not only or only[s.name]) then
		last = i
	end
end
Rig.run(h, function()
	local first = true
	for i, s in States.list do
		if i > last then
			break
		end
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		current = s.name
		if not first then
			pcall(h.dismissDaily)
		end
		local ok = pcall(s.run, h)
		listen()
		pcall(h.dismissDaily)
		h.wait(s.settle or 0.6)
		if ok and (not only or only[s.name]) then
			ran += 1
			scanScreen(h, s.name)
		end
		if s.after then
			pcall(s.after, h)
		end
		first = false
	end
	-- the mod menu, every tab of it (admins are players too)
	if DEVICE == "pc" then
		current = "mod menu"
		pcall(h.closeSheets)
		local okM = pcall(function()
			assert(h.press("QuickMod"), "no MOD button")
			h.wait(0.8)
			for _, tab in { "start", "me", "build", "fight", "gates", "city", "life", "items", "world", "players", "checks" } do
				if h.press("AdminTab_" .. tab) then
					h.wait(0.5)
					scanScreen(h, "mod menu/" .. tab)
				else
					found += 1
					print("  FAIL  no " .. tab .. " tab in the mod menu")
				end
			end
		end)
		if not okM then
			found += 1
			print("  FAIL  the mod menu didn't open")
		end
		pcall(h.closeSheets)
	end
	-- the guide, every tab of it (only one tab is on screen in a state)
	if DEVICE == "pc" then
		local ok, res = pcall(h.call, "guide")
		if ok and type(res) == "table" and res.guide then
			for _, sec in res.guide.sections do
				scanTable("guide/" .. tostring(sec.name), sec)
			end
		else
			found += 1
			print("  FAIL  the guide didn't come back")
		end
	end
end, function() end, 7200)

if not listening then
	print("  FAIL  couldn't listen to the server's pushes")
	found += 1
end
if not only and (tipsRead == 0 or pushesRead == 0) then
	print(string.format("  FAIL  read %d tips and %d pushes: a reader is broken", tipsRead, pushesRead))
	found += 1
end
if ran < 36 and not only then
	print(string.format("  FAIL  only %d states ran", ran))
	found += 1
end
if found > 0 then
	print(string.format("BitLeveling on %s: %d traces in %d states", DEVICE, found, ran))
	process.exit(1)
end
print(string.format("BitLeveling on %s: no traces in %d states (%d tips, %d server pushes)", DEVICE, ran, tipsRead, pushesRead))
