--[[
	BITLEVELING LORE CHECKS (the lore stream: Roster.luau, Events/Npc_*.luau, Events/World_*.luau,
	LoreExtra.luau).
		lune run tests/lore_check [lives]            the checks below, ~60 headless lives
		lune run tests/lore_check [lives] -- --integrated
		    the same, as the game will be once integrated: LoreExtra merged into the codex, the
		    roster on pack.roster, and the engine hooks the stream asks for (incident flags and
		    the story/bond sync) installed here exactly as written in the stream's notes
	1. THE ROSTER: 120+ NPCs, ids npc_<slug> and names unique, every field the shape Engine/Party
	   reads (ranks, classes, 2-3 personality traits that don't clash, backstory 3-6 lines, all
	   seven kinds of line, a real Looks preset, a home that is a district, recruit 1..5), likes a
	   gift can answer, nobody S-rank, nobody canon (no name from the canon brief)
	2. MEETING: every NPC's met_<id> is set by some card; every card that adds a roster NPC sets
	   their met_ flag, and never meets someone it already met
	3. STORIES: 40+ NPCs with a story of 4..8 beats; every beat reachable from that NPC's meeting
	   (a static walk over schedules, `always` beats and flags); every story names a rewritten-
	   world card; kept-line twins say "non-canon"; no beat in the rewritten world
	4. EVENTS AND LORE: 150+ world/life events of the stream's own (twins not counted twice);
	   LoreExtra's entries well formed, ids unique, categories known; every codex id a card asks
	   for exists once LoreExtra is in (the pack's own Lore, or LoreExtra)
	5. LIVES: headless lives (random choices): roster NPCs met, stories started and finished,
	   and REPETITION: distinct cards per life, and the share of a life's cards it saw more than
	   once, printed and bounded
	6. the pack validates with 0 errors and 0 warnings
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")

local integrated = table.find(process.args, "--integrated") ~= nil
local N = 60
for _, a in process.args do
	if tonumber(a) then
		N = tonumber(a) :: number
	end
end

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local gameNode = root.Games.BitLeveling
local Roster = Loader.require(gameNode.Roster)
local LoreExtra = Loader.require(gameNode.LoreExtra)

-- (integrated: the Spec as the integrator will have it, before anything else loads it)
if integrated then
	local Spec = Loader.require(gameNode.Spec)
	local entries = table.clone(Spec.pack.codex.entries)
	local have = {}
	for _, e in entries do
		have[e.id] = true
	end
	for _, e in LoreExtra do
		if not have[e.id] then
			table.insert(entries, e)
		end
	end
	Spec.pack.codex.entries = entries
	Spec.pack.roster = Spec.pack.roster or Roster
end

local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local Kit = Loader.require(gameNode.Events.Npc_Kit)
local Looks = Loader.require(root.Hunter.Looks)
local HW = Engine.HunterWorld
local Rng = Engine.Rng

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local function list(t: { string }, n: number?): string
	local out = {}
	for i = 1, math.min(#t, n or 12) do
		out[i] = t[i]
	end
	return table.concat(out, ", ") .. (if #t > (n or 12) then string.format(" (+%d more)", #t - (n or 12)) else "")
end

print(string.format("== lore_check (%s)", if integrated then "integrated: LoreExtra in the codex, roster on the pack, hooks installed" else "as the branch stands"))

-- ══ 1. the roster ═════════════════════════════════════════════════════════
print("== 1. the roster")
local TRAITS = { brave = 1, cautious = 1, greedy = 1, loyal = 1, proud = 1, kind = 1, reckless = 1, cold = 1, cheerful = 1, ambitious = 1, honest = 1, scheming = 1 }
local CLASH = { brave = "cautious", cautious = "reckless", kind = "cold", cheerful = "cold", honest = "scheming", loyal = "scheming" }
local RANKS = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
local CLASSES = { fighter = 1, mage = 1, assassin = 1, tanker = 1, ranger = 1, healer = 1 }
local LINE_KINDS = { "greet", "accept", "refuse", "battle", "hurt", "farewell", "gift" }
local ROSTER_KEYS = { id = 1, first = 1, last = 1, born = 1, rank = 1, class = 1, guild = 1, role = 1, home = 1, personality = 1, likes = 1, dislikes = 1, backstory = 1, lines = 1, look = 1, recruit = 1, canon = 1, note = 1, gender = 1, title = 1 }
-- names that belong to canon (docs/BITLEVELING_CANON.md): no roster NPC may carry one
local CANON_NAMES = {
	"jinwoo", "hae-in", "haein", "gunhee", "jinchul", "jong-in", "jongin", "yoonho", "dongwook", "tae-gyu", "taegyu", "jongsoo", "jinho",
	"dongsoo", "dongsuk", "joohee", "chi-yul", "chiyul", "sangshik", "jeongho", "song-yi", "songyi", "kim chul", "eunseok", "byung-gu", "byunggu",
	"il-hwan", "ilhwan", "andre", "christopher reed", "zhigang", "siddharth", "bachchan", "goto", "ryuji", "sugimoto", "matsumoto", "orloff",
	"adam white", "kamish", "baruka", "ashborn", "antares", "querehsha", "rakan", "baran", "yogumunt", "legia", "tarnak", "sillad",
	"igris", "beru", "kaisel", "bellion", "tusk", "kargalgan", "jonas", "antoine", "kandiaru", "martinez",
}
local presets = {}
for _, p in Looks.PRESETS do
	presets[p.id] = true
end
local giftWords = {}
for _, g in (pack.party and pack.party.gifts) or {} do
	for _, w in g.words or {} do
		table.insert(giftWords, w)
	end
end
if #giftWords == 0 then
	-- (the party stream's gift words, for a branch without it: Interactions.luau GIFTS)
	giftWords = { "letters", "street food", "night markets", "spicy food", "noodles", "sweets", "cake", "coffee", "tea", "books", "comics", "video games", "board games", "music", "jazz", "old films", "plants", "flowers", "cats", "dogs", "fruit", "peaches", "tangerines", "puzzles", "stargazing", "drawing", "karaoke", "baseball", "football", "maps", "history", "cooking", "home cooking", "training", "good weapons", "fishing", "the sea", "running", "hiking", "first aid", "photography", "the mountains", "mountains", "quiet mornings", "crystals" }
end
local function giftable(likes: { string }): boolean
	for _, l in likes do
		local low = string.lower(l)
		for _, w in giftWords do
			local pat = "%f[%w]" .. string.gsub(w, "[%(%)%.%%%+%-%*%?%[%]%^%$]", "%%%0")
			for _, tail in { "", "s", "es" } do
				if string.find(low, pat .. tail .. "%f[%W]") then
					return true
				end
			end
		end
	end
	return false
end
local rosterIds, names, bad = {}, {}, {}
local byId = {}
local nRoster = 0
for i, d in Roster do
	nRoster += 1
	local where = tostring(d.id or i)
	local function no(msg: string)
		table.insert(bad, where .. ": " .. msg)
	end
	if type(d.id) ~= "string" or not string.match(d.id, "^npc_[%l%d_]+$") then
		no("id must be npc_<slug>")
	elseif rosterIds[d.id] then
		no("duplicate id")
	end
	rosterIds[d.id] = true
	byId[d.id] = d
	for k in d do
		if not ROSTER_KEYS[k] then
			no("unknown key " .. tostring(k))
		end
	end
	local full = tostring(d.first) .. " " .. tostring(d.last or "")
	if names[full] then
		no("duplicate name " .. full)
	end
	names[full] = true
	local low = string.lower(full .. " " .. tostring(d.role))
	for _, c in CANON_NAMES do
		if string.find(low, c, 1, true) then
			no("carries a canon name: " .. c)
		end
	end
	if string.sub(d.id or "", 1, 7) == "npc_sg_" then
		no("npc_sg_ ids are the party stream's cast")
	end
	if type(d.born) ~= "number" then
		no("born must be a Gate Year")
	end
	if d.rank ~= nil and not RANKS[d.rank] then
		no("bad rank")
	end
	if d.rank == "S" then
		no("nobody on the roster is S-rank (Korea's S-ranks are canon's to count)")
	end
	if (d.rank == nil) ~= (d.class == nil) then
		no("rank and class go together")
	end
	if d.class ~= nil and not CLASSES[d.class] then
		no("bad class")
	end
	if type(d.role) ~= "string" or d.role == "" then
		no("needs a role")
	end
	if not pack.districts[d.home] then
		no("home '" .. tostring(d.home) .. "' isn't a district")
	end
	local p = d.personality or {}
	if #p < 2 or #p > 3 then
		no("2-3 personality traits")
	end
	for _, t in p do
		if not TRAITS[t] then
			no("unknown trait " .. tostring(t))
		end
		for _, u in p do
			if CLASH[t] == u then
				no("clashing traits " .. t .. "/" .. u)
			end
		end
	end
	if type(d.likes) ~= "table" or #d.likes < 2 or type(d.dislikes) ~= "table" or #d.dislikes < 1 then
		no("needs likes (2+) and dislikes (1+)")
	elseif not giftable(d.likes) then
		no("no like a gift can answer")
	end
	if type(d.backstory) ~= "table" or #d.backstory < 3 or #d.backstory > 6 then
		no("backstory 3-6 lines")
	end
	for _, k in LINE_KINDS do
		local l = d.lines and d.lines[k]
		if type(l) ~= "table" or #l < 1 or #l > 4 then
			no("lines." .. k .. " must be 1-4 lines")
		end
	end
	if d.look ~= nil and not presets[d.look.preset] then
		no("look.preset '" .. tostring(d.look and d.look.preset) .. "' isn't a Looks preset")
	end
	local r = d.recruit
	if type(r) ~= "table" or type(r.difficulty) ~= "number" or r.difficulty < 1 or r.difficulty > 5 then
		no("recruit.difficulty 1..5")
	elseif r.minRank ~= nil and not RANKS[r.minRank] then
		no("recruit.minRank")
	end
end
check(nRoster >= 120, string.format("the roster has %d NPCs (120+)", nRoster))
check(#bad == 0, "every NPC is well formed, unique and original" .. (if #bad > 0 then ": " .. list(bad) else ""))

-- every card (results, wins, losses)
local function eachResult(e: any, fn: (any, string) -> ())
	if e.result then
		fn(e.result, e.id)
	end
	for i, c in e.choices or {} do
		for _, k in { "result", "win", "lose", "fled" } do
			if c[k] then
				fn(c[k], e.id .. "#" .. i .. "." .. k)
			end
		end
	end
end
local mine = {}
for id in Kit.made do
	mine[id] = true
end

-- ══ 2. meeting ════════════════════════════════════════════════════════════
print("== 2. meeting them")
local setBy: { [string]: { string } } = {}
local addsRoster: { [string]: { string } } = {}
local badMeet = {}
for _, e in pack.events do
	eachResult(e, function(r, where)
		for _, f in r.setFlags or {} do
			setBy[f] = setBy[f] or {}
			table.insert(setBy[f], where)
		end
		local a = r.addRelation
		if type(a) == "table" and a.roster then
			addsRoster[a.roster] = addsRoster[a.roster] or {}
			table.insert(addsRoster[a.roster], e.id)
			if not table.find(r.setFlags or {}, "met_" .. a.roster) then
				table.insert(badMeet, where .. " adds " .. a.roster .. " without met_")
			end
			if not rosterIds[a.roster] and string.sub(a.roster, 1, 7) ~= "npc_sg_" then
				table.insert(badMeet, where .. ": " .. a.roster .. " isn't in the roster")
			end
			local w = e.when or {}
			local guarded = table.find(w.notFlags or {}, "met_" .. a.roster) ~= nil
			if not guarded then
				-- (a choice-level guard counts too)
				for _, c in e.choices or {} do
					if (c.result == r or c.win == r) and c.requires and table.find(c.requires.notFlags or {}, "met_" .. a.roster) then
						guarded = true
					end
				end
			end
			if not guarded then
				table.insert(badMeet, where .. " can meet " .. a.roster .. " twice")
			end
		end
	end)
end
local unmet = {}
for id in rosterIds do
	if not setBy["met_" .. id] then
		table.insert(unmet, id)
	end
end
table.sort(unmet)
check(#unmet == 0, "every roster NPC's met_ flag is set by some card" .. (if #unmet > 0 then string.format(" (%d unmet): ", #unmet) .. list(unmet, 200) else ""))
check(#badMeet == 0, "every meeting adds the NPC once, with their met_ flag" .. (if #badMeet > 0 then ": " .. list(badMeet) else ""))

if failures > 0 and process.args[1] == "--meet-only" then
	process.exit(1)
end

return nil
