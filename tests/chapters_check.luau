--[[
	THE HUNTER'S CHAPTERS (BitLeveling: Events/Chapter_*.luau, StoryDungeons.luau, the chapter
	bosses in Bosses.luau). (tests/story_check.luau is the kit's own storylines check; this is
	the chapters'.)
		lune run tests/chapters_check [lives per rank, default 16]
	  1. THE GATES: every chapter's raid card has one GO IN choice (`go`) naming its story; every
	     story is named by a chapter; its theme is a DungeonBuilder theme, every kind and its
	     boss's kind a Monsters kind, its scale 1.8..2.6; it has as many rooms as the choice makes
	     stages (its halls, and the boss), halls of 4..12 monsters, the boss room last; the boss
	     exists (Bosses.luau, of the chapter's rank) and BossScenes stands it up the same way
	  2. WHAT'S SAID: every line has a speaker ({ally}, {ally2}, {boss}, {you} or a name), is
	     neither empty nor over 160 characters; room and cleared lines name rooms that exist,
	     phase lines phases the boss has; the moments a Gate needs are all written
	  3. THE CARDS: twelve chapters, each with an opener gated by rank (its tier and one under),
	     age and the chapter before; every follow-up is triggered and only by its own world
	     line; canon twins in Gate Years 3..11, kept-line twins from 13 with world_line_kept and
	     "(non-canon)"; nothing in the rewritten world but its coda; every chapter can end
	  4. THE WORDS: in every card, line, boss, cast entry and codex entry of the campaign: no
	     Willpower, Composure or Sanity; no coins, heads, clashes or named ways of fighting; no
	     blood; nothing the safety scan bans; no canon person, canon guild or secret canon
	  5. LIVES: Hunters of every rank lived out headless (both world lines): the chapters come
	     in order, none is stuck halfway, every rank reaches the last chapter it may play, and
	     those whose rank stops short get the coda; how many reach each chapter is printed, and
	     the same for ordinary lives (born, awakened or not, as the dice say)
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")

local PER = tonumber(process.args[1]) or 16
process.env.LIFESIM_PACK = "BitLeveling"
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(shared.Engine)
local pack = Loader.pack(shared)
local Conditions = Engine.Conditions
local gameNode = shared.Games.BitLeveling
local C = Loader.require(gameNode.Events.Chapter_Kit)
local StoryDungeons = Loader.require(gameNode.StoryDungeons)
local BossScenes = Loader.require(gameNode.BossScenes)
local Lore = Loader.require(gameNode.LoreExtra)

-- the dungeon builder and the monsters live on Roblox types: load them on @lune/roblox
Loader.globals = {
	Instance = roblox.Instance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		end
		return {}
	end },
	debug = Loader.globals.debug,
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Monsters = Loader.require(shared.Hunter.Monsters)

local fails = 0
local function check(ok: any, msg: string, detail: { string }?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
		for i, d in detail or {} do
			if i > 12 then
				print("          ... and " .. (#detail - 12) .. " more")
				break
			end
			print("          " .. d)
		end
	end
end
local function info(msg: string)
	print("  ..    " .. msg)
end

local sim = Engine.new(pack)
local byId = sim.eventsById

-- the campaign's cards
local cards = {}
for _, e in pack.events do
	if type(e.source) == "string" and string.sub(e.source, 1, 8) == "Chapter_" then
		table.insert(cards, e)
	end
end
table.sort(cards, function(a, b)
	return a.id < b.id
end)
local base = 0
for _, e in cards do
	if string.sub(e.id, -2) ~= "_k" then
		base += 1
	end
end
print(string.format("THE HUNTER'S CHAPTERS: %d cards (%d written, the rest their kept-line twins), %d stories", #cards, base, (function()
	local n = 0
	for _ in StoryDungeons do
		n += 1
	end
	return n
end)()))

-- ══ 1. the Gates ══════════════════════════════════════════════════════════════
print("== 1. the Gates")
local themes = {}
for _, t in DB.themes do
	themes[t] = true
end
local bad, named, raidOf = {}, {}, {}
for _, e in cards do
	for i, c in e.choices or {} do
		if c.story ~= nil then
			local where = e.id .. "#" .. i
			named[c.story] = true
			if string.sub(e.id, -2) ~= "_k" then
				raidOf[c.story] = raidOf[c.story] or e.id
			end
			local st = StoryDungeons[c.story]
			if not c.go then
				table.insert(bad, where .. ": a story choice that isn't a GO IN (go = true)")
			end
			if not st then
				table.insert(bad, where .. ": story '" .. tostring(c.story) .. "' isn't in StoryDungeons")
			else
				local halls = if type(c.halls) == "table" then #c.halls elseif c.halls then 1 else 0
				local stages = halls + 1
				if #(st.rooms or {}) ~= stages then
					table.insert(bad, string.format("%s: %d stages, but %s has %d rooms", where, stages, c.story, #(st.rooms or {})))
				end
				local boss = pack.bosses[c.battle]
				local n = tonumber(string.match(c.story, "^hc_(%d+)$"))
				local tier = n and C.tierOf(n)
				if not boss then
					table.insert(bad, where .. ": battle '" .. tostring(c.battle) .. "' isn't a boss")
				elseif tier and boss.enemy ~= "gate_" .. C.LETTER[tier] then
					table.insert(bad, where .. ": its boss isn't of the chapter's rank (" .. tostring(boss.enemy) .. ")")
				end
				for _, h in (if type(c.halls) == "table" then c.halls else { c.halls }) do
					if tier and h ~= "halls_" .. C.LETTER[tier] then
						table.insert(bad, where .. ": halls '" .. tostring(h) .. "' aren't the chapter's rank")
					end
				end
				local scene = BossScenes.bosses[c.battle]
				if not scene then
					table.insert(bad, where .. ": no BossScenes entry for " .. tostring(c.battle))
				elseif scene.kind ~= st.bossKind or math.abs(math.log((scene.scale or 0.01) / (st.bossScale or 1))) > math.log(1.5) or scene.theme ~= st.theme then
					table.insert(bad, where .. ": BossScenes stands " .. tostring(c.battle) .. " up differently from the story")
				end
			end
		end
	end
end
local nLines = 0
for id, st in StoryDungeons do
	if not named[id] then
		table.insert(bad, id .. ": no chapter's GO IN names it")
	end
	if not themes[st.theme] then
		table.insert(bad, id .. ": theme '" .. tostring(st.theme) .. "' isn't a DungeonBuilder theme")
	end
	if not Monsters.DEFS[st.bossKind] then
		table.insert(bad, id .. ": bossKind '" .. tostring(st.bossKind) .. "' isn't a Monsters kind")
	end
	if type(st.bossScale) ~= "number" or st.bossScale < 1.8 or st.bossScale > 2.6 then
		table.insert(bad, id .. ": bossScale must be 1.8..2.6")
	end
	for _, k in { "title", "bossName", "bossTitle" } do
		if type(st[k]) ~= "string" or st[k] == "" then
			table.insert(bad, id .. ": no " .. k)
		end
	end
	for i, r in st.rooms or {} do
		if type(r.name) ~= "string" or r.name == "" then
			table.insert(bad, id .. " room " .. i .. ": no name")
		end
		if i < #st.rooms then
			if type(r.kinds) ~= "table" or #r.kinds == 0 then
				table.insert(bad, id .. " room " .. i .. ": no monsters")
			end
			for _, k in r.kinds or {} do
				if not Monsters.DEFS[k] then
					table.insert(bad, id .. " room " .. i .. ": kind '" .. tostring(k) .. "' isn't a Monsters kind")
				end
			end
			if type(r.count) ~= "number" or r.count < 4 or r.count > 12 then
				table.insert(bad, id .. " room " .. i .. ": count must be 4..12")
			end
		elseif r.kinds ~= nil or r.count ~= nil then
			table.insert(bad, id .. ": the last room is the boss's (a name only)")
		end
	end
end
check(#bad == 0, "every chapter's GO IN names its own Gate, and every Gate is whole: place, rooms, monsters, boss", bad)

-- ══ 2. what's said ═══════════════════════════════════════════════════════════
print("== 2. what's said in there")
local badSay = {}
local speakers = {}
local function lines(where: string, list: any)
	if list == nil then
		return
	end
	if type(list) ~= "table" or #list == 0 then
		table.insert(badSay, where .. ": not a list of lines")
		return
	end
	for i, l in list do
		local w = where .. "[" .. i .. "]"
		nLines += 1
		if type(l) ~= "table" or type(l.who) ~= "string" or l.who == "" or type(l.line) ~= "string" then
			table.insert(badSay, w .. ": needs who and line")
		else
			local len = #l.line
			if len == 0 or string.match(l.line, "^%s*$") then
				table.insert(badSay, w .. ": an empty line")
			elseif len > 160 then
				table.insert(badSay, string.format("%s: %d characters (160 at most)", w, len))
			end
			if string.sub(l.who, 1, 1) == "{" and l.who ~= "{ally}" and l.who ~= "{ally2}" and l.who ~= "{boss}" and l.who ~= "{you}" then
				table.insert(badSay, w .. ": who '" .. l.who .. "' isn't a speaker the dungeon knows")
			end
			if l.tone ~= nil and l.tone ~= "party" and l.tone ~= "boss" then
				table.insert(badSay, w .. ": tone must be party, boss or nothing")
			end
			for token in string.gmatch(l.line, "{(%w+)}") do
				if token ~= "ally" and token ~= "ally2" and token ~= "boss" and token ~= "you" then
					table.insert(badSay, w .. ": unknown token {" .. token .. "}")
				end
			end
			speakers[l.who] = (speakers[l.who] or 0) + 1
		end
		for k in l do
			if k ~= "who" and k ~= "line" and k ~= "tone" then
				table.insert(badSay, w .. ": unknown key " .. tostring(k))
			end
		end
	end
end
for id, st in StoryDungeons do
	local b = st.beats
	if type(b) ~= "table" then
		table.insert(badSay, id .. ": no beats")
		continue
	end
	for _, k in { "enter", "boss", "won", "lost", "fled" } do
		if b[k] == nil then
			table.insert(badSay, id .. ": nothing said at '" .. k .. "'")
		end
		lines(id .. "." .. k, b[k])
	end
	local nRooms = #(st.rooms or {})
	for _, k in { "room", "cleared" } do
		for i, list in b[k] or {} do
			if type(i) ~= "number" or i < 1 or i > nRooms then
				table.insert(badSay, id .. "." .. k .. ": room " .. tostring(i) .. " doesn't exist")
			end
			lines(id .. "." .. k .. "[" .. tostring(i) .. "]", list)
		end
	end
	if b.room == nil or b.room[1] == nil then
		table.insert(badSay, id .. ": its first room wakes in silence")
	end
	if b.cleared == nil or b.cleared[1] == nil then
		table.insert(badSay, id .. ": nothing said when its first room is cleared")
	end
	-- the boss's phases (the walked dungeon: 1 + its phases, at least 2)
	local raid = raidOf[id] and byId[raidOf[id]]
	local bossId = nil
	for _, c in (raid and raid.choices) or {} do
		if c.story == id then
			bossId = c.battle
		end
	end
	local def = bossId and pack.bosses[bossId]
	local phases = math.max(2, 1 + #((def and def.phases) or {}))
	for p, list in b.phase or {} do
		if type(p) ~= "number" or p < 2 or p > phases then
			table.insert(badSay, id .. ".phase: the boss has no phase " .. tostring(p))
		end
		lines(id .. ".phase[" .. tostring(p) .. "]", list)
	end
	for p = 2, phases do
		if not (b.phase and b.phase[p]) then
			table.insert(badSay, id .. ": nothing said when the boss's phase " .. p .. " begins")
		end
	end
end
check(#badSay == 0, string.format("%d lines: every one with a speaker the dungeon knows, short, never empty, at moments that exist", nLines), badSay)
local who = {}
for w, n in speakers do
	table.insert(who, w .. " " .. n)
end
table.sort(who)
info("who speaks: " .. table.concat(who, ", "))

-- ══ 3. the cards ═════════════════════════════════════════════════════════════
print("== 3. the cards")
local badCard = {}
local nChapters = 0
for n = 1, C.CHAPTERS do
	local ch = C.chapters[n]
	if not ch then
		table.insert(badCard, "chapter " .. n .. " is missing")
		continue
	end
	nChapters += 1
	local tier = C.tierOf(n)
	local open, openK = byId[C.id(n, "open")], byId[C.id(n, "open") .. "_k"]
	if not open or not openK then
		table.insert(badCard, "chapter " .. n .. ": its opener isn't on both world lines")
	end
	for _, o in { open, openK } do
		local w = o and o.when or {}
		local forms = {}
		for _, f in w.form or {} do
			forms[f] = true
		end
		for r = 1, 6 do
			local may = r >= tier - 1
			if (forms[C.FORMS[r]] == true) ~= may then
				table.insert(badCard, (o and o.id or "?") .. ": a " .. C.RANK[r] .. "-rank " .. (if may then "can't" else "can") .. " start it")
			end
		end
		local after = if n == 1 then "licensed" else "hc_done_" .. (n - 1)
		if not table.find(w.flags or {}, after) then
			table.insert(badCard, (o and o.id or "?") .. ": doesn't wait for " .. after)
		end
		if not (w.minAge and w.minAge >= 16) then
			table.insert(badCard, (o and o.id or "?") .. ": no age")
		end
		if not (o and o.always and (o.weight or 0) > 0) then
			table.insert(badCard, (o and o.id or "?") .. ": an opener comes by itself")
		end
	end
	-- the raid, and a way to end
	local raid = byId[C.id(n, "raid")]
	local goIns = 0
	for _, c in (raid and raid.choices) or {} do
		if c.go then
			goIns += 1
		end
	end
	if goIns < 1 then
		table.insert(badCard, "chapter " .. n .. ": no GO IN on its raid card")
	end
	local ends = false
	for _, key in ch.keys do
		local e = byId[C.id(n, key)]
		for _, c in (e and e.choices) or {} do
			for _, k in { "result", "win", "lose", "fled" } do
				if c[k] and table.find(c[k].setFlags or {}, "hc_done_" .. n) then
					ends = true
				end
			end
		end
		if e and e.result and table.find(e.result.setFlags or {}, "hc_done_" .. n) then
			ends = true
		end
	end
	if not ends then
		table.insert(badCard, "chapter " .. n .. " never ends (nothing sets hc_done_" .. n .. ")")
	end
end
-- every card: its world line, its triggers, its follow-ups
local triggered = {}
for _, e in cards do
	local w = e.when or {}
	local kept = string.sub(e.id, -2) == "_k"
	local rewritten = table.find(w.flags or {}, "world_rewritten") ~= nil
	if rewritten then
		if string.sub(e.id, 1, 8) ~= "hc_coda_" then
			table.insert(badCard, e.id .. ": in the rewritten world, and not a coda")
		end
	else
		if not table.find(w.notFlags or {}, "world_rewritten") then
			table.insert(badCard, e.id .. ": could come in the rewritten world")
		end
		if kept then
			local says = false
			local t = if type(e.text) == "table" then table.concat(e.text, " ") else e.text
			if string.find(t, "(non-canon)", 1, true) then
				says = true
			end
			if not says or not table.find(w.flags or {}, "world_line_kept") or (w.minYear or 0) < 13 then
				table.insert(badCard, e.id .. ": a kept-line card says non-canon and comes from Gate Year 13 on the kept line only")
			end
		else
			if not w.maxYear or w.maxYear > 11 or (w.minYear or 0) < 3 then
				table.insert(badCard, e.id .. ": a canon-line chapter card comes in Gate Years 3..11")
			end
		end
	end
	local function each(r: any)
		if type(r) == "table" and r.trigger then
			triggered[r.trigger] = true
			if not byId[r.trigger] then
				table.insert(badCard, e.id .. ": triggers " .. r.trigger .. ", which doesn't exist")
			elseif (string.sub(r.trigger, -2) == "_k") ~= kept then
				table.insert(badCard, e.id .. ": triggers " .. r.trigger .. ", on the other world line")
			end
		end
	end
	each(e.result)
	for _, c in e.choices or {} do
		each(c.result)
		each(c.win)
		each(c.lose)
		each(c.fled)
		if #(e.choices or {}) > 4 then
			table.insert(badCard, e.id .. ": more than four choices")
		end
	end
	-- a card with choices always has one open to anyone
	local free = e.choices == nil
	for _, c in e.choices or {} do
		if c.requires == nil then
			free = true
		end
	end
	if not free then
		table.insert(badCard, e.id .. ": every choice has a condition (a life could be stuck)")
	end
end
for _, e in cards do
	if (e.weight or 0) <= 0 and not triggered[e.id] then
		table.insert(badCard, e.id .. ": a follow-up that nothing triggers")
	end
	if triggered[e.id] and (e.weight or 0) > 0 then
		table.insert(badCard, e.id .. ": a follow-up that can also come by itself")
	end
end
check(nChapters >= 12 and #badCard == 0, string.format("%d chapters: each opens by rank, age and the chapter before, goes in, and ends; both world lines kept apart", nChapters), badCard)
local codas = 0
for _ in C.codas do
	codas += 1
end
info(string.format("%d side cards, %d codas", #C.sides, codas))

-- ══ 4. the words ═════════════════════════════════════════════════════════════
print("== 4. the words")
local texts: { { string } } = {}
local function add(where: string, t: any)
	if type(t) == "string" then
		table.insert(texts, { where, t })
	elseif type(t) == "table" then
		for i, s in t do
			if type(s) == "string" then
				table.insert(texts, { where .. "[" .. tostring(i) .. "]", s })
			end
		end
	end
end
local function result(where: string, r: any)
	if type(r) ~= "table" then
		return
	end
	add(where .. ".log", r.log)
	for i, d in r.dialogue or {} do
		add(where .. ".dialogue" .. i, d.line)
	end
end
for _, e in cards do
	add(e.id .. ".title", e.title)
	add(e.id .. ".text", e.text)
	for i, d in e.dialogue or {} do
		add(e.id .. ".dialogue" .. i, d.line)
		add(e.id .. ".dialogue" .. i, d.who)
	end
	result(e.id, e.result)
	for i, c in e.choices or {} do
		local w = e.id .. "#" .. i
		add(w .. ".label", c.label)
		add(w .. ".hint", c.hint)
		add(w .. ".stage", c.stageName)
		if type(c.clash) == "table" then
			add(w .. ".foe", c.clash.foe)
		end
		for _, k in { "result", "win", "lose", "fled" } do
			result(w .. "." .. k, c[k])
			if type(c[k]) == "table" then
				add(w .. "." .. k .. ".cause", c[k].cause)
			end
		end
	end
end
for id, st in StoryDungeons do
	add(id .. ".title", st.title)
	add(id .. ".bossName", st.bossName)
	add(id .. ".bossTitle", st.bossTitle)
	for i, r in st.rooms or {} do
		add(id .. ".room" .. i, r.name)
	end
	local function each(where: string, list: any)
		for i, l in list or {} do
			if type(l) == "table" then
				add(where .. "[" .. i .. "]", l.line)
				add(where .. "[" .. i .. "].who", l.who)
			end
		end
	end
	for k, v in st.beats or {} do
		if k == "room" or k == "cleared" or k == "phase" then
			for i, list in v do
				each(id .. "." .. k .. tostring(i), list)
			end
		else
			each(id .. "." .. k, v)
		end
	end
end
for id, b in pack.bosses do
	if string.sub(id, 1, 3) == "hc_" then
		add("boss " .. id, b.name)
		add("boss " .. id, b.title)
		add("boss " .. id, b.cause)
		for _, m in b.moves or {} do
			add("boss " .. id .. " move", m.name)
			add("boss " .. id .. " move", m.text)
		end
		for _, p in b.phases or {} do
			add("boss " .. id .. " phase", p.line)
			for _, m in p.moves or {} do
				add("boss " .. id .. " move", m.name)
				add("boss " .. id .. " move", m.text)
			end
		end
		for _, list in b.barks or {} do
			add("boss " .. id .. " bark", list)
		end
	end
end
for _, d in (pack.party and pack.party.cast) or {} do
	if type(d.id) == "string" and string.sub(d.id, 1, 10) == "npc_sg_hc_" then
		add(d.id, d.role)
		add(d.id, d.backstory)
		for _, list in d.lines or {} do
			add(d.id, list)
		end
		add(d.id, d.likes)
	end
end
for _, e in Lore do
	if string.sub(e.id, 1, 6) == "lx_hc_" then
		add(e.id, e.title)
		add(e.id, e.text)
	end
end
-- the rules, as Lua patterns on the lower-cased text (%f frontiers stand for word edges)
local function words(list: { string }): { string }
	local out = {}
	for _, w in list do
		table.insert(out, "%f[%w]" .. w .. "%f[%W]")
	end
	return out
end
local RULES = {
	{ "the Mana words (tests/mana_check)", words({ "willpower", "composure", "sanity" }) },
	{ "the game's vocabulary", words({ "coins?", "heads", "clash", "clashes", "clashing", "outmaneuver", "rally", "read the fight" }) },
	{ "no blood or gore", words({ "blood", "bloody", "bleeding", "gore", "gory", "guts", "corpses?", "severed", "entrails" }) },
	{ "the safety scan's words", words({
		"alcohol", "beers?", "wines?", "whiske?y", "vodka", "soju", "drunk", "booze", "pubs?", "tavern", "rum", "gin", "bar",
		"cigarettes?", "tobacco", "smoking", "vape", "drugs?", "cocaine", "heroin", "meth", "overdose",
		"gambl%a*", "casinos?", "bets?", "betting", "wager", "poker", "lottery", "dice",
		"kiss%a*", "dating", "girlfriend", "boyfriend", "romance", "romantic", "lovers?", "flirt%a*", "husband", "wife", "wives", "sweetheart", "bride",
		"suicide", "self%-harm", "damn%a*", "crap", "bastard", "hell",
	}) },
	{ "no canon people or guilds", { "jinwoo", "%f[%w]sung%f[%W]", "hae%-in", "gunhee", "thomas andre", "choi jong", "baek yoon", "woo jinchul", "goto ryuji", "christopher reed", "liu zhigang", "siddharth", "ma dongwook", "yoo jinho", "hwang dong", "ahjin", "white tiger", "fame guild", "hunters guild", "scavenger", "draw sword", "cartenon" } },
	{ "no secret canon", words({ "system", "architect", "monarchs?", "rulers?", "vessels?", "shadows?", "ashborn", "antares", "cup of reincarnation" }) },
	{ "no canon monster names", words({ "tusk", "kasaka", "igris", "beru", "kargalgan", "baruka", "cerberus", "vulcan", "kamish", "kaisel", "greed", "bellion", "esil", "metus", "ant king", "ant queen" }) },
}
local hits = {}
for _, rule in RULES do
	local found = {}
	for _, t in texts do
		local low = string.lower(t[2])
		for _, pat in rule[2] do
			if string.find(low, pat) then
				table.insert(found, t[1] .. ": '" .. pat .. "' in \"" .. string.sub(t[2], 1, 90) .. "\"")
				break
			end
		end
	end
	check(#found == 0, rule[1] .. string.format(" (%d texts read)", #texts), found)
	for _, f in found do
		table.insert(hits, f)
	end
end
-- (a named way of fighting, as the fight screen once called them: capitalised, on its own)
local strikes = {}
for _, t in texts do
	if string.find(t[2], "%f[%w]Strike%f[%W]") then
		table.insert(strikes, t[1])
	end
end
check(#strikes == 0, "no 'Strike' as a way of fighting", strikes)

-- ══ 5. lives ═════════════════════════════════════════════════════════════════
print(string.format("== 5. lives (%d Hunters a rank, then %d ordinary lives)", PER, PER * 2))
local Rng = Engine.Rng
local vital = sim.vital
local chapterOf: { [string]: number } = {}
for _, e in cards do
	local n = tonumber(string.match(e.id, "^hc_(%d+)_"))
	if n then
		chapterOf[e.id] = n
	end
end
local function isRaid(e: any): boolean
	for _, c in e.choices or {} do
		if c.go and c.story then
			return true
		end
	end
	return false
end
-- a fight played the careful way (as raidmode_check's careful Hunter): push on, drink a potion
-- when badly hurt, and pull out when there are none left and it's bad
local function fight(life: any)
	local guard = 0
	while life.alive and life.battle and guard < 120 do
		guard += 1
		local v = sim:battleView(life)
		local f = nil
		for _, x in (v and v.fighters) or {} do
			if x.me then
				f = x
			end
		end
		local action = "push"
		if f and v.checkpoint and v.checkpoint.reason == "hurt" then
			if (f.recovers or 0) > 0 then
				action = "recover"
			elseif f.hp < f.maxHp * 0.25 then
				action = "flee"
			end
		end
		if not sim:battleAct(life, action, nil) and life.battle then
			sim:battleAct(life, "flee", nil)
		end
	end
	if life.battle then
		Loader.finishBattle(sim, life)
	end
end
-- answer what's in front of the life: in a chapter's raid, go in most times (less often a rank
-- above your own); elsewhere, the peaceful choices when there are any, or the first (a careful
-- life); at the world's rewriting, its plan
local function answer(life: any, keep: boolean)
	local guard = 0
	while life.alive and life.pending and guard < 40 do
		guard += 1
		local ev = byId[life.pending]
		local open, peaceful = {}, {}
		for i, c in (ev and ev.choices) or {} do
			if Conditions.check(c.requires, life, pack, { noChance = true }) then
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
		local pick = open[Rng.int(life, 1, #open)]
		if ev.id == "cn_rewrite" then
			pick = math.min(if keep then 2 else 1, #ev.choices) -- (one answer now: the Gates stay)
		elseif chapterOf[ev.id] and isRaid(ev) then
			local mine = 0
			for r, f in C.FORMS do
				if life.form == f then
					mine = r
				end
			end
			local p = if mine >= C.tierOf(chapterOf[ev.id]) then 0.8 else 0.3
			for _, i in open do
				if ev.choices[i].go and Rng.chance(life, p) then
					pick = i
				end
			end
		elseif not chapterOf[ev.id] then
			local calm = {}
			for _, i in open do
				if not ev.choices[i].battle then
					table.insert(calm, i)
				end
			end
			pick = if #peaceful > 0 then peaceful[Rng.int(life, 1, #peaceful)] elseif #calm > 0 then calm[Rng.int(life, 1, #calm)] else open[1]
		end
		-- (a Hunter rests up before a chapter's Gate, the way a player would)
		if ev.choices[pick].go and chapterOf[ev.id] then
			life.stats[vital] = math.max(life.stats[vital], sim:maxHealthOf(life))
		end
		sim:choose(life, pick, nil)
		fight(life)
	end
end
local function rest(life: any)
	local max = sim:maxHealthOf(life)
	if life.alive and life.stats[vital] < max * 0.5 then
		life.stats[vital] = math.floor(max * 0.75)
	end
end
local reachedBy = {}
local orderBad, stuck, leaked, noCoda = {}, {}, {}, {}
local function live(life: any, keep: boolean, label: string, rank: number?): number
	local guard = 0
	local forced = false
	while life.alive and life.age < 75 and guard < 120 do
		guard += 1
		answer(life, keep)
		if not life.alive then
			break
		end
		rest(life)
		-- (at seventeen, in the Gates' world, the Hunter is the rank asked for: awakened now if it
		-- hadn't, and whatever it had awakened as by itself, if it had)
		if rank and life.age >= 17 and life.year >= 1 and not forced then
			forced = true
			life.form = C.FORMS[rank]
			life.flags.aw_done, life.flags.awakened, life.flags.licensed = true, true, true
			life.flags["class_" .. ({ "fighter", "mage", "tanker", "ranger", "healer", "assassin" })[(rank % 6) + 1]] = true
			-- (a working Hunter of middling build for the rank: a third of its caps, as raidmode_check)
			for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
				life.stats[key] = math.max(life.stats[key] or 0, math.floor(sim:statCap(life, key) * 0.35))
			end
		end
		Loader.ageUp(sim, life)
	end
	answer(life, keep)
	-- how far it went
	local top = 0
	local ages = {}
	for n = 1, C.CHAPTERS do
		local a = life.history[C.id(n, "open")] or life.history[C.id(n, "open") .. "_k"]
		if a then
			top = n
			ages[n] = a
			if n > 1 and not (life.flags["hc_done_" .. (n - 1)] and ages[n - 1] and ages[n - 1] <= a) then
				table.insert(orderBad, label .. ": chapter " .. n .. " came before chapter " .. (n - 1) .. " was done")
			end
		end
		if life.alive and life.flags["hc_on_" .. n] and not life.flags["hc_done_" .. n] and not life.battle then
			table.insert(stuck, label .. ": chapter " .. n .. " began and never ended")
		end
	end
	-- nothing of the campaign after the world was rewritten (but its own coda)
	local rw = life.history.cn_rewrite
	if life.flags.world_rewritten and rw then
		for id, age in life.history do
			if chapterOf[id] and age > rw then
				table.insert(leaked, label .. ": " .. id .. " at " .. age .. ", after the world was rewritten at " .. rw)
			end
		end
	end
	return top
end

local t0 = os.clock()
local hunterTop = {}
local codaGot, codaWant = 0, 0
local finale = 0
-- where each Hunter's campaign stopped: at its rank's last chapter, in a world rewritten, dead
-- (and how), or still waiting when the run ended
local stopped = {}
local aboveRank, reawakened = {}, 0
for r = 1, 6 do
	hunterTop[r] = {}
	stopped[r] = { capped = 0, rewritten = 0, died = 0, waiting = 0, causes = {} }
	for i = 1, PER do
		local keep = i % 4 ~= 0 -- (most keep the world line: a career runs long past Gate Year 12)
		local life = sim:newLife({ seed = 700000 + r * 1009 + i * 7919, birthEra = if i % 3 == 0 then "before" else "first_gen", district = C.KOREA[(i % 3) + 1], difficulty = "normal" })
		local top = live(life, keep, C.RANK[r] .. "#" .. i, r)
		table.insert(hunterTop[r], top)
		-- (a very rare reawakening raises a rank: the campaign follows the rank the life ends with)
		local final = r
		for k, f in C.FORMS do
			if life.form == f then
				final = k
			end
		end
		if top > C.lastFor(final) then
			table.insert(aboveRank, C.RANK[r] .. "#" .. i .. ": played chapter " .. top .. " as a " .. C.RANK[final] .. "-rank")
		end
		if final ~= r then
			reawakened += 1
		end
		local why = stopped[r]
		if top >= C.lastFor(r) and life.flags["hc_done_" .. C.lastFor(r)] then
			why.capped += 1
		elseif life.flags.world_rewritten then
			why.rewritten += 1
		elseif not life.alive then
			why.died += 1
			local cause = string.gsub(tostring(life.cause or "?"), " in [%w%-]+ [%w%-]+ Gate.*", "")
			why.causes[cause] = (why.causes[cause] or 0) + 1
		else
			why.waiting += 1
		end
		if life.flags.hc_done_12 then
			finale += 1
		end
		-- a Hunter whose rank stops short, who lived years past their last chapter on a world
		-- that still has Gates, gets the coda
		local last = C.lastFor(r)
		local lastAge = life.history[C.id(last, "open")] or life.history[C.id(last, "open") .. "_k"]
		if last < C.CHAPTERS and life.flags["hc_done_" .. last] and life.form == C.FORMS[r] and not life.flags.world_rewritten and lastAge and life.age >= lastAge + 8 then
			codaWant += 1
			if life.flags.hc_told then
				codaGot += 1
			else
				table.insert(noCoda, C.RANK[r] .. "#" .. i .. " (age " .. life.age .. ", last chapter at " .. lastAge .. ")")
			end
		end
	end
end
info(string.format("%d Hunters lived in %.1fs", PER * 6, os.clock() - t0))
print("          rank   lives   reached chapter 1..12 (how many lives)")
local reachOk = {}
for r = 1, 6 do
	local counts = {}
	for n = 1, C.CHAPTERS do
		counts[n] = 0
	end
	for _, top in hunterTop[r] do
		for n = 1, top do
			counts[n] += 1
		end
	end
	local row = {}
	for n = 1, C.CHAPTERS do
		table.insert(row, string.format("%3d", counts[n]))
	end
	print(string.format("          %s      %3d    %s", C.RANK[r], #hunterTop[r], table.concat(row, " ")))
	local last = C.lastFor(r)
	if counts[last] == 0 then
		table.insert(reachOk, C.RANK[r] .. "-rank: nobody reached chapter " .. last .. ", the last it may play")
	end
	if counts[1] < math.floor(#hunterTop[r] * 0.7) then
		table.insert(reachOk, C.RANK[r] .. "-rank: chapter 1 is hard to reach (" .. counts[1] .. ")")
	end
end
print("          rank   where the campaign stopped: its last chapter / world rewritten / died / still waiting")
for r = 1, 6 do
	local w = stopped[r]
	local causes = {}
	for c, k in w.causes do
		table.insert(causes, string.format("%s %d", c, k))
	end
	table.sort(causes)
	print(string.format("          %s      %3d / %3d / %3d / %3d   %s", C.RANK[r], w.capped, w.rewritten, w.died, w.waiting, table.concat(causes, "; ")))
end
check(#reachOk == 0, "every rank reaches the last chapter it may play", reachOk)
check(#aboveRank == 0, string.format("and none plays past it (%d reawakened later, and went on at their new rank)", reawakened), aboveRank)
check(#orderBad == 0, "the chapters come in order", orderBad)
check(#stuck == 0, "no chapter is left halfway", stuck)
check(#leaked == 0, "nothing of the campaign after the world is rewritten", leaked)
check(codaWant == 0 or codaGot >= math.floor(codaWant * 0.8), string.format("a Hunter whose rank stops short gets the coda (%d of %d)", codaGot, codaWant), noCoda)
info(string.format("%d Hunters finished chapter 12", finale))

-- ordinary lives: born, awakened or not, as the dice say
local ERAS = { "before", "first_gen", "under" }
local natural = {}
for n = 1, C.CHAPTERS do
	natural[n] = 0
end
local hunters, inKorea = 0, 0
for i = 1, PER * 2 do
	local life = sim:newLife({ seed = 910000 + i * 104729, rollOrigin = true, birthEra = ERAS[(i % 3) + 1], difficulty = if i % 5 == 0 then "crisis" else "normal" })
	local top = live(life, i % 3 ~= 0, "life#" .. i, nil)
	if life.flags.aw_done then
		hunters += 1
	end
	if table.find(C.KOREA, life.district) then
		inKorea += 1
	end
	for n = 1, top do
		natural[n] += 1
	end
end
local row = {}
for n = 1, C.CHAPTERS do
	table.insert(row, string.format("%3d", natural[n]))
end
info(string.format("%d ordinary lives (%d awakened, %d ended in Korea): reached chapter 1..12: %s", PER * 2, hunters, inKorea, table.concat(row, " ")))
check(#orderBad == 0 and #stuck == 0 and #leaked == 0, "ordinary lives meet them in order too")

if fails > 0 then
	print(string.format("\n%d check(s) failed", fails))
	process.exit(1)
end
print("\nOK")
