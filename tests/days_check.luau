--[[
	DAYS: the life events of Events/Days_*.luau (childhood and school, a whole life by rank and as
	a civilian, the city's streets and seasons, people who ask a Hunter to hunt, the family that
	matters, a home and a guild of your own, Rank Day, Licence Day, the Leveler, the two arcs, the
	Gate world, a reign) are many, well made and seen in play.
		lune run tests/days_check            (80 lives)
		lune run tests/days_check 200
	  1. 120+ of them (kept-line twins not counted), in every group, and the pack validates with
	     no error or warning on any of them
	  2. every one comes once in a life (once = true: no repeats), and none is a repeat of
	     another's words
	  3. Roblox-safe: a card that can hurt (a fight, a clash with a monster, health lost) never
	     comes before 13; one that names {mother} {father} {sibling} {child} {grandparent} asks
	     for that person, and its bond moves that person; nobody canon is named (the game's own
	     names only)
	  4. in play: a life never sees one twice, and they fill the room the life's own story leaves
	     (LifeStory.direct deals the long stories first and these last, and today those fill nearly every
	     year: tests/dull_years_check counts that): one or two a life, and between the lives most groups
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")

local N = tonumber(process.args[1]) or 80
process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local Rng = Engine.Rng
local pack = Loader.pack(root)

local fails = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
	end
end
local function info(msg: string)
	print("  ..    " .. msg)
end
local function list(t: { string }, n: number?): string
	local out = {}
	for i, s in t do
		if i > (n or 12) then
			table.insert(out, "... " .. (#t - (n or 12)) .. " more")
			break
		end
		table.insert(out, s)
	end
	return table.concat(out, ", ")
end

-- the groups, by id prefix
local GROUPS = {
	dy = "childhood and school",
	dl = "a whole life (ranks, civilians, old age)",
	dc = "the city (streets, asks, seasons, home, rides, forge, auction, guild hall)",
	da = "Rank Day, Licence Day, the Leveler, the arcs",
	dw = "the Gate world, upgrades, a reign",
	dq = "people who ask",
	df = "the family that matters",
	dh = "a home of your own",
	dg = "a guild of your own",
	dr = "the road",
	["do"] = "growing old",
}

local days, specs = {}, {}
local byGroup: { [string]: number } = {}
for _, e in pack.events do
	if type(e.source) == "string" and string.sub(e.source, 1, 5) == "Days_" then
		days[e.id] = e
		if string.sub(e.id, -2) ~= "_k" then
			table.insert(specs, e)
			local g = string.match(e.id, "^(%l%l)_")
			byGroup[g or "?"] = (byGroup[g or "?"] or 0) + 1
		end
	end
end
table.sort(specs, function(a, b)
	return a.id < b.id
end)

-- ══ 1. how many, and the validator ════════════════════════════════════════
print("== 1. the cards")
info(string.format("%d cards in Days_*.luau (kept-line twins not counted)", #specs))
local groupsLine = {}
for g, name in GROUPS do
	table.insert(groupsLine, string.format("%s %d (%s)", g, byGroup[g] or 0, name))
end
table.sort(groupsLine)
info(table.concat(groupsLine, "; "))
check(#specs >= 120, string.format("120+ life events of their own (%d)", #specs))
local emptyGroups, strayGroups = {}, {}
for g in GROUPS do
	if (byGroup[g] or 0) == 0 then
		table.insert(emptyGroups, g)
	end
end
for g in byGroup do
	if not GROUPS[g] then
		table.insert(strayGroups, g)
	end
end
check(#emptyGroups == 0 and #strayGroups == 0, "every group has cards, and every card is in a group" .. (if #emptyGroups + #strayGroups > 0 then ": " .. list(emptyGroups) .. " " .. list(strayGroups) else ""))
local issues = Engine.Validate.run(pack)
local mineIssues = {}
for _, kind in { "errors", "warnings" } do
	for _, msg in issues[kind] or {} do
		local id = string.match(tostring(msg), "^([%w_]+)")
		if id and days[id] then
			table.insert(mineIssues, tostring(msg))
		end
	end
end
check(#mineIssues == 0, "the validator finds no error or warning on any of them" .. (if #mineIssues > 0 then ": " .. list(mineIssues) else ""))

-- ══ 2. once a life, and their own words ═══════════════════════════════════
print("== 2. no repeats")
local notOnce = {}
for _, e in specs do
	if not e.once then
		table.insert(notOnce, e.id)
	end
end
check(#notOnce == 0, "every one comes once in a life" .. (if #notOnce > 0 then ": " .. list(notOnce) else ""))
local words, dupes = {}, {}
local function textsOf(t: any): { string }
	return if type(t) == "table" then t else { t }
end
for _, e in pack.events do
	for _, t in textsOf(e.text) do
		if type(t) == "string" then
			local key = string.lower(t)
			if words[key] and words[key] ~= e.id and (days[e.id] or days[words[key]]) and string.gsub(e.id, "_k$", "") ~= string.gsub(words[key], "_k$", "") then
				table.insert(dupes, e.id .. " = " .. words[key])
			end
			words[key] = words[key] or e.id
		end
	end
end
check(#dupes == 0, "no card says the same words as another" .. (if #dupes > 0 then ": " .. list(dupes) else ""))

-- ══ 3. Roblox-safe, family, original ══════════════════════════════════════
print("== 3. safe, family, original")
local function eachResult(e: any, fn: (any, any?) -> ())
	if e.result then
		fn(e.result, nil)
	end
	for _, c in e.choices or {} do
		for _, k in { "result", "win", "lose" } do
			if c[k] then
				fn(c[k], c)
			end
		end
	end
end
local function hurts(v: any): boolean
	if type(v) == "number" then
		return v < 0
	elseif type(v) == "table" then
		for _, x in v do
			if type(x) == "number" and x < 0 then
				return true
			end
		end
	end
	return false
end
local young, family, canon = {}, {}, {}
local nDanger, nFamily = 0, 0
local KINDS = { "mother", "father", "sibling", "child", "grandparent", "spouse" }
-- names that belong to canon (tests/lore_check.luau's list, and canon's guilds)
local CANON = {
	"jinwoo", "hae-in", "haein", "gunhee", "jinchul", "jong-in", "jongin", "yoonho", "dongwook", "tae-gyu", "taegyu", "jongsoo", "jinho",
	"dongsoo", "dongsuk", "joohee", "chi-yul", "chiyul", "sangshik", "jeongho", "song-yi", "songyi", "kim chul", "eunseok", "byung-gu", "byunggu",
	"il-hwan", "ilhwan", "andre", "christopher reed", "zhigang", "siddharth", "bachchan", "goto", "ryuji", "sugimoto", "matsumoto", "orloff",
	"adam white", "kamish", "baruka", "ashborn", "antares", "querehsha", "rakan", "baran", "yogumunt", "legia", "tarnak", "sillad",
	"igris", "beru", "kaisel", "bellion", "tusk", "kargalgan", "jonas", "antoine", "kandiaru", "martinez",
	"white tiger", "scavenger", "fiend guild", "ahjin", "yoojin", "reaper guild", "knight guild", "shadow monarch", "the system", "architect",
}
local function allWords(e: any): string
	local out = { tostring(e.title or "") }
	for _, t in textsOf(e.text) do
		table.insert(out, tostring(t))
	end
	for _, c in e.choices or {} do
		table.insert(out, tostring(c.label or ""))
	end
	eachResult(e, function(r)
		for _, t in textsOf(r.log) do
			table.insert(out, tostring(t))
		end
	end)
	return string.lower(table.concat(out, " \n "))
end
for _, e in specs do
	local w = e.when or {}
	-- (danger: a fight, a monster's clash, or health lost)
	local danger = false
	for _, c in e.choices or {} do
		if c.clash and (c.clash.fight or c.battle) then
			danger = true
		end
	end
	eachResult(e, function(r)
		if hurts(r.vitality) or hurts(r.health) then
			danger = true
		end
	end)
	if danger then
		nDanger += 1
	end
	if w.hasRelation then
		nFamily += 1
	end
	if danger and (w.minAge or 0) < 13 then
		table.insert(young, e.id .. " (from " .. tostring(w.minAge or 0) .. ")")
	end
	-- (family: the person a card names is the one it asks for, and the one whose bond moves)
	local all = allWords(e)
	local asks = {}
	for _, k in (if type(w.hasRelation) == "table" then w.hasRelation else { w.hasRelation }) do
		asks[k] = true
	end
	for _, k in KINDS do
		if string.find(all, "{" .. k .. "}", 1, true) and not asks[k] then
			table.insert(family, e.id .. " names {" .. k .. "}")
		end
	end
	eachResult(e, function(r)
		local b = r.relationBond
		if type(b) == "table" and b.kind and not asks[b.kind] then
			table.insert(family, e.id .. " moves " .. tostring(b.kind) .. "'s bond")
		end
	end)
	for _, c in CANON do
		local pat = "%f[%w]" .. string.gsub(c, "[%-]", "%%-") .. "%f[%W]"
		if string.find(all, pat) then
			table.insert(canon, e.id .. ": " .. c)
		end
	end
end
info(string.format("%d can hurt (a fight or health lost), %d ask for someone in the family", nDanger, nFamily))
check(#young == 0, "no card that can hurt comes before 13" .. (if #young > 0 then ": " .. list(young) else ""))
check(#family == 0, "a card that names a family member asks for them, and moves their bond only" .. (if #family > 0 then ": " .. list(family) else ""))
check(#canon == 0, "nobody canon is named (the game's own people and places)" .. (if #canon > 0 then ": " .. list(canon) else ""))

-- ══ 4. in play ════════════════════════════════════════════════════════════
print(string.format("== 4. %d headless lives", N))
local sim = Engine.new(pack)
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
local ERAS = { "before", "first_gen", "under" }
local seenAny: { [string]: boolean } = {}
local seenGroup: { [string]: number } = {}
local twice, total, totalAge = {}, 0, 0
for i = 1, N do
	local life = sim:newLife({ seed = 73000 + i * 17, difficulty = if i % 4 == 0 then "crisis" else "normal", birthEra = ERAS[(i % 3) + 1] })
	local guard = 0
	while life.alive and guard < 130 do
		guard += 1
		answer(life, i % 2 == 1)
		if life.alive then
			Loader.ageUp(sim, life)
		end
	end
	totalAge += life.age
	for id, n in life.timesSeen or {} do
		if days[id] then
			total += n
			local spec = string.gsub(id, "_k$", "")
			seenAny[spec] = true
			local g = string.match(id, "^(%l%l)_") or "?"
			seenGroup[g] = (seenGroup[g] or 0) + n
			if n > 1 then
				table.insert(twice, id .. " x" .. n)
			end
		end
	end
end
local nSeen = 0
for _ in seenAny do
	nSeen += 1
end
info(string.format("%d lives, average age at death %.1f; %.1f Days cards a life; %d of %d seen in at least one life (%.0f%%)", N, totalAge / N, total / N, nSeen, #specs, 100 * nSeen / math.max(1, #specs)))
local gl = {}
for g in GROUPS do
	table.insert(gl, string.format("%s %.2f", g, (seenGroup[g] or 0) / N))
end
table.sort(gl)
info("a life, by group: " .. table.concat(gl, ", "))
check(total / N >= 1, string.format("lives see them (%.1f a life; 1+)", total / N))
check(#twice == 0, "a life never sees one twice" .. (if #twice > 0 then ": " .. list(twice) else ""))
local unseenGroups = {}
for g in GROUPS do
	if not seenGroup[g] then
		table.insert(unseenGroups, g)
	end
end
table.sort(unseenGroups)
local nGroups = 0
for _ in GROUPS do
	nGroups += 1
end
check(nGroups - #unseenGroups >= nGroups / 2, string.format("most groups come up across the lives (%d of %d; more than half)", nGroups - #unseenGroups, nGroups) .. (if #unseenGroups > 0 then "; not seen: " .. list(unseenGroups) else ""))

print()
if fails > 0 then
	print(string.format("days_check: %d failed", fails))
	process.exit(1)
end
print("days_check: all ok")
