--[[
	BITLEVELING LORE CHECKS (the lore stream: Roster.luau, Events/Npc_*.luau, Events/World_*.luau,
	LoreExtra.luau, and the roster introductions in Events/Saga_*.luau).
		lune run tests/lore_check [lives]            the checks below, ~60 headless lives
		lune run tests/lore_check [lives] -- --integrated
		    the same, as the game will be once integrated: LoreExtra merged into Spec's codex, and
		    the three engine hooks the stream asks for installed here exactly as written in its
		    notes (the incident flags in HunterWorld.afterChoice, gone_<id> in Party.onDeath, and
		    Party.syncStory keeping a story's close_/cold_ flags and the real bond in step)
	1. THE ROSTER: 120+ NPCs, ids npc_<slug> and names unique, every field the shape Engine/Party
	   reads (ranks, classes, 2-3 personality traits that don't clash, backstory 4-6 lines, all
	   seven kinds of line (300+ characters of them: a voice, not 'Hello.'), a real Looks preset, a home that is a district, recruit 1..5), likes a
	   gift can answer, nobody S-rank, nobody canon (no name from the canon brief)
	2. MEETING: every NPC's met_<id> is set by some card; every card that adds a roster NPC sets
	   their met_ flag; the stream's own meeting cards never meet someone already met (cards from
	   elsewhere, the sagas, are deduplicated by the engine itself: section 6 checks it in play)
	3. STORIES: 40+ NPCs with a story; every story 4..8 beats along its longest path; every story
	   names a rewritten-world card; kept-line twins say "non-canon"; no beat in the rewritten
	   world; every beat needs its NPC met and alive
	4. EVENTS AND LORE: 150+ world/life events of the stream's own (twins not counted twice),
	   with rare one-offs, variants and ties to the life's history counted; LoreExtra's entries
	   well formed, ids unique, categories known; every codex id a lore card asks for exists; no
	   secret canon in anything a player reads; canon names only in the codex and the news
	5. THE FLAG GRAPH: a static walk from every card that can come up by itself, through every
	   schedule, with the flags each reachable card sets: every lore card is reachable, and every
	   flag a lore card waits on is set somewhere (or by the engine)
	6. LIVES: headless lives (half careful, half random; three eras; both worlds): roster NPCs
	   met, stories started and finished, and REPETITION (distinct cards per life, the share of a
	   life's cards it saw more than once, how alike two lives are), printed and bounded; nobody
	   met twice; (integrated) no story beat after its NPC has died
	7. the pack validates with 0 errors and 0 warnings, and the safety scan finds 0 hits
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")

local integrated: boolean = table.find(process.args, "--integrated") ~= nil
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
local Lore = Loader.require(gameNode.Lore)
local Spec = Loader.require(gameNode.Spec)

-- (integrated: the Spec as the integrator will have it, before anything else builds the pack)
if integrated then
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
local Party = Loader.require(root.Engine.Party)
local HW = Engine.HunterWorld
local Rng = Engine.Rng

-- ── the engine hooks. They are in the engine now (Party.syncStory, Party.onDeath's gone_ flag,
-- HW.afterChoice's hw_was_ marks), so every run is the integrated one; the stand-ins below are
-- only installed on a tree that doesn't have them yet ──
local HOOK_FLAGS = { "hw_was_city", "hw_was_break", "hw_was_raid", "hw_was_red", "hw_was_double", "hw_saved" }
local hooksInEngine = type(Party.syncStory) == "function"
if hooksInEngine then
	integrated = true
end
if integrated and not hooksInEngine then
	-- (1) Engine/HunterWorld.luau, HW.afterChoice, after HW.addHistory(life, entry):
	--     a lasting mark of the incidents a life came through, for cards to wait on
	local hwAfter = HW.afterChoice
	HW.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any)
		local slot = life.gw and life.gw.byEvent[event.id]
		hwAfter(sim, life, event, choice, report)
		if slot and slot.inc and choice then
			local kind = string.match(event.id, "^hw_(%a+)_") or "incident"
			life.flags["hw_was_" .. kind] = true
			local won = report and report.clash and report.clash.won
			local role = choice.hw or "watched"
			if won and (role == "helped" or role == "fought" or role == "held") then
				life.flags.hw_saved = true
			end
		end
	end
	-- (2) Engine/Party.luau, Party.onDeath, first lines: a roster NPC who dies is gone for
	--     their story's cards too
	local onDeath = Party.onDeath
	Party.onDeath = function(sim: any, life: any, rel: any, extra: any)
		if type(rel.roster) == "string" then
			life.flags["gone_" .. rel.roster] = true
		end
		return onDeath(sim, life, rel, extra)
	end
	-- (3) Engine/Party.luau, a new Party.syncStory, called at the end of Party.yearly and of
	--     Party.afterChoice: a story choice that brings you closer (close_<id>) or pushes them
	--     away (cold_<id>) moves the real bond once; a bond grown or worn the ordinary way moves
	--     the story's flags (60+ close, 15 or under cold)
	Party.syncStory = function(sim: any, life: any)
		if not Party.enabled(sim) then
			return
		end
		local f = life.flags
		for _, rel in life.relations do
			local id = rel.roster
			if type(id) == "string" and rel.userId == nil then
				if not rel.alive then
					f["gone_" .. id] = true
				else
					local now = if f["close_" .. id] then "close" elseif f["cold_" .. id] then "cold" else nil
					if now ~= rel.storyMark then
						if now == "close" then
							rel.bond = math.min(100, (rel.bond or 0) + 12)
						elseif now == "cold" then
							rel.bond = math.max(0, (rel.bond or 0) - 15)
						end
						rel.storyMark = now
					end
					if (rel.bond or 0) >= 60 then
						f["close_" .. id], f["cold_" .. id] = true, nil
						rel.storyMark = "close"
					elseif (rel.bond or 0) <= 15 then
						f["cold_" .. id], f["close_" .. id] = true, nil
						rel.storyMark = "cold"
					end
				end
			end
		end
	end
	local yearly = Party.yearly
	Party.yearly = function(sim: any, life: any, report: any)
		yearly(sim, life, report)
		Party.syncStory(sim, life)
	end
	local afterChoice = Party.afterChoice
	Party.afterChoice = function(sim: any, life: any, event: any, index: number, report: any)
		afterChoice(sim, life, event, index, report)
		Party.syncStory(sim, life)
	end
end

local pack = Loader.pack(root)
local Kit = Loader.require(gameNode.Events.Npc_Kit)
local Looks = Loader.require(root.Hunter.Looks)

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local function info(msg: string)
	print("  ..    " .. msg)
end
local function list(t: { string }, n: number?): string
	local out = {}
	for i = 1, math.min(#t, n or 12) do
		out[i] = t[i]
	end
	return table.concat(out, ", ") .. (if #t > (n or 12) then string.format(" (+%d more)", #t - (n or 12)) else "")
end
local function pct(x: number): string
	return string.format("%.1f%%", x * 100)
end

print(string.format("== lore_check (%s), %d lives", if integrated then "integrated: LoreExtra in the codex, the engine hooks installed" else "as the branch stands", N))

local byEvent: { [string]: any } = {}
for _, e in pack.events do
	byEvent[e.id] = e
end
-- every result of a card (its result, and each choice's result, win, lose and fled)
local function eachResult(e: any, fn: (any, string, any?) -> ())
	if e.result then
		fn(e.result, e.id, nil)
	end
	for i, c in e.choices or {} do
		for _, k in { "result", "win", "lose", "fled" } do
			if c[k] then
				fn(c[k], e.id .. "#" .. i .. "." .. k, c)
			end
		end
	end
end
local function scheduledFrom(r: any): { string }
	local out = {}
	local s = r.schedule
	if type(s) == "table" then
		if s.event then
			s = { s }
		end
		for _, x in s do
			if type(x) == "table" and type(x.event) == "string" then
				table.insert(out, x.event)
			end
		end
	end
	if type(r.trigger) == "string" then
		table.insert(out, r.trigger)
	end
	return out
end
-- every string a player can read on a card
local function eachText(e: any, fn: (string) -> ())
	local function walk(v: any)
		if type(v) == "string" then
			fn(v)
		elseif type(v) == "table" then
			for _, x in v do
				walk(x)
			end
		end
	end
	walk(e.title)
	walk(e.text)
	for _, c in e.choices or {} do
		walk(c.label)
		walk(c.hint)
		for _, k in { "result", "win", "lose", "fled" } do
			if c[k] then
				walk(c[k].log)
			end
		end
		if c.clash then
			walk(c.clash.foe)
		end
	end
	if e.result then
		walk(e.result.log)
	end
	for _, d in e.dialogue or {} do
		walk(d.line)
	end
end

-- ══ 1. the roster ═════════════════════════════════════════════════════════
print("== 1. the roster")
local TRAITS = { brave = 1, cautious = 1, greedy = 1, loyal = 1, proud = 1, kind = 1, reckless = 1, cold = 1, cheerful = 1, ambitious = 1, honest = 1, scheming = 1 }
local CLASH = { brave = "cautious", cautious = "reckless", kind = "cold", cheerful = "cold", honest = "scheming", loyal = "scheming" }
local RANKS = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
local CLASSES = { fighter = 1, mage = 1, assassin = 1, tanker = 1, ranger = 1, healer = 1 }
local LINE_KINDS = { "greet", "accept", "refuse", "battle", "hurt", "farewell", "gift" }
-- (metBy: the oldest somebody can be when you meet them, for a child's own story: Party.rosterMeet)
local ROSTER_KEYS = { id = 1, first = 1, last = 1, born = 1, metBy = 1, rank = 1, class = 1, guild = 1, role = 1, home = 1, personality = 1, likes = 1, dislikes = 1, backstory = 1, lines = 1, look = 1, recruit = 1, canon = 1, note = 1, gender = 1, title = 1, abroad = 1, want = 1, flaw = 1 }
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
local lineChars, thin = 0, {}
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
	if d.metBy ~= nil and (type(d.metBy) ~= "number" or d.metBy < 8 or d.metBy > 75) then
		no("metBy is an age from 8 to 75")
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
	if d.canon then
		no("the roster is the game's own people: nobody here is canon")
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
	if type(d.backstory) ~= "table" or #d.backstory < 4 or #d.backstory > 6 then
		no("backstory 4-6 lines (a bond reveals them one at a time)")
	end
	local chars = 0
	for _, k in LINE_KINDS do
		local l = d.lines and d.lines[k]
		if type(l) ~= "table" or #l < 1 or #l > 4 then
			no("lines." .. k .. " must be 1-4 lines")
		else
			for _, s in l do
				chars += #s
			end
		end
	end
	lineChars += chars
	-- (a voice of its own: fourteen lines that say something, not "Hello." and "Thanks.")
	if chars < 300 then
		table.insert(thin, string.format("%s (%d)", d.id, chars))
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
info(string.format("lines: %d characters a person on average", math.floor(lineChars / math.max(1, nRoster))))
check(#thin == 0, "every NPC's fourteen lines are their own (300+ characters of them)" .. (if #thin > 0 then ": " .. list(thin, 40) else ""))

-- the lore stream's own cards
local mine: { [string]: boolean } = {}
for id in Kit.made do
	mine[id] = true
end
local kitMeeting: { [string]: boolean } = {}
for _, m in Kit.meetings do
	kitMeeting[m.id] = true
end

-- ══ 2. meeting ════════════════════════════════════════════════════════════
print("== 2. meeting them")
local setBy: { [string]: { string } } = {}
local addsRoster: { [string]: { string } } = {}
local badMeet = {}
local elsewhere = {}
for _, e in pack.events do
	eachResult(e, function(r, where, c)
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
			if kitMeeting[e.id] then
				local w = e.when or {}
				local guarded = table.find(w.notFlags or {}, "met_" .. a.roster) ~= nil
					or (c ~= nil and c.requires ~= nil and table.find(c.requires.notFlags or {}, "met_" .. a.roster) ~= nil)
				if not guarded then
					table.insert(badMeet, where .. " can meet " .. a.roster .. " twice")
				end
			elseif not mine[e.id] then
				table.insert(elsewhere, e.id .. " (" .. a.roster .. ")")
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
check(#badMeet == 0, "every meeting adds the NPC with their met_ flag, and the stream's meeting cards never meet anyone twice" .. (if #badMeet > 0 then ": " .. list(badMeet) else ""))
table.sort(elsewhere)
check(#elsewhere >= 8, string.format("the sagas introduce roster NPCs too (%d: %s)", #elsewhere, list(elsewhere, 10)))
local meetCount: { [string]: number } = {}
for _, m in Kit.meetings do
	meetCount[m.npc] = (meetCount[m.npc] or 0) + 1
end
local nMeetCards = 0
for _ in kitMeeting do
	nMeetCards += 1
end
info(string.format("%d meeting cards (kept-line twins included) for %d NPCs", nMeetCards, nRoster))

-- ══ 3. stories ════════════════════════════════════════════════════════════
print("== 3. their stories")
local stories = Kit.stories
local storyOf: { [string]: any } = {}
local badStory, lengths = {}, {}
local beatTotal = 0
for _, s in stories do
	storyOf[s.slug] = s
	local nKeys = 0
	for _ in s.keys do
		nKeys += 1
	end
	beatTotal += nKeys
	-- the longest path from beat "1" (a story's beats lead to each other with next = ...)
	local memo, onPath = {}, {}
	local cyclic = false
	local function longest(k: string): number
		if memo[k] then
			return memo[k]
		end
		if onPath[k] then
			cyclic = true
			return 0
		end
		onPath[k] = true
		local best = 0
		for _, n in s.edges[k] or {} do
			best = math.max(best, longest(n))
		end
		onPath[k] = nil
		memo[k] = best + 1
		return best + 1
	end
	local len = longest("1")
	table.insert(lengths, len)
	if not s.keys["1"] then
		table.insert(badStory, s.slug .. ": no beat 1")
	end
	if cyclic then
		table.insert(badStory, s.slug .. ": its beats lead round in a circle")
	end
	if len < 4 or len > 8 then
		table.insert(badStory, string.format("%s: %d beats along its longest path (4..8)", s.slug, len))
	end
	if not byEvent["nr_" .. s.slug] then
		table.insert(badStory, s.slug .. ": no card for the rewritten world (nr_" .. s.slug .. ")")
	end
	-- every key reachable from beat 1 by next, or coming by itself in its canon year
	local reach = { ["1"] = true }
	local frontier = { "1" }
	while #frontier > 0 do
		local k = table.remove(frontier)
		for _, n in s.edges[k] or {} do
			if not reach[n] then
				reach[n] = true
				table.insert(frontier, n)
			end
		end
	end
	for k in s.keys do
		if not reach[k] and not s.always[k] then
			table.insert(badStory, s.slug .. ": beat " .. k .. " can't be reached from beat 1")
		end
	end
	-- every card of the story (both world lines, and its opener) needs the NPC met and alive, and never the rewritten world
	local cards = {}
	for _, id in s.keys do
		table.insert(cards, id)
		table.insert(cards, id .. "_k")
	end
	for _, id in s.openers or {} do
		table.insert(cards, id)
	end
	if #(s.openers or {}) == 0 and not s.always["1"] then
		table.insert(badStory, s.slug .. ": no opener (beat 1 only starts when scheduled)")
	end
	for _, cid in cards do
		do
			local e = byEvent[cid]
			if e then
				local w = e.when or {}
				if not table.find(w.flags or {}, "met_" .. s.npc) then
					table.insert(badStory, cid .. ": doesn't wait for met_" .. s.npc)
				end
				if not table.find(w.notFlags or {}, "gone_" .. s.npc) then
					table.insert(badStory, cid .. ": doesn't stop at gone_" .. s.npc)
				end
				if not table.find(w.notFlags or {}, "world_rewritten") then
					table.insert(badStory, cid .. ": could come up in the rewritten world")
				end
			end
		end
	end
end
table.sort(lengths)
check(#stories >= 40, string.format("%d roster NPCs have a story of their own (40+), %d beats in all", #stories, beatTotal))
check(#badStory == 0, "every story is 4..8 beats long along its longest path, every beat reachable, alive-and-met only, with a rewritten-world card" .. (if #badStory > 0 then ": " .. list(badStory, 30) else ""))
info(string.format("longest paths: shortest %d, median %d, longest %d", lengths[1] or 0, lengths[math.max(1, #lengths // 2)] or 0, lengths[#lengths] or 0))
-- kept-line twins say so
local badTwin = {}
for id, e in Kit.made do
	if string.sub(id, -2) == "_k" then
		local says = false
		eachText(e, function(t)
			if string.find(string.lower(t), "non-canon", 1, true) then
				says = true
			end
		end)
		if not says then
			table.insert(badTwin, id)
		end
		local w = e.when or {}
		if not table.find(w.flags or {}, "world_line_kept") or (w.minYear or 0) < Kit.LAST_CANON_YEAR + 1 then
			table.insert(badTwin, id .. " (not on the kept line only)")
		end
	end
end
table.sort(badTwin)
check(#badTwin == 0, "every kept-line card says non-canon and only comes on the kept line" .. (if #badTwin > 0 then ": " .. list(badTwin) else ""))

-- ══ 4. world events and lore ══════════════════════════════════════════════
print("== 4. world and life events, and the codex")
local worldSpecs, worldCards = {}, {}
local nOnce, nRare, nVariant, nHistory, nKept, nRewritten, nBefore = 0, 0, 0, 0, 0, 0, 0
for _, e in pack.events do
	if type(e.source) == "string" and string.sub(e.source, 1, 6) == "World_" and mine[e.id] then
		worldCards[e.id] = true
		if string.sub(e.id, -2) ~= "_k" then
			table.insert(worldSpecs, e.id)
			if e.once then
				nOnce += 1
			end
			if e.rare then
				nRare += 1
			end
			local variant = type(e.text) == "table"
			for _, c in e.choices or {} do
				for _, k in { "result", "win", "lose" } do
					if c[k] and type(c[k].log) == "table" then
						variant = true
					end
				end
			end
			if e.result and type(e.result.log) == "table" then
				variant = true
			end
			if variant then
				nVariant += 1
			end
			local w = e.when or {}
			if w.flags or w.hasRelation or w.hasCondition or w.career or w.anyCareer or w.form then
				nHistory += 1
			end
			if table.find(w.flags or {}, "world_line_kept") then
				nKept += 1
			end
			if table.find(w.flags or {}, "world_rewritten") then
				nRewritten += 1
			end
			if w.maxYear and w.maxYear < 0 then
				nBefore += 1
			end
		end
	end
end
check(#worldSpecs >= 150, string.format("%d world/life events of the stream's own (150+; kept-line twins not counted)", #worldSpecs))
info(string.format("%d once in a life, %d rare one-offs, %d with variants (text across lives, or a log that turns within one), %d tied to the life's history", nOnce, nRare, nVariant, nHistory))
info(string.format("eras: %d before the Gates, %d for the rewritten world, %d for the kept line alone", nBefore, nRewritten, nKept))
check(nOnce >= 100 and nRare >= 8 and nVariant >= 20 and nHistory >= 60, "rare one-offs, variants and ties to the life's history, in quantity")
-- the codex
local categories = {}
for _, c in Spec.pack.codex.categories do
	categories[c.id] = true
end
local loreIds = {}
for _, e in Lore do
	loreIds[e.id] = true
end
local badLore, lxIds = {}, {}
for i, e in LoreExtra do
	local where = tostring(e.id or i)
	if type(e.id) ~= "string" or not string.match(e.id, "^lx_[%l%d_]+$") then
		table.insert(badLore, where .. ": id must be lx_<slug>")
	elseif lxIds[e.id] or loreIds[e.id] then
		table.insert(badLore, where .. ": duplicate id")
	end
	lxIds[e.id] = true
	if not categories[e.category] then
		table.insert(badLore, where .. ": unknown category " .. tostring(e.category))
	end
	if type(e.title) ~= "string" or e.title == "" or type(e.text) ~= "string" or #e.text < 120 then
		table.insert(badLore, where .. ": needs a title and real text")
	elseif not (string.find(e.text, "[CANON", 1, true) or string.find(e.text, "[GAME]", 1, true)) then
		table.insert(badLore, where .. ": doesn't say what it is ([CANON] or [GAME])")
	end
	if type(e.title) == "string" and string.find(string.lower(e.title), "non-canon", 1, true) and not string.find(e.text, "(non-canon)", 1, true) then
		table.insert(badLore, where .. ": a non-canon entry must say (non-canon)")
	end
	for k in e do
		if k ~= "id" and k ~= "category" and k ~= "title" and k ~= "text" and k ~= "secret" then
			table.insert(badLore, where .. ": unknown key " .. tostring(k))
		end
	end
end
check(#LoreExtra >= 40, string.format("LoreExtra has %d codex entries (40+)", #LoreExtra))
check(#badLore == 0, "every LoreExtra entry is well formed, unique, filed under a known category and says what it is" .. (if #badLore > 0 then ": " .. list(badLore) else ""))
-- every codex id a lore card asks for: in the codex now (integrated), or in LoreExtra
local missingCodex = {}
for _, d in Kit.dropped do
	if not lxIds[d.id] and not loreIds[d.id] then
		table.insert(missingCodex, d.id .. " (" .. d.where .. ")")
	end
end
local codexIn = {}
for _, e in pack.codex and pack.codex.entries or {} do
	codexIn[e.id] = true
end
for id in mine do
	local e = byEvent[id]
	local function need(v: any, where: string)
		if type(v) == "string" then
			v = { v }
		end
		for _, c in (if type(v) == "table" then v else {}) do
			if not codexIn[c] then
				table.insert(missingCodex, c .. " (" .. where .. ")")
			end
		end
	end
	if e then
		need(e.codex, id)
		eachResult(e, function(r, where)
			need(r.codex, where)
		end)
	end
end
check(#missingCodex == 0, "every codex id a lore card asks for exists" .. (if #missingCodex > 0 then ": " .. list(missingCodex) else ""))
if integrated then
	check(#Kit.dropped == 0, "integrated: every codex reference lights up (nothing dropped)")
else
	info(string.format("%d codex references wait on LoreExtra's merge (they light up the moment it lands)", #Kit.dropped))
end
-- secret canon never reaches a player in the stream's words; canon people only in the codex and the news
local SECRET = { "%f[%w]Architect", "%f[%w]Monarchs?%f[%W]", "%f[%w]Rulers?%f[%W]", "Ashborn", "Antares", "the System%f[%W]", "%f[%w]vessels?%f[%W]", "Shadow Monarch", "Cup of Reincarnation" }
local CANON_PEOPLE = { "Jinwoo", "Hae%-In", "Gunhee", "Thomas Andre", "Choi Jong%-In", "Baek Yoonho", "Woo Jinchul", "Goto Ryuji", "Christopher Reed", "Liu Zhigang", "Siddharth", "Ma Dongwook", "Yoo Jinho" }
local leaks, named = {}, {}
for id, e in Kit.made do
	eachText(e, function(t)
		for _, pat in SECRET do
			if string.find(t, pat) then
				table.insert(leaks, id .. ": " .. pat)
			end
		end
		for _, pat in CANON_PEOPLE do
			if string.find(t, pat) then
				table.insert(named, id .. ": " .. pat)
			end
		end
	end)
end
for _, e in LoreExtra do
	for _, pat in SECRET do
		if string.find(e.text, pat) then
			table.insert(leaks, e.id .. ": " .. pat)
		end
	end
end
-- (Roster lines and backstories too)
for _, d in Roster do
	local function scan(t: string)
		for _, pat in SECRET do
			if string.find(t, pat) then
				table.insert(leaks, d.id .. ": " .. pat)
			end
		end
		for _, pat in CANON_PEOPLE do
			if string.find(t, pat) then
				table.insert(named, d.id .. ": " .. pat)
			end
		end
	end
	for _, l in d.backstory or {} do
		scan(l)
	end
	for _, ls in d.lines or {} do
		for _, l in ls do
			scan(l)
		end
	end
	scan(d.role or "")
end
check(#leaks == 0, "no secret canon (the System, the Architect, Monarchs, Rulers, vessels) in anything the stream writes for players" .. (if #leaks > 0 then ": " .. list(leaks) else ""))
-- (canon people appear only as public figures: the news's own words, in a story's canon-year beat)
check(#named <= 2, "canon people are named only on the news, at a distance (" .. #named .. (if #named > 0 then ": " .. list(named) else "") .. ")")

-- ══ 5. the flag graph ═════════════════════════════════════════════════════
print("== 5. the flag graph")
-- flags the engine sets itself (and, integrated, the hooks)
local ENGINE_PREFIX = { "met_", "class_", "hw_on_", "pt_on_", "met_cast_" }
-- (gd_member: Guilds.luau sets it while a life is in a guild; leveler: HunterWorld sets it on the
-- Rank Day the orb can't read; owns_home: Market sets it while a life has a home of its own)
local ENGINE_FLAGS = { world_rewritten = true, monarch_war = true, aw_done = true, reawakened = true, gd_member = true, leveler = true, owns_home = true, partnered = true }
if integrated then
	for _, f in HOOK_FLAGS do
		ENGINE_FLAGS[f] = true
	end
	table.insert(ENGINE_PREFIX, "gone_")
	table.insert(ENGINE_PREFIX, "close_")
	table.insert(ENGINE_PREFIX, "cold_")
end
for _, c in (pack.hunterWorld and pack.hunterWorld.canon) or {} do
	if c.effect and c.effect.flag then
		ENGINE_FLAGS[c.effect.flag] = true
	end
end
local function engineFlag(f: string): boolean
	if ENGINE_FLAGS[f] then
		return true
	end
	for _, p in ENGINE_PREFIX do
		if string.sub(f, 1, #p) == p then
			return true
		end
	end
	return false
end
-- a card can come up by itself (a weight, `always`, or the engine queues it: incidents, canon, awakenings, party cards,
-- and the world's story arcs WorldStory.luau deals, ws_)
local function entry(e: any): boolean
	if e.always or (e.weight or 10) > 0 then
		return true
	end
	for _, p in { "hw_", "cn_", "aw_", "pt_", "base_", "ws_" } do
		if string.sub(e.id, 1, #p) == p then
			return true
		end
	end
	return false
end
local scheduledBy: { [string]: { string } } = {}
for _, e in pack.events do
	eachResult(e, function(r)
		for _, id in scheduledFrom(r) do
			scheduledBy[id] = scheduledBy[id] or {}
			table.insert(scheduledBy[id], e.id)
		end
	end)
end
local reached: { [string]: boolean } = {}
local have: { [string]: boolean } = {}
local function flagsOk(e: any): boolean
	for _, f in (e.when and e.when.flags) or {} do
		if not have[f] and not engineFlag(f) then
			return false
		end
	end
	return true
end
local changed = true
local rounds = 0
while changed and rounds < 60 do
	changed = false
	rounds += 1
	for _, e in pack.events do
		if not reached[e.id] and flagsOk(e) then
			local ok = entry(e)
			if not ok then
				local froms: { string } = scheduledBy[e.id] or {}
				for _, from in froms do
					if reached[from] then
						ok = true
						break
					end
				end
			end
			if ok then
				reached[e.id] = true
				changed = true
				eachResult(e, function(r, _where, c)
					-- (a choice's own requires must pass too, for its flags to count)
					local fine = true
					for _, f in (c and c.requires and c.requires.flags) or {} do
						if not have[f] and not engineFlag(f) then
							fine = false
						end
					end
					if fine then
						for _, f in r.setFlags or {} do
							if not have[f] then
								have[f] = true
								changed = true
							end
						end
					end
				end)
			end
		end
	end
end
local unreached, waitsHook, covered = {}, {}, {}
for id in mine do
	-- (a story's scheduled beat 1 on the kept line that nothing schedules, because its NPC can
	-- only be met in the canon years: the story's kept-line opener starts it instead)
	local opener = string.match(id, "^(ns_[%w_]+)_1_k$")
	if not reached[id] and opener and reached[opener .. "_1r_k"] then
		table.insert(covered, id)
	elseif not reached[id] then
		local e = byEvent[id]
		local hookOnly = not integrated
		local missing = {}
		for _, f in (e and e.when and e.when.flags) or {} do
			if not have[f] and not engineFlag(f) then
				table.insert(missing, f)
				if not table.find(HOOK_FLAGS, f) then
					hookOnly = false
				end
			end
		end
		if hookOnly and #missing > 0 then
			table.insert(waitsHook, id)
		else
			table.insert(unreached, id .. (if #missing > 0 then " [" .. table.concat(missing, " ") .. "]" else ""))
		end
	end
end
table.sort(unreached)
local nMine = 0
for _ in mine do
	nMine += 1
end
check(#unreached == 0, string.format("every one of the stream's %d cards is reachable from a card that can come up by itself", nMine) .. (if #unreached > 0 then ": " .. list(unreached, 30) else ""))
if #covered > 0 then
	info(string.format("%d kept-line beat-1 cards nothing schedules, each started by its story's kept-line opener instead", #covered))
end
if #waitsHook > 0 then
	table.sort(waitsHook)
	info(string.format("%d cards wait on the incident-flag hook (each of their people has another way in): %s", #waitsHook, list(waitsHook)))
end
-- every flag a lore card waits on is set somewhere
local orphan = {}
for id in mine do
	local e = byEvent[id]
	local function need(fl: any, where: string)
		for _, f in fl or {} do
			if not setBy[f] and not engineFlag(f) and not (not integrated and table.find(HOOK_FLAGS, f)) and not string.match(f, "^gone_") and not string.match(f, "^close_") and not string.match(f, "^cold_") then
				table.insert(orphan, where .. ": " .. f)
			end
		end
	end
	if e then
		need(e.when and e.when.flags, id)
		for i, c in e.choices or {} do
			need(c.requires and c.requires.flags, id .. "#" .. i)
		end
	end
end
table.sort(orphan)
check(#orphan == 0, "every flag a lore card waits on is set by some card or by the engine" .. (if #orphan > 0 then ": " .. list(orphan) else ""))

-- ══ 6. lives ══════════════════════════════════════════════════════════════
print(string.format("== 6. %d headless lives", N))
local sim = Engine.new(pack)
-- (when each roster NPC died in each life, to catch a story beat after the funeral)
local deaths: { [string]: { [string]: number } } = {}
local relationDied = sim.relationDied
sim.relationDied = function(self: any, life: any, rel: any, ...: any)
	if type(rel.roster) == "string" and rel.alive then
		local k = tostring(life.id)
		deaths[k] = deaths[k] or {}
		deaths[k][rel.roster] = life.age
	end
	return relationDied(self, life, rel, ...)
end
local careful = pack.approaches and pack.approaches.careful and "careful" or nil
local function answer(life: any, safe: boolean)
	local g = 0
	while life.alive and life.pending and g < 30 do
		g += 1
		local ev = sim.eventsById[life.pending]
		local open, peaceful = {}, {}
		for i, c in (ev and ev.choices) or {} do
			if Engine.Conditions.check(c.requires, life, pack, { noChance = true }) then
				table.insert(open, i)
				if not c.clash and not c.battle then
					table.insert(peaceful, i)
				end
			end
		end
		if #open == 0 then
			life.pending = nil
			break
		end
		local pick = if safe and #peaceful > 0 then peaceful[Rng.int(life, 1, #peaceful)] else open[Rng.int(life, 1, #open)]
		local c = ev.choices[pick]
		sim:choose(life, pick, if c.clash and safe then careful else nil)
		local turns = 0
		while life.battle and turns < 60 do
			turns += 1
			local key = tostring(life.id)
			Engine.Battle.act(sim, life, { [key] = life }, key, "flee")
		end
	end
end
-- terminal beats: a beat with nowhere further to go
local terminal: { [string]: string } = {}
local beatSlug: { [string]: string } = {}
local openerOf: { [string]: boolean } = {}
for _, s in stories do
	for _, id in s.openers or {} do
		beatSlug[id] = s.slug
		openerOf[id] = true
	end
	for k, id in s.keys do
		beatSlug[id] = s.slug
		beatSlug[id .. "_k"] = s.slug
		if #(s.edges[k] or {}) == 0 then
			terminal[id] = s.slug
			terminal[id .. "_k"] = s.slug
		end
	end
end
local ERAS = { "before", "first_gen", "under" }
local lives = {}
local sets = {}
local started, finished, metAny, worldSeenAny, cardLives = {}, {}, {}, {}, {}
local afterDeath, dupes = {}, {}
local totalAge, totalMet, totalRepeat, totalCards, totalDistinct, totalBeats, totalWorld = 0, 0, 0, 0, 0, 0, 0
local maxRepeat = 0
local mineSeen, mineDistinct, mineSame = 0, 0, 0
-- the stream's cards whose words change from one showing to the next (a log list)
local turns: { [string]: boolean } = {}
for id in mine do
	local e = byEvent[id]
	if e then
		eachResult(e, function(r)
			if type(r.log) == "table" and #r.log > 1 then
				turns[id] = true
			end
		end)
	end
end
local hookSeen = 0
local t0 = os.clock()
for i = 1, N do
	local safe = i % 2 == 1
	local life = sim:newLife({ seed = 51000 + i * 13, difficulty = if i % 4 == 0 then "crisis" else "normal", birthEra = ERAS[(i % 3) + 1] })
	local guard = 0
	while life.alive and guard < 130 do
		guard += 1
		answer(life, safe)
		if life.alive then
			Loader.ageUp(sim, life)
		end
	end
	-- what this life saw
	local key = tostring(life.id)
	-- (the cards a life reads: not Base's filler, not the incident cards, whose words are dealt
	-- fresh from each Gate's own place, time and monsters, and not the always-on ones)
	local seen = life.timesSeen or {}
	local nSeen, nDistinct = 0, 0
	local set = {}
	for id, n in seen do
		local e = byEvent[id]
		if e and e.source ~= "Base" and not e.always and string.sub(id, 1, 3) ~= "hw_" then
			nSeen += n
			nDistinct += 1
			set[id] = true
			cardLives[id] = (cardLives[id] or 0) + 1
			if mine[id] then
				mineSeen += n
				mineDistinct += 1
				-- (a repeat reads the same unless its log turns with the years)
				if n > 1 and not turns[id] then
					mineSame += n - 1
				end
			end
		end
	end
	table.insert(sets, set)
	local share = if nSeen > 0 then (nSeen - nDistinct) / nSeen else 0
	maxRepeat = math.max(maxRepeat, share)
	totalRepeat += share
	totalCards += nSeen
	totalDistinct += nDistinct
	totalAge += life.age
	local met, rosterCount = 0, {}
	for _, rel in life.relations do
		if type(rel.roster) == "string" and string.sub(rel.roster, 1, 7) ~= "npc_sg_" then
			met += 1
			metAny[rel.roster] = true
			rosterCount[rel.roster] = (rosterCount[rel.roster] or 0) + 1
			if rosterCount[rel.roster] == 2 then
				table.insert(dupes, key .. ": " .. rel.roster)
			end
		end
	end
	totalMet += met
	for id, age in life.history or {} do
		local slug = beatSlug[id]
		if slug then
			totalBeats += 1
			if id == "ns_" .. slug .. "_1" or id == "ns_" .. slug .. "_1_k" or openerOf[id] then
				started[slug] = (started[slug] or 0) + 1
			end
			if terminal[id] then
				finished[slug] = (finished[slug] or 0) + 1
			end
			local died = deaths[key] and deaths[key]["npc_" .. slug]
			if died and age > died then
				table.insert(afterDeath, string.format("%s at %d (died at %d)", id, age, died))
			end
		end
		if worldCards[id] then
			totalWorld += 1
			worldSeenAny[(string.gsub(id, "_k$", ""))] = true
		end
	end
	for _, f in HOOK_FLAGS do
		if life.flags[f] then
			hookSeen += 1
			break
		end
	end
	table.insert(lives, { age = life.age, met = met })
end
local dt = os.clock() - t0
local function count(t: { [string]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
-- how alike two lives are: the share of their cards they have in common (Jaccard), every pair
local simSum, pairs_ = 0, 0
for a = 1, #sets do
	for b = a + 1, #sets do
		local inter, uni = 0, 0
		for id in sets[a] do
			uni += 1
			if sets[b][id] then
				inter += 1
			end
		end
		for id in sets[b] do
			if not sets[a][id] then
				uni += 1
			end
		end
		if uni > 0 then
			simSum += inter / uni
			pairs_ += 1
		end
	end
end
local likeness = if pairs_ > 0 then simSum / pairs_ else 0
local commonest, commonestN = "", 0
for id, n in cardLives do
	if n > commonestN and mine[id] then
		commonest, commonestN = id, n
	end
end
-- (the owner took the ending where the Gates vanish out of the game: "Hold the line" has one
-- answer now, and the Hunter keeps their rank. While no choice leads to that world, its cards
-- can't be seen by anybody, and don't count. Put hwRewrite back on a card and they do again)
local gatesCanGo = false
for _, e in pack.events do
	for _, c in e.choices or {} do
		gatesCanGo = gatesCanGo or c.hwRewrite == true
	end
end
local nWorldSpecs, shutAway = 0, 0
for _, id in worldSpecs do
	if not gatesCanGo and table.find((byEvent[id].when or {}).flags or {}, "world_rewritten") then
		shutAway += 1
	else
		nWorldSpecs += 1
	end
end
if shutAway > 0 then
	info(string.format("%d world/life events wait for the flag world_rewritten (the world without Gates), which no choice sets any more (hwRewrite, taken off cn_rewrite): not counted", shutAway))
end
info(string.format("%d lives in %.1fs, average age at death %.1f", N, dt, totalAge / N))
info(string.format("roster NPCs met: %.1f a life on average; %d of %d met in at least one life", totalMet / N, count(metAny), nRoster))
info(string.format("story beats: %.1f a life; %d of %d stories started, %d finished, in at least one life", totalBeats / N, count(started), #stories, count(finished)))
info(string.format("world/life events: %.1f a life; %d of %d seen in at least one life (%s)", totalWorld / N, count(worldSeenAny), nWorldSpecs, pct(count(worldSeenAny) / math.max(1, nWorldSpecs))))
info(string.format("REPETITION: %.1f cards a life, %.1f of them different; a life's repeats: %s on average, %s at most", totalCards / N, totalDistinct / N, pct(totalRepeat / N), pct(maxRepeat)))
info(string.format("REPETITION: the lore stream's own cards: %d shown, %d different (%s repeats, %s in the same words)", mineSeen, mineDistinct, pct(if mineSeen > 0 then (mineSeen - mineDistinct) / mineSeen else 0), pct(if mineSeen > 0 then mineSame / mineSeen else 0)))
info(string.format("REPETITION: two lives share %s of their cards on average (Jaccard); the lore card most lives see is %s (%d of %d)", pct(likeness), commonest, commonestN, N))
check(totalRepeat / N <= 0.15 and maxRepeat <= 0.35, "a life rarely sees the same card twice (repeats under 15% on average, 35% at most)")
check(mineSeen == 0 or ((mineSeen - mineDistinct) / mineSeen <= 0.08 and mineSame / mineSeen <= 0.01), "the lore stream's own cards rarely come back in a life (under 8%), and almost never in the same words (under 1%)")
check(likeness <= 0.3, "two lives don't read alike (they share under 30% of their cards)")
check(commonestN <= math.ceil(N * 0.6), "no lore card turns up in most lives")
check(totalMet / N >= 1.5 and count(metAny) >= nRoster * 0.5, "lives meet the roster's people (1.5+ a life, half the roster across the lives)")
check(count(started) >= 20 and count(finished) >= 8, "stories are reached in play (20+ started, 8+ finished across the lives)")
check(count(worldSeenAny) >= nWorldSpecs * 0.45, "the world/life events are seen in play (45%+ of them across the lives)")
check(#dupes == 0, "nobody is met twice in one life (the engine's dedupe, whatever card brought them)" .. (if #dupes > 0 then ": " .. list(dupes) else ""))
if integrated then
	check(#afterDeath == 0, "integrated: no story beat after its NPC has died (gone_ hook)" .. (if #afterDeath > 0 then ": " .. list(afterDeath) else ""))
	check(hookSeen > 0, string.format("integrated: the incident flags are set in play (%d of %d lives)", hookSeen, N))
else
	info(string.format("%d story beats came after their NPC had died (the gone_ hook fixes this: run with --integrated)", #afterDeath))
end

-- ══ 7. the validator and the safety scan ══════════════════════════════════
print("== 7. the validator and the safety scan")
local issues = Engine.Validate.run(pack)
check(#issues.errors == 0 and #issues.warnings == 0 and #(pack.mergeIssues or {}) == 0, string.format("the pack validates: %d errors, %d warnings", #issues.errors, #issues.warnings) .. (if #issues.errors > 0 then ": " .. list(issues.errors, 6) elseif #issues.warnings > 0 then ": " .. list(issues.warnings, 6) else ""))
local ok, r = pcall(process.exec, "python3", { "tests/safety_scan.py", "src/shared/Games/BitLeveling" })
if ok and r then
	local hits = string.match(r.stdout, "(%d+) hit%(s%)")
	check(r.ok and hits == "0", "the safety scan finds 0 hits in the game's content" .. (if not r.ok then ": " .. string.sub(r.stdout, 1, 400) else ""))
else
	info("python3 isn't available here: run python3 tests/safety_scan.py src/shared/Games/BitLeveling")
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nThe roster, the meetings, the stories, the world events and the codex all hold.")
